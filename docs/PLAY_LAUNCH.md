# Al-Matn Hub • first Google Play release

Prepared 1 January 2027 against Google's 2026 guidance and announced deadlines. The baseline is GitHub v1.8.0, commit 81b306f. The release is 1.9.0+10900 for Android phones and tablets. The intended publisher is Pengopal, a verified organization. This document records engineering work and proposals. It does not attest to Play Console status, rights clearance or legal sign-off.

**Status** — Version 1.9.0 (10900) was submitted for production review on 1 January 2027, free, in all available countries. It goes live automatically if approved. Unchecked items below have not been recorded as complete.

## 1. Organization and application identity

- [ ] Account owner checks that the Console developer account type is Organization. Retain the existing verified identity. Compare the legal business name, address and D-U-N-S record with the payments profile. Verify developer email and phone, Google-only contact details and website association with the Search Console owner. The per-app support email should be monitored. Keep private credentials out of tickets. See [account details](https://support.google.com/googleplay/android-developer/answer/13628312) and [contact requirements](https://support.google.com/googleplay/android-developer/answer/10840893).
- [x] Complete the [trader status declaration](https://support.google.com/googleplay/android-developer/answer/17594752) immediately for new accounts. For existing accounts the deadline is **1 February 2027**. Check whether this was already completed during signup. Google describes this as worldwide for active accounts, ahead of its EEA/UK marketplace change on 1 March. Decide based on actual business activities and geographic distribution. Free pricing alone does not establish status. Review the public business details Google will display.
- [ ] Review Android developer verification and registration of **com.pengopal.almatnhub**. Resolve any previous registration from APK distribution. Check status instead of assuming that the account's verification also registered the package. [Google's Play registration guide](https://developer.android.com/developer-verification/guides/google-play-console).
- [x] Create an app under Pengopal, choose English, App and Free. Accept the applicable program, export and signing declarations after review. Use Books & Reference if it best describes the final listing. Select only territories covered by redistribution rights and support. Once a listing has been offered free, [Google does not allow conversion to a paid download](https://support.google.com/googleplay/android-developer/answer/6334373).
- [x] Follow [the signing runbook](RELEASING.md). Google generated a new app signing key, and a separate upload key is registered. GitHub APK users must reinstall.

**Testing rule** — Google's [12 continuous testers for 14 days](https://support.google.com/googleplay/android-developer/answer/14151465) applies to personal accounts created after 13 November 2023. It is not an organization launch requirement. The internal and optional closed tests below are engineering recommendations. Follow any account-specific instructions in Console.

## 2. Android and product work

| Area | Implemented in this branch | Acceptance before production |
| --- | --- | --- |
| Updates | Removed GitHub client, OTA plugin, file provider and install permission. Added Google Play app-update 2.1.0 with a flexible prompt, byte progress, retry, store fallback and a user-initiated restart. | Test two real Play versions with the same signing identity. Never show an update on a failed check. |
| Privacy | No release INTERNET permission. No remote fonts. Backup opt-out, offline policy, location removal and manual city first. | Compare the final manifest, SDK disclosures, policy, Data safety and observed requests. Confirm backup restrictions on supported devices. |
| Home | Keep Now and Next. Use a prominent daily adhkar action, quieter reading and progress cards, and four shortcuts. The bottom bar supplies Quran, Hadith and Duas. Larger text stacks the cards. | Check navigation, touch targets, long city names, Arabic, dark theme and font scale at 320, 360 and 600+ dp. |
| Reading | Load the current Quran page font and its neighbours on demand. Preserve v1.8.0 bookmarks, local history, goals, Noor and Hasanat backup. | Review page turn, search, RTL, bookmarks and prayer date transitions. |
| Release | A manual main-branch workflow produces a signed AAB after CI. No automatic publication. | Confirm upload certificate, version codes, accepted bundle and Play-generated splits. |

**Platform thresholds.** Google's [target API requirement](https://support.google.com/googleplay/android-developer/answer/11926878) for new standard mobile apps and updates is API 36 as of 31 August 2026. The extension date has passed. The pinned toolchain targets 36, with minimum 24. Verify the compiled output after any Flutter upgrade. Check [16 KB page support](https://developer.android.com/guide/practices/page-sizes) for every native 64-bit library and delivered split. Test on a 16 KB image and verify getconf PAGE_SIZE returns 16384. A regular emulator does not cover this.

Google's [published size table](https://support.google.com/googleplay/android-developer/answer/9859372?hl=en-CA) currently lists a 500 MB compressed base module limit. Use App Bundle Explorer for the actual per-device compressed download. The local AAB file size is a separate measure. Keep the offline library in the base while it fits. Investigate duplicated fonts and unused assets before removing content or introducing downloads.

**Upcoming requirements.** Review [the October location announcement](https://support.google.com/googleplay/android-developer/answer/18100766) for 27 January 2027. The current feature is opt-in, foreground and approximate. Re-evaluate scope and any applicable [system location button requirements](https://support.google.com/googleplay/android-developer/answer/17033915) before targeting 37. Monitor [December's product requirements](https://support.google.com/googleplay/android-developer/answer/19029379) before 15 February 2027. Inspect Android vitals P90 memory and bitmap use, especially QCF font loading, large Hadith collections and repeat navigation. Check DEX size in Console. For apps above 10 MB DEX, review the 25% optimization, shrinking and obfuscation requirement.

## 3. Policy and declarations

- [ ] Publish the static Pengopal pages for [support](https://pengopal.com/al-matn-hub/) and [privacy](https://pengopal.com/al-matn-hub/privacy/). These are proposed destinations until deployed. Verify anonymous HTTPS 200 from outside the office, without sign-in, a PDF, location blocking or an editable document. Check light/dark, mobile and no JavaScript. Ensure the actual developer name, support inbox and retention practices match the policy before publication. Keep assets/privacy.json and the site's src/content/al-matn-privacy.json in sync.
- [x] Complete the [data inventory](PLAY_DATA_SAFETY.md) and link the policy in Console. The policy includes data use, retention, contact and deletion. A second standalone data use page is unnecessary. A local Hasanat profile has no sign-up or server identity. Revisit the [account deletion rules](https://support.google.com/googleplay/android-developer/answer/10144311) if accounts are added.
- [ ] [App content](https://support.google.com/googleplay/android-developer/answer/9859455) should reflect unrestricted access without credentials, no ads and no payment functionality. Check every additional form surfaced by Console, including health, financial or government declarations. Noor is an earned, non-transferable local counter with no cash redemption. Review actual behavior before answering.
- [ ] Complete IARC from the full corpus. Include potentially mature historical and religious material in the assessment. Choose [target audience](https://support.google.com/googleplay/android-developer/answer/9867159) based on intended users and marketing. Do not invent an age restriction or preselect a rating. If children are an intended audience, review all Families obligations and SDKs before distribution.
- [ ] Create a rights register for the Arabic text, translations, QCF glyphs, six Hadith datasets, Hisnul Muslim content, references, fonts, book covers and artwork. Record original source, license, proof of permission, territories and required attribution. The repository's MIT license covers code. The source and redistribution permissions for the English Hadith translations in particular are unresolved. Check GeoNames attribution, CC BY link and modification notice, and preserve Amiri's OFL. Obtain a qualified content review of text, citations, calculations and reward explanations. Remove or replace unverified material before publication.
- [ ] Use the [listing draft](PLAY_LISTING.md) and the [store graphics](../store/google-play/). Proofread Arabic and English, supply the final high-resolution icon and feature graphic and use real screenshots. The current source app icon is only 240 × 240. Obtain the master artwork for the 512 × 512 listing icon.

## 4. Release test matrix

See the [local validation record](PLAY_QA.md) for results and outstanding device checks.

| Check | Procedure and pass condition |
| --- | --- |
| CI | Analyze, full Flutter suite, bundletool validation, permission allowlist, package, version, certificate and 16 KB alignment. Confirm no unreviewed SDK or APK installer. |
| First use | Install offline. No permission prompt on launch. Open Quran, Hadith and duas. Deny location and notifications. Choose a city offline and open the timetable. Reopen after process death. |
| Permission changes | Allow approximate location only after opting in. Disable, change city, clear location during lookup, revoke permission and reopen. Check stale times and pending location-dependent alerts are removed. Check exact timing denied, granted, revoked and after reboot. |
| Prayer correctness | Verify Lahore, a DST city and a high-latitude city against the chosen method. Check day change, Friday, Hijri adjustment, Qiyam after midnight, local masjid times and timezone changes. |
| Readers | Check Arabic shaping, first/last pages, missing glyphs, quick page turns, search, back, bookmark persistence and counters. Verify large lists and restore on a fresh profile. Reject malformed files without losing existing progress. |
| Devices | Minimum API 24, common mid-range Android, Android 14, 15, 16 and current 17. Include physical phone, tablet, narrow split screen, TalkBack and 200% font size. Test cold start under memory pressure and low storage. |
| Play installation | Run Console pre-launch report. Resolve crashes, ANRs and accessibility warnings. Check downloads, splits, integrity, Play Store presence and a clean install after removing the GitHub APK, including Hasanat restore. |
| Play updates | Start with a lower version installed from Play under an eligible tester account. Publish a higher code on its track. Verify notice, cancel, repeat tap, download progress, app background, kill/reopen, ready state, restart and retained data. Ensure the same code offers no update. Test unavailable Play Store and offline conditions. |

Google's [flexible update flow](https://developer.android.com/guide/playcore/in-app-updates/kotlin-java) and [test instructions](https://developer.android.com/guide/playcore/in-app-updates/test) explain eligibility. Internal app sharing can exercise two test builds, but uses its own test certificate.

## 5. Submission and operations

1. Internal track first. Record device, OS, versionCode, cert, tester account eligibility, observed behavior and screenshots. Promote a tested artifact if nothing changes. A closed pilot is optional for broader feedback.
2. Resolve pre-launch report findings, Policy status messages and any outstanding verification. Recheck every declaration against the exact build. Confirm the distribution countries and support cover. Send for production review only with release authorization.
3. Plan the first public release around the approved countries. Do not assume a percentage rollout or managed publishing is available for the first release. For later updates use staged rollouts where offered. Monitor crashes, ANRs, memory, update adoption, support and text corrections daily during the first week.
4. If a regression appears, halt any active staged rollout, preserve evidence and issue a higher-code fix. Do not rely on a version downgrade. For data loss or text corruption, pause promotion immediately. After launch, share the verified Play URL and the [reinstall steps](RELEASING.md#moving-from-a-github-apk) with previous APK users.
