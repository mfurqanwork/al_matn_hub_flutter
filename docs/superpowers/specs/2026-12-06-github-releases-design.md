# GitHub releases, in-app updates and repo setup — design

## Why

Al-Matn Hub has no way to reach a phone today: no release, no APK, and a placeholder README. The owner wants the
repository to look and behave like their other two: **tenantry-keycloak-multitenancy** (README style, changelog,
templates, protection rules) and **Pengopal/ai-usage-tracker-widget** (a tag builds a signed APK on a GitHub
release, and the installed app finds and installs newer releases itself).

Success: pushing `v1.1.0` produces a release with `Al-Matn-Hub-1.1.0.apk`; a phone on 1.0.0 shows
"Version 1.1.0 is available", downloads it with progress and opens Android's install screen.

## Goals

- A tenantry-style README, CHANGELOG, contributing and security notes, issue and PR templates, CODEOWNERS.
- CI on every pull request; a release workflow on version tags that builds, signs and publishes the APK.
- In-app update check and install on Android (the owner picked approach A: Dart check + `ota_update`).
- Repository settings and rulesets matching tenantry's.

## Non-goals

- iOS, web or desktop distribution (iPhones can't install from GitHub). The updater is hidden there.
- Play Store publishing, or a Play flavour.
- Background or silent updates: the user always confirms Android's install screen.
- The list-page polish (separate work).

## Anti-goals

- A release whose APK is signed with a different key or package name than the last: installed apps could never
  update. Package name and key are fixed from v1.0.0 on.
- A secret (keystore, password) in the repository or typed by Claude.
- The debug build offering to "update" itself to the release build (different signature, the install fails).

## Decided by the owner

- Package name **`com.pengopal.almatnhub`** (Android `applicationId` and `namespace`; iOS bundle id to match).
- Updater: **approach A** — version check in Dart, download and install with **`ota_update`**.
  Rejected: B (port the AI tracker's Kotlin PackageInstaller code: proven but ~200 lines of untestable native
  code) and C (link to the release page: no automatic update).
- Protection "just like" tenantry.
- License: MIT.
- Design approved 2026-12-06.

## Design

### Versioning

- The tag is `vMAJOR.MINOR.PATCH`; `pubspec.yaml`'s version name must equal it (the release fails otherwise).
- Android's `versionCode` is computed from it, `MAJOR*10000 + MINOR*100 + PATCH` (1.0.0 → 10000, 1.2.3 → 10203),
  so every release installs over the last. CI passes it with `--build-number`; `pubspec.yaml` carries the same
  number (`1.0.0+10000`) so local builds agree.
- First release: **v1.0.0**, covering everything shipped so far (Quran, Hadith, bookmarks, prayer times).

### Signing

- `android/app/build.gradle.kts` signs `release` with a keystore named by the environment variables
  `ANDROID_KEYSTORE_PATH`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` (the AI tracker's
  names). Without them a local release build falls back to debug signing, as today.
- **The owner creates the key** with `keytool` and stores it outside the repo
  (`JobHunt2025/android-signing/almatnhub-release.jks`), then sets four repository secrets with `gh secret set`:
  `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`.
  `docs/RELEASING.md` gives the exact commands and says to back the key up: losing it ends updates.
- `.gitignore` gains `*.jks`, `*.keystore`, `key.properties`.

### CI — `.github/workflows/ci.yml`

On pull requests to `main`, pushes to `main`, and `workflow_call` (the release reuses it). Flutter pinned to
**3.41.1** stable.

- `check`: `flutter pub get`, `flutter analyze --no-fatal-infos`, `flutter test`. The one existing warning
  (unused `theme` in `quran_menu_screen.dart`) is fixed so this passes.
- `changelog` (pull requests only): when `lib/`, `android/`, `ios/`, `assets/` or `pubspec.yaml` change,
  `CHANGELOG.md` must change too, unless the PR has the `skip-changelog` label — tenantry's rule.

### Release — `.github/workflows/release.yml`

On a pushed tag `v*.*.*`. Jobs, each needing the last:

1. `verify`: the tag's commit is on `main`; `pubspec.yaml`'s version name equals the tag; `CHANGELOG.md` has a
   `## [x.y.z]` section; the signing secrets exist (fail with a pointer to `docs/RELEASING.md` if not).
2. `test`: reuses `ci.yml`.
3. `build`: decodes the keystore to `$RUNNER_TEMP`, runs
   `flutter build apk --release --build-name=x.y.z --build-number=<computed>`, deletes the keystore, renames the
   output to `Al-Matn-Hub-x.y.z.apk`.
4. `publish`: creates the release `Al-Matn Hub x.y.z` with that CHANGELOG section as notes, as a draft, uploads
   the APK, then publishes it and marks it latest — so the app never sees a release without its APK (the AI
   tracker's draft-then-publish lesson). A re-run reuses the draft.

### In-app updates

Code in `lib/features/updates/`, same layering as prayer times:

- **`update_logic.dart` (pure, unit-tested):** `parseRelease(json)` → `Release(version, apkUrl, apkSize, sha256,
  pageUrl)`, taking the first asset ending `.apk` and its `digest` (`sha256:…`) when GitHub provides one;
  `isNewer(remote, local)` with numeric parts (`1.10.0 > 1.9.0`, a leading `v` ignored, unparseable → false).
- **`update_service.dart`:** `GET https://api.github.com/repos/mfurqanwork/al_matn_hub_flutter/releases/latest`
  with the `http` package (15 s timeout, `Accept: application/vnd.github+json`). The installed version comes from
  `package_info_plus`. Install calls `OtaUpdate().execute(apkUrl, destinationFilename: 'Al-Matn-Hub-x.y.z.apk',
  sha256checksum: …)` and maps its events. Behind an interface so tests use a fake.
- **`update_controller.dart`:** a Riverpod notifier with states `unsupported` (not Android, or a debug build),
  `idle`, `checking`, `upToDate`, `available(release)`, `downloading(release, percent)`, `installing(release)`,
  `failed(message)`. It checks once per app launch (from `MainScreen`, like the location sync) and when asked.
  A release with no APK counts as up to date.
- **Android setup** per `ota_update` 7.1.x: `INTERNET` and `REQUEST_INSTALL_PACKAGES` permissions, its
  `OtaUpdateFileProvider` with `res/xml/filepaths.xml`. Default install intent, not the opt-in PackageInstaller
  mode (newer, and it can restart the app).

**What the user sees**

- **Settings → new "App" section**, one `SettingsTile` titled `Version 1.0.0`, its value line by state:
  "Tap to check for updates" · "Checking for updates…" · "You're up to date" ·
  "Version 1.1.0 is available — tap to update" · "Downloading 42%" · "Opening the installer…" ·
  the error ("Couldn't check for updates", "Download failed", "Allow installs from Al-Matn Hub in Settings").
  Unsupported: the value line is absent and the row does nothing.
- **Home**, when the launch check finds an update: a banner at the top (the `ContinueReadingBanner`, as the
  next-prayer card uses), "Update available · Version 1.1.0", "Tap to download and install". Tapping starts the
  download; the banner shows the percentage, then disappears once the installer opens.

### Package rename

`applicationId` and `namespace` → `com.pengopal.almatnhub`; `MainActivity.kt` moves to
`kotlin/com/pengopal/almatnhub/`; iOS `PRODUCT_BUNDLE_IDENTIFIER` → `com.pengopal.almatnhub` (tests
`.RunnerTests`). The app label stays "Al Matn Hub".

### Repository content

- **README.md**, the AI tracker's layout: centred logo (`assets/icons/logo.png`), title, one-line tagline,
  Release / CI / License badges, "Built with" badges (Flutter, Dart, Riverpod, go_router, Hive), a **Download**
  link to the latest release; then *The problem*, *Features* with screenshots (Home, Surah list, Hadith,
  Prayer times, Settings), *Install on Android* (allow unknown apps, then updates arrive in the app),
  *Build from source*, *Releasing* (link), *Credits* (GeoNames CC BY 4.0, adhan, fonts), *License*.
- Screenshots in `docs/images/`, taken from the web build at 375×812. The Quran reader page does not run on the
  web build (its font loader throws there), so it has no screenshot.
- `CHANGELOG.md` (Keep a Changelog + SemVer, tenantry's header), with `[Unreleased]` and `[1.0.0]`.
- `CONTRIBUTING.md`, `SECURITY.md`, `docs/RELEASING.md`, `LICENSE` (MIT).
- `.github/`: `CODEOWNERS` (`* @mfurqanwork`), `ISSUE_TEMPLATE/bug.yml` and `feature.yml`,
  `pull_request_template.md`, `dependabot.yml` (pub and GitHub Actions, weekly).

### Repository settings and rules (applied with `gh api` after this work merges, so the check names exist)

- Description, topics (`flutter`, `dart`, `quran`, `hadith`, `islam`, `prayer-times`, `android`, `riverpod`).
- Squash merge only, delete branch on merge, auto-merge allowed, wiki and projects off.
- Ruleset **Protect main** (tenantry's): no deletion, no force-push, linear history; pull request with 1 approval,
  code-owner review, stale reviews dismissed, last-push approval, threads resolved, squash only; required checks
  `check` and `changelog`, branch up to date. Bypass: repository admins, for pull requests only — so the owner
  can merge their own PRs while nobody pushes to `main` directly.
- Ruleset **Protect release tags** (`refs/tags/v*`): creation, update, deletion and force-push restricted;
  admins always bypass (they push the tags).

## Calls I made (the owner can overrule)

- Version code from the version name; first release v1.0.0.
- The release fails without signing secrets instead of publishing without an APK (the APK is the point here).
- Asset `sha256` digest passed to `ota_update` when present.
- Default install intent, not PackageInstaller mode.
- Update banner on Home in addition to the Settings row.
- Updater hidden in debug builds.
- No reader screenshot (doesn't run on web).

## License

**MIT** (owner's answer), as in the other two repos. The README's Credits section says the Quran text, fonts,
hadith data and GeoNames data keep their own terms.

## Left to the builder

Exact copy of README sections, badge colours, template wording, test names.
