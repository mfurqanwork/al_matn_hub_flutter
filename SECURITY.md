# Security

## Reporting a problem

Please don't open a public issue for a security problem. Report it privately through
**[Security › Report a vulnerability](https://github.com/mfurqanwork/al_matn_hub_flutter/security/advisories/new)**.
You'll get a reply within a week.

## Supported versions

Only the latest stable release receives fixes. The Play candidate is under test.
Existing GitHub builds retain their original updater until replaced.

## How updates are protected

- Google Play checks the upload certificate and signs delivered APKs with the app signing key.
  Preserve the original signing identity for existing Android installations.
- The Play build has no self-install permission or GitHub download client. The Play Store
  manages installation after user consent. Never send signing credentials in an issue.
- See [the release runbook](docs/RELEASING.md) for certificate checks and migration testing.
