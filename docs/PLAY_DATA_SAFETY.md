# Al-Matn Hub • Data safety working sheet

Candidate 1.9.0+10900. Review again for the exact Play build and all active versions and territories. The entity named in the draft is Pengopal Technologies (Pengopal), using hello@pengopal.com from the company site. Confirm the public name and actual support practices. Read the [User Data policy](https://support.google.com/googleplay/android-developer/answer/10144311) and [Data safety definitions](https://support.google.com/googleplay/android-developer/answer/10787469) before filing.

## Evidence and proposed treatment

| Data or action | Where it goes and why | Proposed treatment to verify |
| --- | --- | --- |
| City, approximate coordinates, zone and prayer/masjid options | Android supplies approximate location on opt-in. Local city database and prayer calculations. SharedPreferences remembers the selection. No background location request. | On-device processing only for this app. Explain access in the privacy policy. Manual city works without permission. Verify geolocator_android and Google location service behavior on a device. |
| Reading position, Quran and Hadith bookmarks, duas and favourites | Local app storage for resuming and saving. | Treat as sensitive. No transmission to Pengopal. On-device data alone is outside Google's collection definition. |
| Religious reading activity, goals, streaks and profile choices | Local Hasanat activity, rewards, avatar and settings. No login, public profile, payment method or real currency. | No account creation or financial transaction. Check the form against the final build. Never include this data in diagnostic logs. |
| Reminders | Local notifications scheduled by Android, including optional exact timing, reboot rescheduling and a goal reminder. | No push token or remote messaging. Explain lock-screen visibility. Denying permissions must leave the reader usable. |
| Manual backup | Android document picker with EXTRA_LOCAL_ONLY. User explicitly exports/imports plain JSON with activity, rewards and goals. No storage-wide access. Android automatic backup and transfer are opted out in this build. | Keep files private. A user can separately send or copy the file. Deleting app storage does not erase exports. Check device-specific restore behavior. |
| Play updates | Play Store processes device metadata, app version, installed modules and asset packs for eligibility and download sizing. Google describes encrypted processing, no third-party transfer and deletion after a fixed period. | Reconcile the SDK guidance with Console's data categories, system-service treatment and the actual install. Do not infer a persistent device ID from the word metadata. Never promise zero data processing. |
| Support | A person may choose to email the company. Email address and message are received outside the app to answer requests. | Confirm who accesses the inbox and deletion practice. Avoid collecting private backups or coordinates. The in-app policy renders locally without a WebView. |
| Public website | Cloudflare serves the static pages. Site analytics are disabled on the app support and privacy paths. | Check production headers, redirects, bot challenges and any injected analytics. Website traffic and email are distinct from reading activity in the app. |

## Console sign-off

1. Open App content → Data safety. Apps exclusively on internal testing are exempt from the form. Prepare it before any closed, open or production rollout. Inventory every SDK, including transitives. Compare the release manifest with the permission list in tool/check_play_bundle.py.
2. Run the release build offline and online. Inspect Android network activity for the app UID and relevant system services during first open, location, notifications, exports, updates and error handling. No app INTERNET permission is useful evidence but does not settle SDK disclosures.
3. Review [Play Core's disclosure](https://developer.android.com/guide/playcore/in-app-updates#data-safety) and Google Play services location guidance. If no reportable off-device user data remains, select no collection or sharing. If a reportable type is identified, document it, its purposes, required/optional status, ephemeral processing, encryption and sharing exceptions. Update both policy copies before submission. Do not claim an independent security audit.
4. Confirm the app has no account creation path. Clear saved location in Settings → Privacy & data. Clear Android app storage for all local records. Delete separate manual exports in Files. Do not suggest a remote delete endpoint for local-only records. Revisit immediately if accounts, remote sync, analytics or crash reporting are added.
5. Supply the public [policy URL](https://pengopal.com/al-matn-hub/privacy/) only after the deployment passes anonymous access checks. Review the rendered Play listing against actual behavior. Save the completed declaration and review date with the release record.

## Permissions

Use ACCESS_COARSE_LOCATION only when the user requests automatic prayer location. The user can choose a city, stop automatic refresh, clear the saved location or revoke permission. POST_NOTIFICATIONS is opt-in. SCHEDULE_EXACT_ALARM is optional special access for time-sensitive alerts with an inexact fallback. RECEIVE_BOOT_COMPLETED reschedules local reminders. VIBRATE covers haptics. The dynamic receiver permission is package-scoped. The Play candidate excludes fine/background location, external storage, USE_EXACT_ALARM and APK installation. Debug/profile builds can have INTERNET for development.

See [Google Play permission rules](https://support.google.com/googleplay/android-developer/answer/16558241) and [Android's exact alarm guidance](https://developer.android.com/about/versions/14/changes/schedule-exact-alarms). The earlier APK installer is incompatible with Play self-update rules. Do not restore it or direct Play users to another APK.
