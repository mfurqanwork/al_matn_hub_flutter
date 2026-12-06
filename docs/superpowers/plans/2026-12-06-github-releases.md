# GitHub Releases, In-App Updates and Repo Setup Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A version tag builds a signed APK on a GitHub release; the installed Android app finds it and installs it; the repository looks and is protected like tenantry.

**Architecture:** Pure update logic in Dart (`lib/features/updates/domain`), a GitHub + `ota_update` service behind an interface, a Riverpod notifier driving a Settings row and a Home banner. Two GitHub Actions workflows (CI, release). Repo files and settings mirror tenantry and the AI tracker.

**Tech Stack:** Flutter 3.41.1, Riverpod 3, `http`, `package_info_plus`, `ota_update ^7.1.0`, GitHub Actions, `gh` CLI.

**Spec:** `docs/superpowers/specs/2026-12-06-github-releases-design.md`

## Global Constraints

- Package name `com.pengopal.almatnhub` (Android `applicationId` + `namespace`, iOS bundle id).
- Release API: `https://api.github.com/repos/mfurqanwork/al_matn_hub_flutter/releases/latest`.
- APK asset name `Al-Matn-Hub-<x.y.z>.apk`; release title `Al Matn Hub <x.y.z>`; tag `v<x.y.z>`.
- `versionCode = MAJOR*10000 + MINOR*100 + PATCH`; `pubspec.yaml` version `1.0.0+10000`.
- Signing env vars: `ANDROID_KEYSTORE_PATH`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`; secrets `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`. Claude never types a password or sets a secret.
- CI job ids exactly `check` and `changelog` (required checks use them). Flutter pinned to 3.41.1.
- Updater hidden unless Android and not `kDebugMode`.
- Keep each file's line endings. No attribution lines in commits or PRs. License MIT.

## Review Focus

1. Offline, timeout or GitHub HTTP 403 (rate limit, 60/h unauthenticated) → `failed("Couldn't check for updates")`, no crash; Home shows no banner.
2. A release with no `.apk` asset, or a tag like `v1.1.0-beta` → treated as up to date, never offered.
3. The user refuses "install unknown apps" → `PERMISSION_NOT_GRANTED_ERROR` maps to "Allow installs from Al Matn Hub in Settings".
4. A second tap while downloading → ignored (no `ALREADY_RUNNING_ERROR` shown).
5. Checksum mismatch → "Download failed", nothing installed.

---

### Task 1: Package, signing, dependencies, manifest

**Files:** Modify `android/app/build.gradle.kts`, `android/app/src/main/AndroidManifest.xml`, move `android/app/src/main/kotlin/com/example/al_matn_hub_flutter/MainActivity.kt` → `kotlin/com/pengopal/almatnhub/MainActivity.kt` (package line), create `android/app/src/main/res/xml/filepaths.xml`, modify `ios/Runner.xcodeproj/project.pbxproj`, `pubspec.yaml`, `.gitignore`, `lib/features/quran/presentation/screens/quran_menu_screen.dart:185` (unused `theme`).

- [ ] Rename ids; `signingConfigs.release` from the four env vars, used by `release` only when `ANDROID_KEYSTORE_PATH` is set, else debug signing.
- [ ] Manifest: `INTERNET`, `REQUEST_INSTALL_PACKAGES`, `sk.fourq.otaupdate.OtaUpdateFileProvider` provider with `${applicationId}.ota_update_provider` and `@xml/filepaths` (`<files-path name="internal_apk_storage" path="ota_update/"/>`).
- [ ] `pubspec.yaml`: version `1.0.0+10000`; add `http`, `package_info_plus`, `ota_update: ^7.1.0`. `.gitignore`: `*.jks`, `*.keystore`, `key.properties`.
- [ ] Verify: `flutter analyze --no-fatal-infos` exits 0; `flutter test` passes; `flutter build apk --release` (no env) succeeds and `aapt`/`apkanalyzer`-free check: `unzip -p build/app/outputs/flutter-apk/app-release.apk AndroidManifest.xml` exists. If the build asks for core library desugaring, enable it (Ruling).
- [ ] Commit `build(android): package com.pengopal.almatnhub, release signing from env, updater deps`.

### Task 2: Update logic (pure)

**Files:** Create `lib/features/updates/domain/update_logic.dart`; test `test/features/updates/update_logic_test.dart`.

**Produces:** `class Release { String version; String? apkUrl; int apkSize; String? sha256; String pageUrl; }`, `Release parseRelease(String json)`, `bool isNewer(String remote, String local)`, `int versionCodeFor(String version)`.

- [ ] Tests first: `parseRelease` takes `tag_name` without `v`, first asset ending `.apk` (case-insensitive), its `browser_download_url`, `size`, `digest` `sha256:abc` → `abc`, `html_url`; no assets → `apkUrl` null. `isNewer('1.10.0','1.9.0')` true, `('1.0.0','1.0.0')` false, `('v1.0.1','1.0.0')` true, `('1.1.0-beta','1.0.0')` false, `('1.0','1.0.0')` false. `versionCodeFor('1.2.3') == 10203`, `('1.0.0') == 10000`.
- [ ] Run → FAIL (missing file); implement; run → PASS; commit `feat(updates): parse GitHub releases and compare versions`.

### Task 3: Update service and controller

**Files:** Create `lib/features/updates/data/update_service.dart`, `lib/features/updates/domain/update_controller.dart`; test `test/features/updates/update_controller_test.dart`.

**Consumes:** Task 2. **Produces:**
- `abstract interface class UpdateService { bool get supported; Future<String> installedVersion(); Future<Release> latest(); Stream<InstallProgress> install(Release r); }`, `sealed class InstallProgress` = `Downloading(int percent)`, `Installing()`, `InstallFailed(String message)`; `GitHubUpdateService` (http GET with 15 s timeout + `OtaUpdate().execute(apkUrl, destinationFilename:, sha256checksum:)` mapping: DOWNLOADING→Downloading, INSTALLING→Installing, PERMISSION_NOT_GRANTED_ERROR→"Allow installs from Al Matn Hub in Settings", DOWNLOAD_ERROR/CHECKSUM_ERROR→"Download failed", others→"Update failed", ALREADY_RUNNING_ERROR ignored, CANCELED→"Update cancelled"); `updateServiceProvider`.
- `sealed class UpdateState` = `UpdateUnsupported`, `UpdateIdle`, `UpdateChecking`, `UpdateUpToDate`, `UpdateAvailable(Release)`, `UpdateDownloading(Release, int percent)`, `UpdateInstalling(Release)`, `UpdateFailed(String)`; `UpdateController extends Notifier<UpdateState>` with `Future<void> check()`, `Future<void> install()`, `String installedVersion` getter via a `FutureProvider<String> installedVersionProvider`; `updateControllerProvider`.

- [ ] Tests first with a fake service: unsupported → `UpdateUnsupported` and `check()` does nothing; newer with APK → `UpdateAvailable`; same version → `UpdateUpToDate`; newer without APK → `UpdateUpToDate`; `latest()` throws → `UpdateFailed("Couldn't check for updates")`; `install()` emits Downloading 10, 60 then Installing → states follow; a second `install()` while downloading does not call the service again; `InstallFailed('Download failed')` → `UpdateFailed('Download failed')`.
- [ ] RED, implement, GREEN; commit `feat(updates): update service and controller`.

### Task 4: Settings row, Home banner, launch check

**Files:** Modify `lib/features/settings/presentation/screens/settings_screen.dart`, `lib/features/quran/presentation/screens/home_screen.dart`, `lib/features/quran/presentation/screens/main_screen.dart`; create `lib/features/updates/presentation/update_banner.dart`; test `test/features/updates/update_ui_test.dart`.

**UI checklist** (positions copied from pages already checked in the prayer-times work):
- Settings: a `_SectionHeader('App')` before `About`, one `SettingsTile(icon: Icons.system_update_rounded, title: 'Version <installed>', value: <state copy>, onTap: check or install)`, 8 px gaps like its neighbours; unsupported → no value, no onTap.
- State copy exactly: "Tap to check for updates" · "Checking for updates…" · "You're up to date" · "Version X is available — tap to update" · "Downloading N%" · "Opening the installer…" · failure message.
- Home: `UpdateBanner` first in the Continue column, then `SizedBox(height: 12)`, only for `UpdateAvailable`/`UpdateDownloading`; a `ContinueReadingBanner` with `leading: Icon(Icons.system_update_rounded, color: Colors.white, size: 24)`, title "Update available · Version X", subtitle "Tap to download and install" / "Downloading N%".
- No hard-coded green: `theme.colorScheme.primary` where colour is needed.
- Launch check: `MainScreen` post-frame calls `check()` once (not on every resume).

- [ ] Widget tests first: the Settings row shows "Version 1.0.0" and "Version 1.1.0 is available — tap to update" with a fake; tapping it calls install; unsupported shows "Version 1.0.0" with no value line; Home shows the banner only when available.
- [ ] RED, implement, GREEN, full `flutter test`; re-read the checklist against the diff; commit `feat(updates): update row in Settings and banner on Home`.

### Task 5: Workflows

**Files:** Create `.github/workflows/ci.yml`, `.github/workflows/release.yml`.

- [ ] `ci.yml`: triggers pull_request/push to main/workflow_call; `check` (subosito/flutter-action@v2 3.41.1, pub get, `flutter analyze --no-fatal-infos`, `flutter test`); `changelog` (PR only, skips with `skip-changelog` label; fails when `git diff --name-only base...head` touches `lib/ android/ ios/ assets/ pubspec.yaml` but not `CHANGELOG.md`).
- [ ] `release.yml`: tag `v*.*.*`; `verify` (on main, pubspec name == tag, CHANGELOG section, secrets present), `test` (uses ci.yml), `build` (Java 17, keystore from base64 to `$RUNNER_TEMP`, `flutter build apk --release --build-name --build-number`, rename, upload artifact), `publish` (awk notes from CHANGELOG as in the AI tracker, draft create or reuse, upload, `--draft=false --latest`).
- [ ] Verify: both parse as YAML (`python -c "import yaml,sys;[yaml.safe_load(open(f)) for f in sys.argv[1:]]"`), and the version-code and changelog-section shell snippets give 10203 and the right lines when run locally on samples. Commit `ci: checks on pull requests and APK releases on tags`.

### Task 6: Repository documents and screenshots

**Files:** `README.md`, `CHANGELOG.md`, `LICENSE`, `CONTRIBUTING.md`, `SECURITY.md`, `docs/RELEASING.md`, `docs/images/*.png`, `.github/CODEOWNERS`, `.github/ISSUE_TEMPLATE/{bug,feature}.yml`, `.github/pull_request_template.md`, `.github/dependabot.yml`.

- [ ] Screenshots at 375×812 from the web build (`/#/home`, Quran list, Hadith, Prayer Times, Settings).
- [ ] README per the spec's layout; CHANGELOG `[Unreleased]` + `[1.0.0] - 2026-12-06`; RELEASING has the keytool command, the four `gh secret set` commands (owner runs them), the release steps and the "back up the key" warning.
- [ ] Commit `docs: README, changelog, license, contributing, security and releasing guides`.

### Task 7: Ship (outward-facing; the owner asked for push, PR, merge, settings and release)

- [ ] Push, PR to main, merge (squash). Update local main.
- [ ] Repo settings and the two rulesets via `gh api` (JSON in the PR description's record); confirm with `gh api .../rulesets`.
- [ ] Owner creates the key and secrets (RELEASING.md). Then tag `v1.0.0` on main, push, watch the run, confirm the release has `Al-Matn-Hub-1.0.0.apk` and the API's `latest` returns it.
