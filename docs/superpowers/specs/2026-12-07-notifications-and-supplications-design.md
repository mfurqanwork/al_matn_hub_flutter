# Notifications and Supplications (Hisnul Muslim) — design

Target release: **v1.3.0**, shipped through the usual GitHub release flow (`docs/RELEASING.md`).

## Why

The owner wants a Supplications (duas) section like the one in the *Wa Iyyaka Nastaeen* app: a grid of coloured
category cards, and a reader showing the Arabic text, the repeat count, the English translation and the reference.
They sent two screenshots of that app as a model for the layout only. Its text is not to be copied.

The main use is **reading the morning and evening adhkar every day**. Browsing the rest of the book comes second.

Daily adhkar need a reminder, so the owner also asked for a **general notification system**. Any feature can use it,
and it gets a Notifications section in Settings where each type of notification can be turned on or off. v1.3.0
includes two kinds of notification: adhkar reminders and prayer-time alerts.

Success means:
- After Fajr, a notification says it's time for the morning adhkar. Tapping it opens Morning Adhkar at the first dua
  not yet read today.
- The reader counts repeats with one tap, moves on by itself, and shows "7 of 24"-style progress that survives the
  app being closed.
- At each prayer time the owner has turned on, a notification says "Dhuhr — it's time for Dhuhr", even if the app
  hasn't been opened that day.
- Settings › Notifications can turn every type on or off, and a new type added later automatically gets its own
  switch.

## Goals

### Part 1 — Notification system

1. **The rolling window (option A, chosen by the owner).** Each time the alerts are refreshed, the app works out every
   alert due in the next **7 days** from the current settings and prayer times. It schedules them with
   `flutter_local_notifications` and cancels any pending alert that no longer belongs. There is no background job and
   no server.
2. **When the app refreshes:** on launch, on resume, when a notification switch changes, when the city, calculation
   method, Asr method or Hijri adjustment changes, and when the exact-timing permission is granted.
3. **The source of truth is the app's settings plus the prayer calculation.** The phone's list of pending alerts is
   only a copy, and the app rebuilds it on every refresh. Run the same refresh twice in a row and nothing should
   change.
4. **A list of notification types.** Each type declares its id, its title in Settings, its subtitle, its default,
   and a pure function `(settings, prayer days, now) → list of alerts`. Adding a type later means adding one entry;
   the Settings switch and the scheduling come with it.
5. **Types in v1.3.0:**

   | Type | Fires | Tap opens |
   |---|---|---|
   | Fajr, Dhuhr, Asr, Maghrib, Isha alert (5 types, one switch each) | at the prayer's start time | Home (`/home`) |
   | Morning adhkar | Fajr + 20 min | Morning Adhkar reader |
   | Evening adhkar | Asr + 20 min | Evening Adhkar reader |

   That makes at most 7 a day, about 49 across the window, which stays under iOS's limit of 64 pending notifications.
   Sunrise and Qiyam are times, not prayers, so they get no alert.
6. **The "keep alerts going" notice.** When any type is on, one extra notification is scheduled just after the last
   alert in the window: "Open Al-Matn Hub to keep your reminders coming". It is always replaced by the next refresh.
7. **Settings › Notifications** is a new section between "Prayer times" and "App":

   ```
   Notifications
     Allow notifications                         [on]
     Exact timing   Alerts arrive on the minute  [off]
     ── Prayer alerts ──
     Fajr   Dhuhr   Asr   Maghrib   Isha         [on] each
     ── Adhkar ──
     Morning adhkar   20 min after Fajr          [on]
     Evening adhkar   20 min after Asr           [on]
   ```

   - With **Allow notifications** off, the switches for each type are greyed out and nothing is scheduled.
   - Each switch for a type is saved in SharedPreferences, as the other settings are.
8. **Permissions.**
   - Android 13 and later asks for the notification permission the first time a notification switch is turned on.
     Turning a switch on is what triggers the request; the app never asks at launch.
   - If the user refuses, the switch goes back off and a snackbar explains how to allow notifications in system
     settings.
   - **Exact timing** asks for Android's "Alarms & reminders" permission (`SCHEDULE_EXACT_ALARM`). If it's refused
     or later revoked, alerts are scheduled as inexact (`inexactAllowWhileIdle`) and may arrive a few minutes late.
     The app never declares `USE_EXACT_ALARM`.
9. **Alerts need a location.** Prayer and adhkar alerts are worked out from prayer times. With no city set, nothing is
   scheduled, and the Notifications section shows "Set your city to get prayer and adhkar alerts", linking to the
   city picker.
10. **Tapping a notification** opens the route stored in its payload as a plain string (a `go_router` location),
    including when the tap cold-starts the app.
11. **Android channels:**
    - "Prayer alerts" at high importance, with the default sound;
    - "Adhkar reminders" at default importance;
    - "Reminders" for the keep-going notice, at low importance.

### Part 2 — Supplications

12. **Content: Hisnul Muslim** (*Fortress of the Muslim*, Sa'id ibn Ali ibn Wahf al-Qahtani), shipped inside the app
    as `assets/duas/hisnul_muslim.json` and read offline.
    - It is generated once by a script in `tool/` from the book's own site's API (hisnmuslim.com: chapters, Arabic,
      English, `REPEAT`).
    - The script fills in each dua's **reference** from a second source, the Hugging Face set
      `M-AI-C/hisnulmuslim`, which has a reference field.
    - The generated file is committed. The app never calls the network for duas.
13. **Morning and evening as separate lists.** The book has a single chapter, 27, for both, with morning wording such as
    أَصْبَحْنَا. The script builds a **Morning** list and an **Evening** list from it. For the few duas whose wording
    changes in the evening (أَصْبَحْنَا → أَمْسَيْنَا, "this day" → "this night", and so on), the evening text and its English
    come from a small overrides file in `tool/`, taken from the book's own wording (see Constraints).
14. **Categories.** The book's ~130 chapters are grouped into about 25–30 categories, as in the reference app: Morning,
    Evening, Sleep, Waking up, Prayer, Wudu, Home, Travel, Food, Illness, Distress, Protection, and so on.
    - The mapping from category to chapters lives in `tool/` and is written into the JSON.
    - Each category has a colour and a Material icon.
15. **The Supplications home** (route `/duas`):
    - a 2-column grid of category cards, each with a coloured background, its icon at the top right, and the title in
      large text at the bottom left (as in the first screenshot);
    - Morning and Evening come first;
    - the app bar has search, ★ favourites, and -A / +A text size.
    - Tapping a category with one chapter opens the reader. With several, it opens a list of the category's chapters.
16. **The reader** (route `/duas/:categoryId` or `/duas/chapter/:chapterId`), one dua per page with a `PageView`:
    - a thin progress bar under the app bar, and the title of the chapter or list;
    - the Arabic in Amiri, right-to-left, followed by the repeat count as "[3x]" when it's above 1;
    - a ✿✿✿ divider, the English, and a **References** heading with the reference;
    - a round **tap counter** at the bottom centre showing the repeats left (3 → 2 → 1). When it reaches zero, it
      vibrates lightly and moves to the next dua;
    - swiping still works without counting;
    - the app bar has ★ (favourite this dua) and a list icon that jumps to any dua in the list;
    - the text size from -A / +A applies here and is saved.
17. **Daily progress for Morning and Evening.**
    - The repeats left for each dua, and the page reached, are saved per *session*.
    - A Morning session runs from Fajr until the next Fajr. An Evening session runs from Asr until the next Asr.
    - Reopening the list during a session continues where the user left off. A new session starts fresh.
    - Without a city set, sessions fall back to calendar days.
18. **On Home:**
    - a time-aware **adhkar card** under the prayer carousel: "Morning Adhkar · 7 of 24" from Fajr until Asr, and
      "Evening Adhkar" from Asr until Fajr. It reuses `ContinueReadingBanner` and opens the reader;
    - a **Supplications** card in Quick Actions next to Quran and Hadith Books.
19. **Bottom navigation:** a 5th tab, **Duas**, between Hadith and Bookmarks (the owner may overrule this, see the
    calls below).
20. **Search** looks through titles, the English text and the Arabic text, with Arabic diacritics ignored. A result
    opens the reader at that dua.
21. **Favourites:** ★ on any dua. Favourites open as their own list in the reader. They're stored in Hive or
    SharedPreferences, separately from the Quran bookmarks.
22. **Attribution:** Settings › About gets a line "Duas: Hisnul Muslim, al-Qahtani · text via hisnmuslim.com".

## Non-goals

- Adhan audio or custom sounds; the notification sound is the system default. A future "adhan sound" type can be
  added.
- Background refresh (`workmanager`), server push, or alerts that survive more than 7 days without opening the app.
- Dua audio playback, though the source has audio URLs. Left for later.
- Translations other than English, transliteration, Urdu.
- Copying any text, notes, icons or colours from the Wa Iyyaka Nastaeen app. Only its layout is the model.
- A home-screen widget, or a dark theme for the reader. The app is light-themed, and the reader follows it.
- Letting the user choose adhkar reminder times beyond the fixed +20 min. That can be a later setting.

## Anti-goals (would count as failure even if it "works")

- Duplicate or stale alerts after the city or settings change, such as a Dhuhr alert at yesterday's city's time.
- Asking for notification permission at launch, before the user has turned anything on.
- Any network call to show duas.
- Arabic text that is cut off, rendered left-to-right, or missing its diacritics.

## Constraints

- Flutter app with Riverpod 3 and go_router 17, organised by feature under `lib/features/`. Settings live in
  SharedPreferences and cached data in Hive.
- Prayer times come from `lib/features/prayer_times/domain/` (`prayerWeekProvider`, `PrayerSlot`). The times are
  absolute instants, worked out in the **city's** time zone (`PrayerLocation.timezone`). Prayer alerts are therefore
  one-off instants, not wall-clock repeats, and must be scheduled at that instant whatever the device's time zone.
- The app is mainly distributed as an Android APK from GitHub releases. iOS should build, but it gets no testing on a
  device.
- `flutter_local_notifications` must be imported in exactly one file, the gateway adapter. All the scheduling maths
  (which alerts, at what times, with what ids) must be pure Dart with an injected clock, so it can be tested without a
  phone.
- Android needs `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED` (the plugin's boot receiver re-arms pending alerts),
  `SCHEDULE_EXACT_ALARM`, and core library desugaring, which `flutter_local_notifications` requires.
- **License risk:** neither hisnmuslim.com nor the Hugging Face set states a license. The Arabic is classical text; the
  English translation's terms are unknown. The app is free and non-commercial, and gives attribution (goal 22). **The
  owner accepts this risk** and chose to go ahead with credit.
- **Evening wording comes only from the source.** The evening variants in the overrides file must be taken from the
  book's own text and notes (for example "and in the evening say: أَمْسَيْنَا…"), never written from memory. When the
  source gives no evening wording for a dua, the evening list uses the morning text unchanged. The converter also
  writes a review sheet (`tool/duas_evening_review.md`) listing every morning→evening change and each dua flagged as
  morning-only or evening-only. Reviewing it is optional.

## Approaches considered

**Notifications** (the owner chose A):
- **A. A 7-day rolling window, refreshed whenever the app opens.** One package, offline, testable. Alerts stop if the
  app isn't opened for over a week, and the keep-going notice covers that. *Chosen.*
- **B. A plus a daily `workmanager` refresh.** Keeps going without the app being opened, but adds a package, and
  phone makers often kill background jobs. Can be added on top of A later.
- **Server push (FCM).** Ruled out: the app has no backend, and the server would need each user's location.

**The dua content** (the owner chose Hisnul Muslim):
- **Hisnul Muslim, converted to the app's own JSON by a `tool/` script.** *Chosen.* Offline, the same pattern as
  `assets/hadith/`, and the morning and evening split and the categories can be shaped at build time.
- The owner writing their own list: more work, with no gain for daily adhkar.
- Reading the API at runtime: needs the network and gives no control over categories or the evening wording.

## Decided by the owner

- Content source: Hisnul Muslim.
- Main use: daily morning and evening adhkar.
- A general notification system with one switch per type in Settings, shipped in the same release.
- Types in v1.3.0: adhkar reminders and prayer-time alerts.
- Scheduling: the rolling window (A).
- Text from hisnmuslim.com plus the Hugging Face references, despite no stated license, with credit in About.

## Calls made by Claude (the owner can overrule them)

- The window is 7 days, plus the keep-going notice.
- Adhkar reminders fire at Fajr + 20 min and Asr + 20 min, with no custom time in v1.3.0.
- Every switch defaults to **on** once Allow notifications is on. Allow notifications defaults to **off** until the
  user turns it on, which is what triggers the permission request.
- The Exact timing switch is opt-in.
- Duas gets a 5th bottom tab, as well as the Home card and the Quick Actions card.
- The reader follows the app's light theme. The category cards use muted colours that sit well with the app's green
  `#007A33`, gold `#B8860B` and brown `#8B4513`.
- Favourites are kept apart from the Quran bookmarks.
- Morning and Evening sessions reset at the next Fajr and the next Asr.
- **What counts as "read":** a dua is read once its counter reaches zero *or* the user swipes forward past it (some
  people count on their fingers). Each session saves the set of read dua ids and the repeats left on the current dua.
  "7 of 24" counts read duas, and the reader and notification taps resume at the first unread dua.
- **Missing references:** if the converter can't match a dua to a reference, it ships the dua without one, the reader
  hides the References heading for it, and the converter prints every gap so it can be reviewed.

## Left to the builder

- Exact file layout (follow `lib/features/<feature>/{data,domain,presentation}`, with the notification engine under
  `lib/core/notifications/` and `lib/services/notifications/`, or the nearest equivalent this repo already uses).
- Deterministic ids: fold the type, the date, and the instant and content into the id, so an edited time becomes a new
  id.
- The category list, its colours and its icons.
- The JSON schema of `hisnul_muslim.json`, as long as it carries: chapter id and title, category, and for each dua its
  id, Arabic, English, repeat count, reference, and morning/evening flags.
- Tests:
  - pure tests for the scheduler: the window, budget, settings off, no city, a city change, idempotence, and the
    city's time zone differing from the device's;
  - converter tests on a fixture;
  - session reset logic;
  - widget tests for the counter and the Settings section.
- Known gaps in the code to handle:
  - `prayerWeekProvider` covers only today to +3 days, so the scheduler computes its own 7 days ahead with the same
    calculation;
  - `SplashScreen` always goes to `/home`, so a notification tap that cold-starts the app must be routed after the
    splash;
  - the tab indexes in `main_screen.dart` are hard-coded and must take the new Duas tab into account.
- Before any UI task, run `ui-consistency:finding-patterns` so the new screens follow the existing Hadith and Settings
  pages.
