"""Preflight an AAB using Google's bundletool and the Python standard library."""
from pathlib import Path
import argparse
import io
import re
import struct
import subprocess
import xml.etree.ElementTree as ET
import zipfile

parser = argparse.ArgumentParser()
parser.add_argument("aab", type=Path)
parser.add_argument("--bundletool", type=Path, required=True)
args = parser.parse_args()


def check(condition, message):
    if not condition:
        raise SystemExit(message)


def bundletool(command, *options):
    return subprocess.check_output(
        ["java", "-jar", str(args.bundletool), command, *options, "--bundle=" + str(args.aab)],
        text=True, encoding="utf-8"
    )


def check_library(name, data):
    # ELF64 little-endian program headers. Play's 16 KB check applies to 64-bit ABIs.
    check(data[:6] == b"\x7fELF\x02\x01", f"Unexpected architecture for {name}")
    start, = struct.unpack_from("<Q", data, 32)
    size, count = struct.unpack_from("<HH", data, 54)
    loads = 0
    for position in range(start, start + count * size, size):
        kind, _, offset, vaddr, _, _, _, align = struct.unpack_from("<II6Q", data, position)
        if kind == 1:
            loads += 1
            check(align >= 16384 and (vaddr - offset) % 16384 == 0,
                  f"{name} has a LOAD segment incompatible with 16 KB pages")
    check(loads, f"No LOAD segments in {name}")


bundletool("validate")
manifest = ET.fromstring(bundletool("dump", "manifest", "--module=base"))
android = "{http://schemas.android.com/apk/res/android}"
package = "com.pengopal.almatnhub"
check(manifest.get("package") == package, "Unexpected package name")
sdk = int(manifest.find("uses-sdk").get(android + "targetSdkVersion"))
check(sdk >= 36, "Play requires target SDK 36 or later")
code = int(manifest.get(android + "versionCode"))
version = re.search(r"^version: ([\d.]+)\+(\d+)", Path("pubspec.yaml").read_text(encoding="utf-8"), re.M)
check(code > 10800 and code == int(version[2]) and manifest.get(android + "versionName") == version[1],
      "Bundle version must match pubspec and supersede GitHub 1.8.0")
permissions = {node.get(android + "name") for node in manifest if node.tag.startswith("uses-permission")}
allowed = {"android.permission." + name for name in (
    "ACCESS_COARSE_LOCATION", "POST_NOTIFICATIONS", "RECEIVE_BOOT_COMPLETED",
    "SCHEDULE_EXACT_ALARM", "VIBRATE"
)} | {package + ".DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION"}
check(not (permissions - allowed), f"Review additional permissions: {permissions - allowed}")
application = manifest.find("application")
check(application.get(android + "allowBackup") == "false", "Check Android backup policy")
check("ota_update" not in ET.tostring(manifest, encoding="unicode"), "Legacy OTA provider")
check("PAGE_ALIGNMENT_16K" in bundletool("dump", "config"), "Bundle does not request 16 KB alignment")
with zipfile.ZipFile(args.aab) as archive:
    names = archive.namelist()
    check("base/assets/flutter_assets/assets/privacy.json" in names, "Missing offline policy")
    check(archive.read("base/assets/flutter_assets/assets/privacy.json") == Path("assets/privacy.json").read_bytes(),
          "Stale policy in bundle")
    check(not any(name.lower().endswith(".apk") for name in names), "Unexpected embedded APK")
    font_root = "base/assets/flutter_assets/packages/qcf_quran_plus/assets/fonts/qcf_tajweed/"
    for page in range(1, 605):
        name = f"{font_root}QCF4_tajweed_{page:03}.zip"
        check(name in names, f"Missing Quran page font {page}")
        with zipfile.ZipFile(io.BytesIO(archive.read(name))) as font:
            check(font.testzip() is None, f"Corrupt Quran page font {page}")
            check(any(f.filename.lower().endswith(".ttf") and f.file_size > 1000
                      for f in font.infolist()), f"No TTF font for page {page}")
    libs = [n for n in names if re.search(r"/lib/(arm64-v8a|x86_64)/[^/]+\.so$", n)]
    check(any("/arm64-v8a/libflutter.so" in n for n in libs), "Missing arm64 Flutter engine")
    for lib in libs:
        check_library(lib, archive.read(lib))
print(f"{package} {code}, target {sdk}, {len(libs)} aligned 64-bit libraries")
print("Permissions:", ", ".join(sorted(permissions)))
