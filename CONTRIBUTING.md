# Contributing

Thanks for helping. Al-Matn Hub is a Flutter app; everything below runs on Windows, macOS or Linux.

## Set up

1. Install [Flutter](https://docs.flutter.dev/get-started/install) **3.41.1** (stable), the version CI uses.
2. `flutter pub get`
3. `flutter run` on an Android device or emulator.

## Make a change

1. Branch from `main`.
2. Write the test first where you can. Tests live in `test/`, next to the feature they cover.
3. Before you push:

   ```sh
   flutter analyze --no-fatal-infos
   flutter test
   ```

4. Add a line to `CHANGELOG.md` under `[Unreleased]` saying what changed for someone using the app. A change
   that no one using the app would notice (tests, docs, CI) can skip it: ask for the `skip-changelog` label.
5. Open a pull request against `main` and fill in the template.

## How `main` is protected

- Changes reach `main` only through a pull request, squash-merged, with one approving review from the code owner.
- The `check` (analyze + test) and `changelog` checks must pass, on a branch that is up to date with `main`.
- No force-pushes, no deleting `main`, and release tags (`v*`) can only be created by maintainers.

## Releases

Maintainers prepare an Android App Bundle for Google Play through a manual workflow. For signing and testing, see [docs/RELEASING.md](docs/RELEASING.md).
