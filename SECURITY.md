# Security

## Reporting a problem

Please don't open a public issue for a security problem. Report it privately through
**[Security › Report a vulnerability](https://github.com/mfurqanwork/al_matn_hub_flutter/security/advisories/new)**.
You'll get a reply within a week.

## Supported versions

Only the [latest release](https://github.com/mfurqanwork/al_matn_hub_flutter/releases/latest) gets fixes. The
Android app offers each new release under **Settings › App**.

## How updates are protected

- Every release APK is built by GitHub Actions from a tag on `main` and signed with the project's release key,
  which never enters the repository.
- Android only installs an update signed with the same key as the installed app.
- The app downloads updates from GitHub over HTTPS and, where GitHub publishes the file's SHA-256 digest, checks
  the download against it before installing.
