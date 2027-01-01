# Android releases through Google Play

Use the [launch checklist](PLAY_LAUNCH.md) for account, listing and policy work. The Play branch targets com.pengopal.almatnhub. Version 1.8.0 (10800) was distributed as a signed GitHub APK. The proposed first Play test is 1.9.0 (10900). Reserve each code once. Check the highest uploaded code before every build.

## Known migration baseline

On 1 January 2027 the [published v1.8.0 APK](https://github.com/mfurqanwork/al_matn_hub_flutter/releases/tag/v1.8.0) matched the release asset digest. Android SDK apksigner verified the APK and aapt confirmed com.pengopal.almatnhub, code 10800. The tag resolves to 81b306fe958b0312a01da7bc77795d384cac0d0f.

| SHA-256 | Value |
| --- | --- |
| **App signing certificate to compare with Play** | C1:85:18:49:67:7C:CE:8E:A4:6F:6D:9F:C8:17:59:D0:A8:71:74:06:0E:A6:18:ED:FB:6C:93:01:EE:3F:7B:25 |
| APK file digest, for the old download only | e7ebf8de0a2f3379576d8a0af5f56520c8b9b8ecd92a326d243ff5f16e34d089 |

The upload key should have its own certificate fingerprint. The fingerprint above identifies the key for installed applications. This comparison cannot establish that a private key backup is accessible or that Google Play has enrolled the right key.

## Protect existing installations

1. On a trusted machine, check the signing certificate of an authentic 1.8.0 release APK with Android SDK Build Tools. Compare its SHA-256 fingerprint to the original release keystore. Do not print or transmit passwords, keystore bytes or private keys.

   ```sh
   apksigner verify --print-certs Al-Matn-Hub-1.8.0.apk
   keytool -list -v -keystore /secure/path/original.jks -alias YOUR_ALIAS
   ```

2. Retain an offline backup of the original signing key and recovery information. Confirm the organization controls the package under Android developer verification. If asked to prove control, follow the Play Console flow for an existing package.
3. In Play App Signing, choose the existing app signing key before the first rollout. Use Google's Console-provided PEPK tool and the exact encryption instructions shown for this app. Confirm the **app signing** certificate in Console matches the old APK. A new, unrelated Google-generated signing key would prevent direct updates over the GitHub install. If the old key cannot be recovered or the fingerprints differ, stop and plan a migration.
4. Generate and register a separate upload key. Store it in a protected location outside this repository. Keep this certificate fingerprint separate from the app signing fingerprint. Google checks your upload and signs the delivered APKs with the app signing key.
5. On a spare device, install the genuine old APK, set a city, bookmark a page and record progress. Opt in to the internal test using the intended Google account. Open the Play listing and try Update. Verify that all data survives. An update depends on Play ownership, account, track, region, version and signing eligibility. Do not advise uninstalling. The manual backup covers Hasanat, not all app data.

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

The previous tag workflow published an APK. This branch replaces it with **Actions → Play bundle → Run workflow** from main. It runs CI and checks the upload signature, native libraries, bundle configuration and permissions. Configure separate repository secrets PLAY_UPLOAD_KEYSTORE_BASE64, PLAY_UPLOAD_KEYSTORE_PASSWORD, PLAY_UPLOAD_KEY_ALIAS and PLAY_UPLOAD_KEY_PASSWORD, plus the non-secret variable PLAY_UPLOAD_CERT_SHA256. Only use this option if repository access and artifact visibility are appropriate. The workflow retains the signed artifact for seven days. It never publishes to Play or GitHub Releases. The previous signing secrets have not been changed.

Download the artifact, check the logged digest and upload the AAB manually to the Play internal track. After signing and eligibility checks, follow the test and release steps in [PLAY_LAUNCH.md](PLAY_LAUNCH.md). A Git tag alone no longer releases an update.

## What users see

Release Android builds consult the Google Play client on launch and resume. Settings supports manual checks. Home displays an eligible update. Play prompts for consent and manages the download. Both surfaces display progress and the actual downloaded bytes when available. A downloaded update waits for a restart action. An unavailable flexible flow can open the Play listing. A failed eligibility check never announces a new release. Debug and non-Android builds show only the installed version.

Old copies do not acquire the new updater remotely. Once the listing is live, add a migration notice and the verified Play listing link to the existing distribution channels. Do not publish a higher-code legacy APK that could strand users ahead of Play.
