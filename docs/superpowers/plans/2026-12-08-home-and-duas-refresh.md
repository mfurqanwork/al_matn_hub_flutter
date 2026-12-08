# Home, Duas and Masjid Times (v1.6.0) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ship v1.6.0:
- a cleaner Home (layout B, 4-tab bar, 7 quick actions);
- after-prayer adhkar per prayer;
- duas with instructions moved to notes, and with transliteration;
- masjid times with their own alerts;
- prayer cards that follow the prayer day;
- an emerald hasanat note.

**Architecture:**
- **Dua content** is fixed in curated JSON inputs to `tool/build_duas.dart`, which regenerates `assets/duas/hisnul_muslim.json`. The app reads the new fields: `note`, `kind`, `transliteration` and `formerIds`.
- **After-prayer sets** are five new `AdhkarKind` values whose lists the build writes into the asset's `adhkar` map. They reuse the adhkar reader, progress and hasanat as they are.
- **Masjid times** are a prefs-backed settings model plus one pure function. Home, the prayer pages, the after-prayer timing and the alert planner all read it.

**Tech Stack:** Flutter 3.41, Riverpod 3 (`flutter_riverpod` 3.2.1), go_router 17, SharedPreferences, Hive, `flutter_svg`, `flutter_local_notifications`, `adhan` and `timezone`.

**Spec:** `docs/superpowers/specs/2026-12-08-home-and-duas-refresh-design.md`

## Global Constraints

- **Generated asset.** `assets/duas/hisnul_muslim.json` is never edited by hand. Rebuild it with `dart run tool/build_duas.dart`.
- **Line endings.** CRLF files stay CRLF: `main_screen.dart`, `pubspec.yaml`, `quran_menu_screen.dart`, `router.dart`, `README.md`, and any other file whose lines end in `\r\n`. Edit them binary-safe, never with `sed -i`. `tool/duas/convert.dart` contains NUL bytes, so edit it binary-safe too.
- **Out of commits:** `.claude/`, `.superpowers/` and `docs/design-brief.md`.
- **Hasanat rules.** `rules.json`'s version changes only if a rule's `duaIds` change, and this plan changes none of them: #92, #93 and #258 keep their ids.
- **Colours:**
  - emerald gradient #004d1f → #00662A;
  - gold rim #D4AF37 and gold text #F3D488;
  - theme primary #176348, with background #F6F5EF.
- **Copy:**
  - "After Fajr adhkar"…, or "After Jumu'ah adhkar" on Fridays;
  - "Show masjid times";
  - "Before masjid";
  - "Minutes before masjid" (5/10/15/20/30, default 10);
  - "{Prayer} at {name} in {n} minutes", or "{Prayer} at the masjid in {n} minutes" when there's no name;
  - "Before today's adhan";
  - "Transliteration";
  - "Text" (the Aa tooltip).
- **UI checklist.** Run `ui-consistency:finding-patterns` before the first UI task (Task 2) and record its checklist in the ledger. Tasks 2, 4 and 7–11 are checked against it.
- **Version:** `1.6.0+10600`. The release goes through `docs/RELEASING.md`.

## Review Focus

1. **Isha, Qiyam and midnight.** Between midnight and Fajr, the after-prayer session, the prayer-day cards and the masjid times all still belong to yesterday's prayer day. Tests: `isha session runs past midnight until fajr` (Task 6) and `prayer day at 1 am is yesterday's` (Task 9).
2. **Masjid time across a DST change.** A fixed time stays at that wall-clock time on the new date, and an offset follows the adhan. Test: `masjid fixed time keeps wall clock across DST` (Task 5).
3. **Friday without a Jumu'ah time.** Friday uses Dhuhr's masjid setting, and the card and alert still say Jumu'ah. Test: `friday falls back to dhuhr masjid setting` (Task 5).
4. **Masjid switch off with times saved.** No masjid line, column or alert appears, and the after-prayer card is timed by the adhan. Turning it back on restores everything. Tests: `masjid off hides line and alerts but keeps times` (Tasks 8 and 9).
5. **Old ids after the split.** Favourites `66` → `66a`, adhkar progress, and a stored deed `d66` re-priced through `formerIds` without falling to the general rule. Test: `former id re-prices with parts' quran letters` (Task 2).

---

### Task 1: Dua notes, splits and former ids in the build tool

**Files:**
- Create: `tool/duas/notes.json` and `tool/duas_notes_review.md` (generated)
- Modify: `tool/duas/convert.dart` (binary-safe), `tool/build_duas.dart`, `tool/duas/splits.json`
- Regenerate: `assets/duas/hisnul_muslim.json`
- Test: `test/tool/build_duas_test.dart`

**Interfaces:**
- Produces asset fields:
  - `dua.note` (String?);
  - `dua.kind`: `"action"`, or absent when the dua has words to say;
  - top-level `formerIds`: `Map<String, List<String>>`, e.g. `"66": ["66a","66b"]` plus the existing `69` and `106` entries.
- Produces `convertDuaBook(..., Map<String, dynamic> notes = const {})`.

**`notes.json` format.** The key is the dua id. Each entry has:
- `arabic`: the words to say, which must be contained in the source Arabic (checked like splits);
- `note`: English;
- optionally `repeat`, `kind: "action"`, or `english` (the English with the instruction removed).

**Content research, the bulk of this task.** For each of the 50 ids the scan found (listed in the spec §5), plus any others found while reading chapters 13–130:
- read the source Arabic, the English and the HF row;
- cut exactly at the boundary between instruction and dua;
- write the note in plain short English;
- fix the repeat count.

Also add the #66 split (66a "أستغفر الله" ×3, 66b "اللهم أنت السلام…" ×1) to `splits.json`.

- [ ] **Step 1: Write the failing tests** in `test/tool/build_duas_test.dart`:
  - `note cuts instructions from the arabic`: a fixture dua `"يبدأ برجله اليمنى ويقول: بسم الله"` with a note entry → the Arabic is `"بسم الله"`, and the note is `"Start with the right foot, then say:"`.
  - `note arabic not in source throws`: a StateError naming the id.
  - `action entry has kind action and no counter`: `kind == 'action'`, `repeat == 1`.
  - `formerIds lists every split`: `json['formerIds']['69'] == ['69a','69b','69c','69d']`.
  - `shipped book has no instruction words left`: over the real asset, no dua's normalised Arabic contains any of يبدأ, ويقول, يقرأ, يصلي, يدعو, ينفث, يمسح, يضع, يكبر, يسلم, ثلاث مرات, سبع مرات, عشر مرات, مائة مرة, مرة واحدة, (ثلاثا), [ثلاثا], عقب كل صلاة or بعد السلام.
  - `shipped repeats match their notes`: #114 is action, #148 has `repeat == 7`, and #66a has `repeat == 3`.
- [ ] **Step 2:** Run `flutter test test/tool/build_duas_test.dart`. Expected: FAIL (no `notes` parameter).
- [ ] **Step 3:** Implement `notes` in `convertDuaBook`:
  - apply notes after the evening overrides and before splits;
  - lower the recited letters to the new Arabic;
  - write `formerIds` from `splits.json`;
  - write a `## <id>` before → after section per note to `tool/duas_notes_review.md`;
  - fail the build if a note's or split's id no longer exists;
  - fail the build if a split id appears in an `adhkar` list (lists are built before splits).

  Then write `notes.json`, run `dart run tool/build_duas.dart`, and read the review file in full.
- [ ] **Step 4:** Run `flutter test test/tool/build_duas_test.dart test/features/duas`. Expected: PASS.
- [ ] **Step 5:** Commit `feat(duas): instructions become notes, counts fixed, 66 split`.

### Task 2: The app reads notes, actions and former ids

**Files:**
- Modify:
  - `lib/features/duas/domain/dua_models.dart`;
  - `lib/features/duas/domain/duas_prefs_notifier.dart` (`_splitInto` gains `'66': '66a'`);
  - `lib/features/duas/presentation/screens/dua_reader_screen.dart`;
  - `lib/features/hasanat/data/hasanat_providers.dart` (re-pricing);
  - `lib/features/hasanat/presentation/hasanat_labels.dart`.
- Test: `test/features/duas/dua_reader_screen_test.dart`, `test/features/hasanat/deed_store_test.dart`, `test/features/duas/dua_repository_test.dart`

**Interfaces:**
- Produces:
  - `Dua.note` (String?);
  - `Dua.isAction` (bool);
  - `DuaBook.formerIds` (`Map<String, List<String>>`);
  - `int DuaBook.quranLettersFor(String id)`, which sums the parts for a former id.

**Steps (TDD, RED first):**
1. Write the tests:
   - `note shows above the arabic`: the reader shows the note text for a fixture dua with a note.
   - `action dua has no counter and records no deed`: no `_counter` key; swiping past after 60 s leaves `store.all()` empty; in morning adhkar it still counts as read.
   - `favourite 66 moves to 66a`: same pattern as the #69 migration test.
   - `former id re-prices with parts' quran letters` (Review Focus 5): a stored `d66` deed under rules version 0 re-prices with `book.quranLettersFor('66')`.
2. Run them. Expected: FAIL.
3. Implement:
   - Show the note above the Arabic in the reader, in the `eveningNote` style.
   - Hide the counter for `isAction`, and have `_endVisit` and `_earn` skip recording for it.
   - In `DeedsNotifier.build`, use `book.quranLettersFor(r.substring(1))`.
   - Have `deedTitle` for a former id use its first part.
4. Run `flutter test test/features/duas test/features/hasanat`. Expected: PASS.
5. Commit `feat(duas): notes in the reader, actions without a counter`.

### Task 3: Transliteration in the build

**Files:**
- Create: `tool/duas/transliteration.json` and `tool/duas_transliteration_review.md` (generated)
- Modify: `tool/duas/convert.dart`, `tool/build_duas.dart`
- Regenerate: the asset
- Test: `test/tool/build_duas_test.dart`

**Interfaces:**
- Produces asset field `dua.transliteration` (String?; absent for `action` duas).
- Produces `String simplifyTransliteration(String scholarly)` in `convert.dart`.

**Sources, in order:**
1. The first blank-line block of the HF `english` field for the book number. Drop lines in parentheses such as "(each said thirty-three times)" and "Reference:" lines.
2. hisnmuslim.com's `LANGUAGE_ARABIC_TRANSLATED_TEXT`, with `AA`→`'` and the outer parentheses stripped.
3. A `transliteration.json` entry, which wins over both. Each entry is `{ "text": ..., "handWritten": true }`, or `{ "parts": {"69a": ..., ...} }` for splits.

Every split id and every evening variant (#78e, #89e) needs a `parts` entry or its own entry. The build fails if a non-action dua ends up with no transliteration.

**Steps:**
1. Write the tests:
   - `simplify strips scholarly marks`: `simplifyTransliteration("Alḥamdu lillāhil-ladhī 'aḥyānā ba`da")` → `"Alhamdu lillahil-ladhi 'ahyana ba'da"`, and lines join with single spaces.
   - `every non-action dua has a transliteration`: over the asset.
   - `split parts use their own transliteration`: 69a is `"Subhan-Allah"` (or the entry's text), not the whole of #69's.
2. Run them. Expected: FAIL.
3. Implement, write `transliteration.json` (the cuts for #66a/b, #69a–d, #106a–c, #78e and #89e, plus the ~19 hand-written entries in spec §6), and rebuild. The review file lists every hand-written entry and every cut.
4. Run the tests. Expected: PASS.
5. Commit `feat(duas): transliteration for every dua`.

### Task 4: Transliteration in the reader, the Aa sheet, and search

**Files:**
- Modify:
  - `dua_models.dart` (`Dua.transliteration`);
  - `duas_prefs_notifier.dart` (`showTransliterationProvider`: AsyncNotifier<bool>, pref `dua_show_transliteration`, default true);
  - `dua_reader_screen.dart`;
  - `lib/features/duas/domain/dua_search.dart`;
  - `lib/core/constants/app_constants.dart`.
- Create: `lib/features/duas/presentation/widgets/dua_text_sheet.dart` (`showDuaTextSheet(BuildContext)`)
- Test: `dua_reader_screen_test.dart`, `test/features/duas/dua_search_test.dart`

**Steps:**
1. Write the tests:
   - `transliteration shows under the arabic and hides with the switch`: tap the `Aa` IconButton (tooltip "Text"), toggle "Transliteration" → the text disappears, and `showTransliterationProvider` is false.
   - `text sheet changes the shared font scale`: + in the sheet raises `duaFontScaleProvider`.
   - `search matches transliteration ignoring marks`: `searchDuas(book, 'subhanallah')` finds a dua whose transliteration is "Subhan-Allah".
2. Run them. Expected: FAIL.
3. Implement:
   - Show the transliteration in italics, grey 700, at the reader's English size.
   - Put the Aa button before the star in the reader's app bar. The sheet holds −/+ for the font scale and a `SwitchListTile.adaptive` with `activeThumbColor: primary`.
   - Search: lowercase, and drop `'`, `` ` ``, `-` and spaces on both sides.
4. Run them. Expected: PASS.
5. Commit `feat(duas): transliteration in the reader, text sheet, search`.

### Task 5: Masjid settings and masjid times (domain)

**Files:**
- Create:
  - `lib/features/prayer_times/domain/masjid_settings.dart`: `MasjidSettings`, `MasjidRule`, `MasjidSettingsNotifier` and `masjidSettingsProvider`;
  - `lib/features/prayer_times/domain/masjid_time.dart`.
- Modify: `app_constants.dart` (`prefMasjidSettings`)
- Test: `test/features/prayer_times/masjid_time_test.dart`

**Interfaces (produced):**
- `sealed class MasjidRule`:
  - `MasjidOff()`;
  - `MasjidOffset(int minutes)`, 0–120;
  - `MasjidFixed(int hour, int minute)`.

  Each has `toJson` / `fromJson`.
- `class MasjidSettings`:
  - `bool enabled` (default false);
  - `String name` (default `''`);
  - `Map<PrayerSlot, MasjidRule> rules` (fajr, dhuhr, asr, maghrib, isha; default `MasjidOff`);
  - `MasjidRule jumuah` (`MasjidOff` or `MasjidFixed` only);
  - `int minutesBefore` (one of 5/10/15/20/30, default 10);
  - `copyWith`, `toJson`, `fromJson`.

  A damaged pref gives the defaults.
- `MasjidSettingsNotifier` (AsyncNotifier) has `setEnabled`, `setName`, `setRule(PrayerSlot, MasjidRule)`, `setJumuah(MasjidRule)` and `setMinutesBefore(int)`.
- `tz.TZDateTime? masjidTime(MasjidSettings s, PrayerDay day, PrayerSlot slot)`:
  - null when `!s.enabled`, the slot isn't one of the five prayers, or the rule is off;
  - on a Friday (`day.date.weekday == DateTime.friday`), Dhuhr uses `s.jumuah` unless it is `MasjidOff`, then Dhuhr's own rule;
  - `MasjidFixed` is built on `day.date` in the adhan time's location.
- `bool isJumuah(PrayerDay day, PrayerSlot slot)`: Friday and Dhuhr.

**Steps:**
1. Write the tests:
   - `offset adds minutes to the adhan`;
   - `fixed time is on the prayer's date in the city zone`;
   - `masjid fixed time keeps wall clock across DST` (Review Focus 2): Europe/London, 2026-03-28 → 2026-03-29;
   - `friday uses jumuah time`;
   - `friday falls back to dhuhr masjid setting` (Review Focus 3);
   - `disabled gives null but keeps rules`;
   - `settings round-trip through prefs`;
   - `damaged pref gives defaults`.
2. Run them. Expected: FAIL.
3. Implement.
4. Run them. Expected: PASS.
5. Commit `feat(prayer): masjid times model`.

### Task 6: After-prayer adhkar sets

**Files:**
- Modify:
  - `tool/duas/convert.dart`: `afterPrayer` lists from `categories.json` config, and the `70t` variant;
  - `tool/duas/categories.json`: an `afterPrayer` block;
  - `dua_models.dart`: `AdhkarKind` gains `afterFajr`, `afterDhuhr`, `afterAsr`, `afterMaghrib` and `afterIsha`, with `PrayerSlot? get prayer` and `bool get isAfterPrayer`;
  - `lib/features/duas/domain/adhkar_session.dart`;
  - `duas_prefs_notifier.dart`;
  - `lib/features/duas/presentation/duas_routes.dart`;
  - `hasanat_labels.dart`;
  - `dua_reader_screen.dart` (title).
- Create: `currentAfterPrayerProvider`
- Test: `test/features/duas/adhkar_session_test.dart`, `test/tool/build_duas_test.dart`, `dua_reader_screen_test.dart`

**Asset (built):**
- `adhkar.afterFajr = [66a,66b,67,68,69a,69b,69c,69d,70t,71,72,73]`
- `afterMaghrib` = the same without 73.
- `afterDhuhr`, `afterAsr` and `afterIsha` = `[66a,66b,67,68,69a,69b,69c,69d,70,71]`.
- `70t` is #70 with `repeat: 3`, the note "Three times after Fajr and Maghrib.", and the same transliteration. It is not in chapter 25's `duaIds`.

**Interfaces (produced):**
- `({AdhkarKind kind, tz.TZDateTime start, tz.TZDateTime end})? afterPrayerWindow(DateTime now, List<PrayerDay>? days, MasjidSettings masjid)`:
  - the latest of the five prayers at or before now;
  - `start` is its masjid time when there is one, else its adhan;
  - `end` is the next prayer's adhan;
  - null when there are no days, or when now is before `start`.
- `sessionKey(kind, now, days)` for an after-prayer kind is `'${kind.name}-${dayKey(prayer's date)}'`.
- `currentAfterPrayerProvider`: `Provider<AdhkarKind?>`, null while no window is open or its set is fully read.
- `String AdhkarKind.titleOn(PrayerDay day)` gives "After Jumu'ah adhkar" for `afterDhuhr` on a Friday. The reader title uses it.
- Route: `/duas/adhkar/after-fajr` etc. (`kind.name` kebab-cased). The existing `_adhkarKind` parser accepts both forms.

**Steps:**
1. Write the tests:
   - `after-prayer lists per prayer`: lengths 12/11/10/10/10, and #70t repeat 3;
   - `window starts at masjid time when set`;
   - `window ends at next adhan`;
   - `isha session runs past midnight until fajr` (Review Focus 1);
   - `finished set closes the window`;
   - `reader title says After Jumu'ah on friday`;
   - `finishing an after-prayer set records adhkarSet afterDhuhr with 5 noor`;
   - `deedTitle for afterDhuhr adhkarSet is "After Dhuhr adhkar"`.
2. Run them. Expected: FAIL.
3. Implement, and rebuild the asset.
4. Run `flutter test test/features/duas test/tool test/features/hasanat`. Expected: PASS.
5. Commit `feat(duas): after-prayer adhkar for each prayer`.

### Task 7: My masjid page, Settings row, and masjid columns

**Files:**
- Create: `lib/features/prayer_times/presentation/screens/my_masjid_screen.dart`, with the route `/settings/masjid` under the `/settings` route in `router.dart` (CRLF).
- Modify:
  - `settings_screen.dart`: a "My masjid" `SettingsTile` in the Prayer times section;
  - `prayer_day_view.dart`: a Masjid column;
  - `monthly_timetable_screen.dart`: a Masjid column.
- Test: `test/features/prayer_times/settings_screens_test.dart`, `prayer_times_screen_test.dart`, `monthly_timetable_screen_test.dart`

**Page, top to bottom:**
- the "Show masjid times" switch;
- a "Masjid name" text field (hint "e.g. Masjid Al-Noor");
- six rows (Fajr, Dhuhr, Asr, Maghrib, Isha, Jumu'ah). Each row's subtitle shows the rule ("Off", "15 min after adhan", "1:30 PM"). Tapping it opens a sheet with three choices:
  - Off;
  - Minutes after adhan, a 0–120 stepper in steps of 5;
  - Fixed time, which opens `showTimePicker`.

  Jumu'ah offers only Off and Fixed time. A fixed row whose time is before today's adhan shows "Before today's adhan" in the error colour.
- **The Masjid column** appears only while `enabled` and some rule isn't off. A blank cell means no rule for that prayer, and Friday's Dhuhr row is labelled "Jumu'ah".

**Steps:**
1. Write the tests:
   - `my masjid page edits a fixed time and an offset` (the sheet, then the provider state);
   - `fixed time before adhan warns`;
   - `prayer page shows masjid column only when enabled`;
   - `monthly timetable shows masjid column`;
   - `friday dhuhr row reads Jumu'ah`;
   - `my masjid page has no overflow at 1.3x`.
2. Run them. Expected: FAIL.
3. Implement, following the UI checklist (Settings' app bar, `SettingsTile`, `Switch.adaptive(activeThumbColor: primary)`).
4. Run them. Expected: PASS.
5. Commit `feat(prayer): My masjid page and masjid times on the prayer pages`.

### Task 8: Masjid notifications

**Files:**
- Modify:
  - `notification_types.dart`: `NotificationKind` gains `fajrMasjid`, `dhuhrMasjid`, `asrMasjid`, `maghribMasjid` and `ishaMasjid`, with `defaultOn: false`, group `'Prayer alerts'`, title "Before masjid", on the prayer channel;
  - `alert_planner.dart`: a new `MasjidSettings masjid` parameter;
  - `notification_sync.dart`;
  - `lib/features/settings/presentation/widgets/notification_settings_section.dart`.
- Test: `test/features/notifications/alert_planner_test.dart`, `notification_types_test.dart`, `settings_screens_test.dart`

**Behaviour:**
- `planAlerts` adds a masjid alert at `masjidTime(...) - minutesBefore`. The title is the prayer's label ("Jumu'ah" on a Friday's Dhuhr). The body is "{Prayer} at {name} in {n} minutes", or "{Prayer} at the masjid in {n} minutes" with no name. It opens route `/home`.
- In Settings, each prayer shows its "At adhan" switch, and under it a "Before masjid" switch, only while masjid times are on and that prayer has a rule. One "Minutes before masjid" row (a picker of 5/10/15/20/30) shows while masjid times are on.
- Changing masjid settings triggers `notificationSyncProvider`, the same way prayer settings do.

**Steps:**
1. Write the tests:
   - `masjid alert fires minutes before masjid time`;
   - `friday masjid alert says Jumu'ah and uses jumuah time`;
   - `masjid off hides line and alerts but keeps times` (planner part, Review Focus 4);
   - `before masjid switch shows only for prayers with a rule`;
   - `masjid settings change re-plans alerts`.
2. Run them. Expected: FAIL.
3. Implement.
4. Run `flutter test test/features/notifications test/features/prayer_times`. Expected: PASS.
5. Commit `feat(notifications): alerts before the masjid time`.

### Task 9: Prayer-day cards on Home

**Files:**
- Modify:
  - `prayer_schedule.dart`: `List<PastTime> prayerDayTimes(List<PrayerDay> days, DateTime now)`;
  - `prayer_providers.dart`: `prayerDayTimesProvider`, which replaces the carousel's use of `recentTimesProvider` and `upcomingTimesProvider`. Remove either provider if nothing else uses it.
  - `prayer_carousel.dart`.
- Test: `test/features/prayer_times/prayer_schedule_test.dart`, `prayer_carousel_test.dart`

**`prayerDayTimes`:**
- The prayer day starts at the latest Fajr at or before `now`.
- It returns that Fajr, then Sunrise, Dhuhr, Asr, Maghrib, Isha and Qiyam from the same day's schedule, then the next Fajr: 8 entries in time order.
- If `now` is before the first Fajr in `days`, it uses the day before.

**Cards:**
- The carousel opens on the entry in progress.
- A card with a masjid time shows a compact line: a mosque icon (`Icons.mosque_outlined`, 14 dp) and the time, white70 12.
- A Friday Dhuhr card is titled "Jumu'ah".

**Steps:**
1. Write the tests:
   - `prayer day at 11 pm runs fajr to next fajr`;
   - `prayer day at 1 am is yesterday's` (Review Focus 1);
   - `prayer day moves on at fajr`;
   - `carousel shows masjid line when enabled`;
   - `masjid off hides line and alerts but keeps times` (card part, Review Focus 4);
   - `friday card reads Jumu'ah`.
2. Run them. Expected: FAIL.
3. Implement.
4. Run them. Expected: PASS.
5. Commit `feat(prayer): Home's prayer cards follow the prayer day`.

### Task 10: Home layout B, quick actions, and the bottom bar

**Files:**
- Create:
  - `lib/core/widgets/compact_banner_tile.dart`: `CompactBannerTile({required String title, String? subtitle, String? value, required Widget icon, required VoidCallback onTap})`. `value` is shown in gold.
  - `lib/features/duas/presentation/widgets/after_prayer_home_card.dart`.
- Modify:
  - `home_screen.dart`: layout, quick actions and the settings button;
  - `adhkar_home_card.dart` (`AdhkarHomeCard({bool compact = false})`);
  - `hasanat_home_card.dart` (`compact`);
  - `main_screen.dart` (CRLF): 4 items;
  - `bookmarks_screen.dart`: a close button like Settings.
- Test: `test/features/hasanat/hasanat_screen_test.dart`, `test/widget_test.dart`, `test/features/hasanat/icons_test.dart`, and a new `test/features/quran/home_screen_test.dart`

**Layout:**
1. Update banner, prayer carousel.
2. The wide card: `AfterPrayerHomeCard` when `currentAfterPrayerProvider` is non-null; otherwise `AdhkarHomeCard()`.
3. A 2-column `GridView` (shrink-wrapped, 12 spacing) of the compact tiles: `AdhkarHomeCard(compact: true)` if it isn't the wide one, `HasanatHomeCard(compact: true)`, Continue Quran, and Continue Hadith when present.
4. Quick actions: 4 columns, 7 `_ActionCard`s made smaller:
   - Quran, Hadith and Duas with `go`;
   - Bookmarks (`Icons.bookmark_rounded`), Hasanat (`hasanat.svg`), Prayer times (`Icons.mosque_rounded`) and Settings (`ic_settings.png`) with `push`.

**Other pieces:**
- **`AfterPrayerHomeCard`:** title from `titleOn`, subtitle "3 of 10 · until Asr", taps go to `/duas/adhkar/after-<prayer>`.
- **Settings button:** a 40 dp circle, primary at 10% alpha, holding the icon at 24.
- **Bottom bar:** Home, Quran, Hadith, Duas. On `/bookmarks` the bar highlights Home.

**Steps:**
1. Write the tests:
   - `bottom bar has four tabs and no bookmarks`;
   - `after-prayer card is wide when due`;
   - `adhkar card is wide when no after-prayer is due`;
   - `quick actions open bookmarks, hasanat, prayer times and settings`;
   - `home has no overflow at 1.3x`;
   - `bookmarks close returns home`.
2. Run them. Expected: FAIL.
3. Implement.
4. Run the full `flutter test`. Expected: PASS.
5. Commit `feat(home): layout B, quick actions and a four-tab bar`.

### Task 11: The hasanat note pill

**Files:**
- Modify: `lib/features/hasanat/presentation/hasanat_note_listener.dart`
- Test: `test/features/hasanat/deed_recorder_test.dart` (the existing note tests)

**The pill:** a floating SnackBar with a transparent background and no elevation.
- Content: a centred `DecoratedBox` with the emerald gradient, a 1.5 dp #D4AF37 border and a stadium shape.
- Inside: `SvgPicture.asset('assets/icons/hasanat.svg', 24)`, then "+1,390" bold #F3D488 16, then "hasanat" white70 12.
- Width: `margin` so the pill is `min(screenWidth * 0.55, 260)` wide at the bottom centre.
- Duration 1.5 s, as before.

**Steps:**
1. Write the test: `note is an emerald pill with the hasanat icon`. It finds an `SvgPicture` and the text "+1,390", and checks the pill's width is ≤ 260 and < the screen width.
2. Run it. Expected: FAIL.
3. Implement.
4. Run it. Expected: PASS.
5. Commit `feat(hasanat): emerald note with the hasanat star`.

### Task 12: Independent content review, then release prep

**Files:**
- Modify: `tool/duas/notes.json` and `tool/duas/transliteration.json` (fixes only), `pubspec.yaml` (CRLF, `1.6.0+10600`), `CHANGELOG.md` (LF), `README.md` (CRLF)

**Steps:**
1. Dispatch a fresh reviewer on the most capable model with `tool/duas_notes_review.md`, `tool/duas_transliteration_review.md` and the source files. It checks:
   - that every cut sits exactly at the boundary between instruction and dua;
   - every note against the English;
   - every hand-written transliteration against the Arabic.
2. Apply each confirmed fix, rebuild, and run `flutter test test/tool test/features/duas`. Expected: PASS.
3. Add `## [1.6.0] - <date>` to the CHANGELOG:
   - **Added:** after-prayer adhkar, masjid times and alerts, transliteration, the Aa sheet, Hasanat and Settings in quick actions.
   - **Changed:** layout B, the four-tab bar, prayer cards that follow the prayer day, the emerald hasanat note, and duas cleaned up (instructions moved to notes, counts fixed, #66 split).
4. Add README lines for masjid times and transliteration, and bump the version.
5. Run `flutter analyze --no-fatal-infos` and `flutter test`. Expected: green.
6. Commit `chore: v1.6.0`.
