# Releasing

A release is one tag. Pushing `v1.2.0` runs [`.github/workflows/release.yml`](../.github/workflows/release.yml),
which tests the app, builds a signed `Al-Matn-Hub-1.2.0.apk` and publishes it as the latest
[release](https://github.com/mfurqanwork/al_matn_hub_flutter/releases). Installed apps find it under
**Settings › App** and on Home, download it and open Android's installer.

## One-time setup: the signing key

Android installs an update only when it has the **same package name** (`com.pengopal.almatnhub`) and is signed
with the **same key** as the app already installed. Create the key once and keep it forever.

> **Back up the `.jks` file and its password** (a password manager is a good place). If either is lost, no
> installed copy of the app can ever be updated again; everyone would have to uninstall and reinstall.

1. Create the key. `keytool` asks for a password; if it also asks for a key password, give the same one.

   ```powershell
   keytool -genkeypair -v -keystore "$HOME\Desktop\JobHunt2025\android-signing\almatnhub-release.jks" -alias almatnhub -keyalg RSA -keysize 4096 -validity 10000 -dname "CN=Al-Matn Hub, O=Pengopal"
   ```

2. Give it to GitHub Actions as four repository secrets. The two password commands prompt for the value, so it
   never appears in your shell history.

   ```powershell
   [Convert]::ToBase64String([IO.File]::ReadAllBytes("$HOME\Desktop\JobHunt2025\android-signing\almatnhub-release.jks")) | gh secret set ANDROID_KEYSTORE_BASE64 -R mfurqanwork/al_matn_hub_flutter
   gh secret set ANDROID_KEY_ALIAS -R mfurqanwork/al_matn_hub_flutter -b almatnhub
   gh secret set ANDROID_KEYSTORE_PASSWORD -R mfurqanwork/al_matn_hub_flutter
   gh secret set ANDROID_KEY_PASSWORD -R mfurqanwork/al_matn_hub_flutter
   ```

3. Check: `gh secret list -R mfurqanwork/al_matn_hub_flutter` shows all four.

Never commit the key: `.gitignore` excludes `*.jks`, `*.keystore` and `key.properties`.

### Signing a local release build

`android/app/build.gradle.kts` signs with the release key when `ANDROID_KEYSTORE_PATH` is set (with
`ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`); otherwise a local release build is
signed with the debug key, which can't update a release install.

## Cutting a release

1. In a pull request:
   - Set the version in `pubspec.yaml`: `version: 1.2.0+10200`. The number after `+` is Android's version
     code, `MAJOR*10000 + MINOR*100 + PATCH`; CI computes the same number, so it must always grow.
   - In `CHANGELOG.md`, rename `## [Unreleased]` to `## [1.2.0] - YYYY-MM-DD` and add a new empty
     `## [Unreleased]` above it.
2. Merge it, then tag the merge commit on `main` and push the tag:

   ```powershell
   git checkout main
   git pull
   git tag v1.2.0
   git push origin v1.2.0
   ```

3. Watch **Actions › Release**. It:
   1. checks the tag is on `main`, matches `pubspec.yaml`, has a CHANGELOG section, and that the signing secrets
      exist;
   2. runs the same checks as CI;
   3. builds the APK, and fails if it was signed with the debug key;
   4. creates the release as a draft with the CHANGELOG notes, attaches the APK, then publishes it as latest.

If a run fails after the draft was created, fix the cause and **re-run the failed jobs**; the draft is reused.
To change a published release, publish a new version instead.

## How the app updates

- On launch (Android release builds only), the app asks
  `https://api.github.com/repos/mfurqanwork/al_matn_hub_flutter/releases/latest` for the newest release.
- When its version is higher than the installed one and it has an `.apk`, Home shows **Update available** and
  **Settings › App** says **Version x.y.z is available — tap to update**.
- Tapping downloads the APK (checked against GitHub's SHA-256 digest when there is one) and opens Android's
  installer. The first time, Android asks to allow installs from Al Matn Hub.
- Debug builds and other platforms never offer updates.
