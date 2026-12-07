import 'dart:convert';

/// The pure parts of the in-app updater, kept apart so they can be tested.

const releasesApi =
    'https://api.github.com/repos/mfurqanwork/al_matn_hub_flutter/releases/latest';
const releasesPage =
    'https://github.com/mfurqanwork/al_matn_hub_flutter/releases/latest';

/// A GitHub release as the updater needs it.
class Release {
  const Release({
    required this.version,
    required this.apkUrl,
    required this.apkSize,
    required this.sha256,
    required this.pageUrl,
  });

  /// `1.2.0`, without the tag's `v`.
  final String version;

  /// The first `.apk` asset, or null when the release has no Android build.
  final String? apkUrl;
  final int apkSize;

  /// The asset's SHA-256 in hex, when GitHub reports a digest.
  final String? sha256;
  final String pageUrl;
}

/// Parses GitHub's "latest release" response.
Release parseRelease(String json) {
  final o = (jsonDecode(json) as Map).cast<String, Object?>();
  final assets = (o['assets'] as List? ?? const []).whereType<Map>().map(
    (a) => a.cast<String, Object?>(),
  );
  Map<String, Object?>? apk;
  for (final a in assets) {
    if ((a['name'] as String? ?? '').toLowerCase().endsWith('.apk')) {
      apk = a;
      break;
    }
  }
  final digest = apk?['digest'] as String?;
  return Release(
    version: (o['tag_name'] as String? ?? '').replaceFirst(RegExp('^v'), ''),
    apkUrl: apk?['browser_download_url'] as String?,
    apkSize: (apk?['size'] as num?)?.toInt() ?? 0,
    sha256: digest != null && digest.startsWith('sha256:')
        ? digest.substring('sha256:'.length)
        : null,
    pageUrl: o['html_url'] as String? ?? releasesPage,
  );
}

/// `[major, minor, patch]`, or null for anything else (`1.0`, `1.1.0-beta`).
List<int>? _parts(String version) {
  final match = RegExp(r'^v?(\d+)\.(\d+)\.(\d+)$').firstMatch(version.trim());
  if (match == null) return null;
  return [for (var i = 1; i <= 3; i++) int.parse(match.group(i)!)];
}

/// True when [remote] is a later release than [local] (`1.10.0 > 1.9.0`).
/// Pre-releases and malformed versions are never newer.
bool isNewer(String remote, String local) {
  final r = _parts(remote);
  final l = _parts(local);
  if (r == null || l == null) return false;
  for (var i = 0; i < 3; i++) {
    if (r[i] != l[i]) return r[i] > l[i];
  }
  return false;
}

/// Android's versionCode for [version]: `MAJOR*10000 + MINOR*100 + PATCH`.
/// The release workflow computes the same number in shell.
int versionCodeFor(String version) {
  final p = _parts(version);
  if (p == null) throw FormatException('Not a release version', version);
  return p[0] * 10000 + p[1] * 100 + p[2];
}

/// `Downloading 45% · 67.0 of 149.0 MB`; only the percentage when the APK's
/// size is unknown (0).
String downloadLabel(int percent, int totalBytes) {
  if (totalBytes <= 0) return 'Downloading $percent%';
  String mb(num bytes) => (bytes / (1024 * 1024)).toStringAsFixed(1);
  return 'Downloading $percent% · ${mb(totalBytes * percent / 100)} of '
      '${mb(totalBytes)} MB';
}
