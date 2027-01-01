# Local Play candidate validation

1 January 2027 · app commit 48d127e · 1.9.0+10900 · website commit 124a0a8

## Passed locally

- 473 Flutter tests passed. Analysis reported 29 informational diagnostics, with no errors or warnings.
- Three extra local widget renders at 360 × 640 logical pixels covered Home, Settings and Quran page 3 using a fixed city and time and test providers. The reader rendered the bundled QCF page font and verse markers. These checks isolate layout from startup and device services.
- Verified bundle structure, app ID and version, API 36 target, expected permissions, 604 page archives and 16 KB alignment for six native 64-bit libraries. The compiled release manifest omits INTERNET and REQUEST_INSTALL_PACKAGES.
- Android zipalign passed on four APK splits generated for the x86_64 test phone. Bundletool estimated 96,631,274 bytes for that configuration. Other devices may differ.
- Local AAB size was 136,809,424 bytes. SHA-256 was `8BD6A4C19EC621C533F294C6D32FA7B98660954AEDE871D3C0512AB744236F99`. This build uses a debug certificate. **Never upload it.** Rebuild with the registered upload key and repeat the checks on the exact artifact sent to Play.
- The Android 16 emulator accepted installation and reported successful activity launch. Its host process crashed repeatedly, preventing a complete walkthrough. Launch alone does not establish reliable startup, notification delivery or location behavior.
- The Pengopal site passed static checks, six unit tests and eight browser tests. The production build generated nine pages. App and site policy data matched locally.

## Submitted build

- The bundle sent to Play is signed with the registered upload key. SHA-256 is `7FCD9DAB6EA6929F7C17225C9DE83F03CF96CE57A445738013F8AC34CE365B38`.
- Play accepted it with no errors or warnings. The owner installed it from the internal test and confirmed it works on a phone.
- An update from one Play version to the next has not been tested. Check it with the next release.

## Before public release

Follow the [release test matrix](PLAY_LAUNCH.md#4-release-test-matrix). Keep evidence of a reinstall and Hasanat restore after GitHub v1.8.0, two Play versions with a real update offer, and a physical-device walkthrough. Verify the 16 KB runtime separately. Check denial and revocation of permissions, notification timing, Arabic text and navigation, retained data, and accessibility. Record Console pre-launch findings. Deploy and check the final public support and privacy URLs before submission.
