# Android releases through Google Play

Use the [launch checklist](PLAY_LAUNCH.md) for account, listing and policy work. The package is com.pengopal.almatnhub. Version 1.8.0 (10800) was the last signed GitHub APK. Version 1.9.0 (10900) is the first Play release, submitted for production review on 1 January 2027. Reserve each code once. Check the highest uploaded code before every build.

## Signing keys

Google Play uses a **new app signing key that Google generated and holds**. The GitHub APK key was not transferred. We hold a separate upload key, which only proves to Google that a bundle came from us.

| Key | Held by | Certificate SHA-256 |
| --- | --- | --- |
| Play app signing key | Google | Shown in Play Console under App signing |
| Play upload key (alias `upload`) | Pengopal, outside this repository | 65:36:44:EC:D6:EC:EA:A1:C6:A2:7E:74:46:F2:51:96:C8:90:E9:4B:CB:D2:3D:74:C5:72:DC:10:30:1D:30:37 |
| Old GitHub APK key, 1.8.0 and earlier | Pengopal, retired | C1:85:18:49:67:7C:CE:8E:A4:6F:6D:9F:C8:17:59:D0:A8:71:74:06:0E:A6:18:ED:FB:6C:93:01:EE:3F:7B:25 |

Sign every Play bundle with the upload key. Keep an offline backup of the keystore and its password. If the upload key is lost or exposed, the account owner can request an upload key reset in Play Console. Never commit or print keystore bytes or passwords.

## Moving from a GitHub APK

Android will not install the Play version over a GitHub APK because the signatures differ. Once the listing is live, tell existing users to:

1. Save a Hasanat backup in Settings. This backup was added in 1.8.0.
2. Note their bookmarks, city and other settings. The backup does not include them.
3. Uninstall the old app. This erases its local data.
4. Install from Google Play and restore the backup before reading.

Do not publish another APK on GitHub. Keep 1.8.0 marked as the latest GitHub release until the Play listing is live, because older copies look there for updates.

See [Play App Signing](https://support.google.com/googleplay/android-developer/answer/9842756), [package registration](https://developer.android.com/developer-verification/guides/google-play-console) and [how app updates work](https://developer.android.com/google/play/app-updates).

## Build and verify

Use Flutter 3.41.1 as pinned in CI. Update pubspec.yaml and CHANGELOG.md on the release branch. Keep the existing version convention, e.g. 1.9.1+10901 for the next test. Never reuse an uploaded versionCode. Promote the exact tested artifact between Play tracks.

```sh
flutter pub get --enforce-lockfile
flutter analyze --no-fatal-infos
flutter test
flutter build appbundle --release --no-pub
python tool/check_play_bundle.py build/app/outputs/bundle/release/app-release.aab --bundletool build/bundletool.jar
jarsigner -verify build/app/outputs/bundle/release/app-release.aab
keytool -printcert -jarfile build/app/outputs/bundle/release/app-release.aab
```

Get [bundletool 1.18.3](https://github.com/google/bundletool/releases/tag/1.18.3) from Google and verify the SHA-256 against the release workflow. The preflight validates the bundle, reads its compiled manifest, checks the permission allowlist, version, privacy asset and 16 KB alignment. Check signing separately. The AAB is not an installable APK.

Local release builds use the debug key when ANDROID_KEYSTORE_PATH is unset. These builds are **for local testing only**. For a real upload use a secure build environment with ANDROID_KEYSTORE_PATH, ANDROID_KEYSTORE_PASSWORD, ANDROID_KEY_ALIAS and ANDROID_KEY_PASSWORD pointing to the registered upload key. Verify the certificate before upload. Do not commit secrets or distribute locally signed test builds.

## Manual CI option

The previous tag workflow published an APK. It is replaced by **Actions → Play bundle → Run workflow** from main. It runs CI and checks the upload signature, native libraries, bundle configuration and permissions. Configure separate repository secrets PLAY_UPLOAD_KEYSTORE_BASE64, PLAY_UPLOAD_KEYSTORE_PASSWORD, PLAY_UPLOAD_KEY_ALIAS and PLAY_UPLOAD_KEY_PASSWORD, plus the non-secret variable PLAY_UPLOAD_CERT_SHA256. Only use this option if repository access and artifact visibility are appropriate. The workflow retains the signed artifact for seven days. It never publishes to Play or GitHub Releases. The previous signing secrets have not been changed.

Download the artifact, check the logged digest and upload the AAB manually to the Play internal track. After signing and eligibility checks, follow the test and release steps in [PLAY_LAUNCH.md](PLAY_LAUNCH.md). A Git tag alone no longer releases an update.

## What users see

Release Android builds consult the Google Play client on launch and resume. Settings supports manual checks. Home displays an eligible update. Play prompts for consent and manages the download. Both surfaces display progress and the actual downloaded bytes when available. A downloaded update waits for a restart action. An unavailable flexible flow can open the Play listing. A failed eligibility check never announces a new release. Debug and non-Android builds show only the installed version.

Old copies do not acquire the new updater remotely. Once the listing is live, add a migration notice and the verified Play listing link to the existing distribution channels. Do not publish a higher-code legacy APK that could strand users ahead of Play.
