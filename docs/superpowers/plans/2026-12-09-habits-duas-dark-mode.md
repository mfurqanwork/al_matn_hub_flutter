# Habits, evening duas, harakat and dark mode: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ship v1.7.0. It adds:
- Hasanat habits: a minimum that keeps a streak, a goal ring, a weekly freeze and an evening reminder;
- a full evening text for each evening dua;
- harakat on every dua;
- a System / Light / Dark theme.

**Architecture:**
- **Habits** are pure functions over the saved deed history (`deedsProvider`), with a new `HabitGoals` preference. Nothing new is recorded.
- **Duas:** the fixes are data in `tool/duas`, rebuilt by `tool/build_duas.dart`, and guarded by a test over the built asset.
- **Dark mode:** an `AppPalette` `ThemeExtension` replaces the hard-coded colours, and a `themeModeProvider` drives `MaterialApp.themeMode`.

**Tech Stack:** Flutter 3.41, Riverpod 3.2, go_router 17, SharedPreferences, flutter_local_notifications, qcf_quran_plus.

**Spec:** `docs/superpowers/specs/2026-12-09-habits-duas-dark-mode-design.md`

## Global Constraints

- Keep CRLF files CRLF: `lib/core/router.dart`, `lib/core/constants/app_constants.dart`, `main_screen.dart`, `pubspec.yaml`, `quran_menu_screen.dart`, `README.md`. Keep `CHANGELOG.md` LF.
- `tool/duas/convert.dart` holds one NUL byte. Edit it as bytes and keep exactly one.
- Run `dart format` only on the files you touch.
- Never edit `assets/duas/hisnul_muslim.json` by hand. Rebuild it with `dart run tool/build_duas.dart`.
- Copy never shames or compares:
  - "Start again today" appears only after a real break;
  - "Start your streak today" appears with no streak yet;
  - the reminder body is exactly "Today's minimum isn't done yet. A page or a dua keeps your streak going."
- A day is the local date (`Deed.day`, `currentDayProvider`). A week runs Monday to Sunday.
- Defaults:
  - minimum: 1 Quran page and the morning **or** evening adhkar; after-prayer 0; hadith 0;
  - ring: 10,000, with choices 5,000, 10,000, 25,000 and 50,000;
  - reminder: off, at 20:00.
- Theme: System (default), Light or Dark, pref `theme_mode`. The light theme must look as it does today.
- The release is version `1.7.0+10700`. The flow is PR, CI, merge, then tag.

## Review Focus

1. **A user who changes goals mid-week.** Past days are re-judged under the new minimum. The streak, freeze and week row change together, with no crash and no negative counts. Test: `changing the minimum re-judges past days` (Task 3).
2. **Freeze across a week boundary.** Sunday is missed and Monday is missed. Each is the first miss of its week, so both are frozen and the streak survives. Test: `a miss on sunday and monday each use their own week's freeze` (Task 3).
3. **Dark mode with an image icon.** `ic_settings.png`, `ic_bookmark.png` and `ic_home.png` stay visible on dark backgrounds. Test: `dark mode tints the black png icons` (Task 8).
4. **The reminder after the minimum is met.** Completing the minimum removes today's pending reminder on the next sync, and tomorrow's stays. Test: `met minimum skips only today's reminder` (Task 6).
5. **Evening progress saved under the old ids.** An evening session saved with `77` read still opens. It starts fresh at 77e, and nothing crashes. Test: `old evening progress with 77 opens at 77e` (Task 2).

---

### Task 1: Harakat on every dua

**Files:**
- Create:
  - `tool/duas/harakat.json`: a map of exact bare phrase → vowelled phrase;
  - `tool/duas_harakat_review.md` (generated).
- Modify:
  - `tool/duas/convert.dart`, a `_applyHarakat` step run after the notes;
  - `tool/duas/notes.json`, the hand-written Arabic for 265 and 266.
- Test: `test/features/duas/dua_repository_test.dart`

**Interfaces:**
- Produces: `bool hasBareWord(String arabic)` in `lib/features/duas/domain/arabic_text.dart`. It is true when a word of 3 or more Arabic letters carries no mark in U+064B–U+0652 or U+0670. Text inside ﴿…﴾ made only of the disjoined letters (الم، المر، حم…) does not count as bare.

- [ ] **Step 1:** Write the tests:
  - `hasBareWord` unit tests:
    - `'صلى الله عليه وسلم'` → true;
    - `'صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ'` → false;
    - `'﴿الم﴾'` → false.
  - `every dua's arabic carries harakat`: over the real asset, `book.duas.values.where((d) => hasBareWord(d.arabic))` is empty. The failure lists the ids.
- [ ] **Step 2:** Run `flutter test test/features/duas/dua_repository_test.dart`. Expected: FAIL. The asset lists about 30 ids, including 24, 76, 78e, 89e and 265.
- [ ] **Step 3:** Implement:
  - `harakat.json` covers:
    - صلى الله عليه وسلم → صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ (and the same without وسلم);
    - بسم الله الرحمن الرحيم → بِسْمِ اللَّهِ الرَّحْمَنِ الرَّحِيمِ;
    - رضي الله عنه → رَضِيَ اللَّهُ عَنْهُ;
    - وفي زيادةٍ → وَفِي زِيَادَةٍ.
  - `_applyHarakat` replaces each phrase in every dua's Arabic. It throws if a phrase in the file matches nothing.
  - Write 265's Arabic fully vowelled in notes.json:
    > سُبْحَانَ اللَّهِ، وَالْحَمْدُ لِلَّهِ، وَلَا إِلَهَ إِلَّا اللَّهُ، وَاللَّهُ أَكْبَرُ، وَلَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ
  - Mark it `unchecked: true`, so the cut check doesn't compare vowelled text with the bare book text.
  - The review doc lists every phrase replacement with its dua ids, and every hand-written Arabic text (265, 266, and 78e–90e from Task 2): book text, new text, English and transliteration.
  - 78e and 89e are fixed in Task 2. Until then they may stay in a `knownBare` list inside the test, which Task 2 removes.
- [ ] **Step 4:** Rebuild with `dart run tool/build_duas.dart`, then run `flutter test test/tool test/features/duas`. Expected: PASS.
- [ ] **Step 5:** Commit `fix(duas): harakat on every dua`.

### Task 2: Full evening duas

**Files:**
- Modify:
  - `tool/duas/evening_overrides.json`;
  - `tool/duas/convert.dart`: a `"mode": "written"` entry for a dua whose evening text is hand-written. Its fields are `arabic`, `english` and optionally `transliteration`, and it produces `<id>e`. `replace` also accepts an `arabic` field that overrides the source note.
  - `tool/duas/transliteration.json`.
- Test: `test/tool/build_duas_test.dart`, `test/features/duas/dua_repository_test.dart`, `test/features/duas/adhkar_session_test.dart`

**Interfaces:**
- Produces: evening adhkar ids `77e`, `78e`, `80e`, `81e`, `89e` and `90e` in `book.adhkar[AdhkarKind.evening]`. The morning ids are unchanged. `eveningNote` is gone from 77, 80, 81 and 90.

- [ ] **Step 1:** Write the tests:
  - `evening set uses its own words`: for each of the six ids, the evening set contains `<id>e`; its Arabic contains أَمْسَ; it has no أَصْبَحْ outside the phrase "وَبِكَ أَصْبَحْنَا" in 78e; and it has no `eveningNote`.
  - Remove the `knownBare` list from Task 1's test.
  - `written override produces an e-dua`: a fixture test in `build_duas_test.dart`.
  - `old evening progress with 77 opens at 77e`: saved evening progress `{key: today's evening key, readIds: ['77']}`. Then `firstUnreadIndex(eveningIds)` is 0, and the reader opens without error.
- [ ] **Step 2:** Run them. Expected: FAIL.
- [ ] **Step 3:** Implement. Write the vowelled evening Arabic from the morning text with the book's substitutions:
  - أصبح → أمسى in the matching form: أَصْبَحْنَا → أَمْسَيْنَا, أَصْبَحْتُ → أَمْسَيْتُ, أَصْبَحَ → أَمْسَى;
  - in 77 and 89: هَذَا الْيَوْمِ → هَذِهِ اللَّيْلَةِ (فَتْحَهَا، وَنَصْرَهَا… in 89), and ما بعده → ما بعدها;
  - in 78: the book's evening order, ...وَبِكَ أَصْبَحْنَا ... وَإِلَيْكَ الْمَصِيرُ.
  - Give each its English, with "evening"/"night" for "morning"/"day", and its transliteration.
  - Change 77, 80, 81 and 90 from `note` to `written`.
- [ ] **Step 4:** Rebuild, then run `flutter test test/tool test/features/duas`. Expected: PASS.
- [ ] **Step 5:** Commit `feat(duas): each evening dua in its own words`.

### Task 3: Habit goals and the streak

**Files:**
- Create:
  - `lib/features/hasanat/domain/habit_goals.dart`;
  - `lib/features/hasanat/domain/habit_streak.dart`;
  - `lib/features/hasanat/data/habit_providers.dart`.
- Modify: `app_constants.dart` (CRLF), adding `prefHabitGoals = 'habit_goals'`.
- Test: `test/features/hasanat/habit_streak_test.dart`

**Interfaces:**
- Produces:
  - `class HabitGoals`, with json, `copyWith` and `==`:
    - `quranPages` (0–20, default 1);
    - `dailyAdhkar` (bool, default true);
    - `afterPrayers` (0–5, default 0);
    - `hadith` (0–20, default 0);
    - `ringGoal` (default 10000);
    - `reminderMinutes` (default 1200).
    - It also has `static const ringChoices = [5000, 10000, 25000, 50000]` and `bool get isEmpty` (no item on).
  - `enum HabitItem { quranPages, dailyAdhkar, afterPrayers, hadith }`.
  - `typedef ItemProgress = ({HabitItem item, int done, int target})`.
  - `List<ItemProgress> minimumProgress(Iterable<Deed> dayDeeds, HabitGoals goals)`. It returns only the items that are on. What counts:
    - quran: the count of `quranPage` deeds;
    - adhkar: 1 if any `adhkarSet` deed has ref `morning` or `evening`;
    - after-prayer: the count of distinct `adhkarSet` refs starting `after-`;
    - hadith: the count of `hadith` deeds.
  - `bool minimumMet(List<ItemProgress> p)`: every `done >= target`.
  - `enum DayMark { met, frozen, partial, missed, neutral, today, future }`.
  - `typedef HabitStatus = ({int streak, bool freezeReady, bool broke, List<DayMark> week, List<ItemProgress> today, int hasanat, int ringGoal})`.
  - `HabitStatus habitStatus({required Map<String, List<Deed>> byDay, required HabitGoals goals, required String today, required int todayHasanat})`.
  - `habitGoalsProvider` (`AsyncNotifier<HabitGoals>`) with `set(HabitGoals)`.
  - `habitStatusProvider` (`Provider<HabitStatus?>`, null while loading). It watches `deedsProvider`, `habitGoalsProvider`, `currentDayProvider` and `todayTotalsProvider`.
  - `habitMinimumMetTodayProvider` (`Provider<bool>`).
- **The algorithm.** The signatures above don't determine it:
  1. `first` is the earliest day with any deed. Days before it are `neutral`.
  2. Walk forward from `first` to yesterday. A day whose minimum is met is `met`. Otherwise:
     - if no day in its Monday–Sunday week is `frozen` yet, it is `frozen`;
     - else it is `partial` (it has deeds) or `missed` (none).
  3. The streak walks back from yesterday: count `met`, skip over `frozen`, and stop at `partial`, `missed` or `neutral`. Add 1 if today's minimum is met.
  4. `broke` is true when the streak is 0 and some earlier day is `met`.
  5. `freezeReady` is true when no day of the current week is `frozen`.
  6. `week` covers the current Monday to Sunday: past days take their mark, today is `today` (or `met` once met), and later days are `future`.

- [ ] **Step 1:** Write the tests in `habit_streak_test.dart`, building deeds with `priceDeed`:
  - `default minimum is one page and morning or evening adhkar`;
  - `three met days give a streak of 3, 4 once today is met`;
  - `one missed day is frozen and the streak survives`;
  - `a second miss in the week ends the streak and broke is true`;
  - `a miss on sunday and monday each use their own week's freeze`;
  - `days before the first deed are neutral and the freeze stays ready`;
  - `a frozen day does not add to the count`;
  - `partial day shows partial`;
  - `after-prayer sets count per distinct prayer`;
  - `changing the minimum re-judges past days`;
  - `HabitGoals json round-trips and clamps out-of-range values`.
- [ ] **Step 2:** Run `flutter test test/features/hasanat/habit_streak_test.dart`. Expected: FAIL (does not compile).
- [ ] **Step 3:** Implement the above.
- [ ] **Step 4:** Run it. Expected: PASS.
- [ ] **Step 5:** Commit `feat(hasanat): habit goals, streak and weekly freeze`.

### Task 4: The Habits card, and the streak on Home

**Files:**
- Create:
  - `lib/features/hasanat/presentation/widgets/habits_card.dart`;
  - `lib/features/hasanat/presentation/widgets/goal_ring.dart`.
- Modify:
  - `hasanat_screen.dart`: the card goes at the top of `_TodayTab`;
  - `hasanat_home_card.dart`: the compact tile shows the subtitle "✦ N-day streak" when the streak is 1 or more.
- Test: `test/features/hasanat/hasanat_screen_test.dart`

**Interfaces:**
- Consumes: `habitStatusProvider` and `HabitStatus` (Task 3).
- Produces:
  - `HabitsCard()` (keys `habits-card` and `habit-item-<item.name>`);
  - `GoalRing({required int value, required int goal})`, painted with `CustomPainter`. Past 100% it shows the label "Goal ×N".

- [ ] **Step 1:** Write the tests:
  - `habits card shows ring, streak and checklist`: it finds "1,390 / 10,000", "1-day streak" once the minimum is met (seed a page and a morning set), "✓" on the Quran row, and "Freeze ready".
  - `broken streak says Start again today; new user says Start your streak today`.
  - `week row shows seven marks starting Monday`.
  - `home tile shows the streak`.
  - `habits card has no overflow at 1.3x`.
- [ ] **Step 2:** Run them. Expected: FAIL.
- [ ] **Step 3:** Implement. Follow the Hasanat page's card style:
  - the white card, radius 20;
  - the emerald ring with a gold arc past 100%;
  - the eight-pointed star from `assets/icons/hasanat.svg` beside the streak;
  - the week row as 7 small circles labelled M T W T F S S, with ● met, ❄ frozen, ◐ partial, ○ missed, · neutral/future, and today outlined.
- [ ] **Step 4:** Run them. Expected: PASS.
- [ ] **Step 5:** Commit `feat(hasanat): habits card and streak on Home`.

### Task 5: Settings for the daily goal

**Files:**
- Create: `lib/features/hasanat/presentation/screens/habit_goals_screen.dart`, route `/settings/habits` (router.dart, CRLF).
- Modify: `settings_screen.dart`. Add a "Daily goal" `SettingsTile` in the Hasanat section, valued like "1 page · adhkar · 10,000".
- Test: `test/features/hasanat/habit_goals_screen_test.dart`

**Interfaces:**
- Consumes: `habitGoalsProvider` (Task 3).

- [ ] **Step 1:** Write the tests:
  - `steppers change quran pages and hadith`;
  - `ring goal picks from the four choices`;
  - `the last item on cannot be turned off`: its switch or stepper is disabled, with the hint "Keep at least one".
  - `settings shows the daily goal row and opens the page`.
- [ ] **Step 2:** Run them. Expected: FAIL.
- [ ] **Step 3:** Implement it like My masjid (`my_masjid_screen.dart`):
  - a card of `SettingsTile` rows;
  - −/+ steppers with tooltips "Fewer" and "More";
  - a `SwitchListTile.adaptive` for the adhkar;
  - a choice sheet for the ring goal.
- [ ] **Step 4:** Run them. Expected: PASS.
- [ ] **Step 5:** Commit `feat(hasanat): daily goal settings`.

### Task 6: Evening reminder

**Files:**
- Modify:
  - `notification_types.dart`: `NotificationKind.habitReminder`, in the group "Reminders", `defaultOn: false`, on the `reminders` channel;
  - `alert_planner.dart`;
  - `notification_sync.dart`;
  - `notification_sync_listener.dart`;
  - `notification_settings_section.dart`: a time row "Reminder time" under the switch, shown while it is on.
- Test: `test/features/notifications/alert_planner_test.dart`, `notification_sync_test.dart`

**Interfaces:**
- Consumes: `habitGoalsProvider` and `habitMinimumMetTodayProvider` (Task 3).
- Produces: `planAlerts(..., ({int minutes, bool metToday})? habit)`. When `habit` is non-null and the kind is on:
  - it plans one alert at local `minutes` after midnight for each of the next 7 local days, even when `days` is null;
  - it skips today when `metToday` is true;
  - title "Daily minimum", the fixed body from the Global Constraints, route `/hasanat`;
  - these alerts are added before the prayer alerts, inside `alertBudget`.

- [ ] **Step 1:** Write the tests:
  - `habit reminder plans 7 days at 20:00 without a city`;
  - `met minimum skips only today's reminder`;
  - `reminder off plans none`;
  - `habit reminders count inside the 50 budget`;
  - `the listener re-syncs when the minimum is met`.
- [ ] **Step 2:** Run them. Expected: FAIL.
- [ ] **Step 3:** Implement. `notificationSyncProvider` reads the goals and `habitMinimumMetTodayProvider`. The listener listens to `habitMinimumMetTodayProvider` and `habitGoalsProvider.select((g) => g.value?.reminderMinutes)`.
- [ ] **Step 4:** Run them. Expected: PASS.
- [ ] **Step 5:** Commit `feat(notifications): evening reminder for the daily minimum`.

### Task 7: Theme palette and the theme setting

**Files:**
- Create:
  - `lib/core/theme/app_palette.dart`;
  - `lib/core/theme/app_theme.dart`, which moves `_readingTheme` out of `main.dart` as `ThemeData appTheme(Brightness b)`;
  - `lib/core/theme/theme_mode_provider.dart`.
- Modify:
  - `main.dart`: `theme: appTheme(Brightness.light)`, `darkTheme: appTheme(Brightness.dark)`, `themeMode` from the provider;
  - `app_constants.dart`: `prefThemeMode = 'theme_mode'`;
  - `settings_screen.dart`: an "Appearance" section with a "Theme" tile (System/Light/Dark sheet).
- Test: `test/core/theme_test.dart`

**Interfaces:**
- Produces:
  - `class AppPalette extends ThemeExtension<AppPalette>` with:
    - `background`, `card`, `ink`, `mutedInk`, `divider`, `emerald`, `gold`, `mushafPage`, `mushafInk`;
    - `static const light` (today's values: background `0xFFF6F5EF`, card white, ink `0xFF1A1A1A`, mutedInk `Colors.grey.shade600`, emerald `0xFF007A33`, gold `0xFFD4AF37`, the mushaf as today);
    - `static const dark` (for example background `0xFF101614`, card `0xFF1A221F`, ink `0xFFE8E6DF`, mutedInk `0xFFA3ABA6`, mushafPage `0xFF15130F`, mushafInk `0xFFEDE6D3`).
  - `extension PaletteX on BuildContext { AppPalette get palette; }`.
  - `themeModeProvider` (`AsyncNotifier<ThemeMode>`), default `ThemeMode.system`, with `set(ThemeMode)`.

- [ ] **Step 1:** Write the tests:
  - `light theme keeps today's colours`;
  - `dark theme uses the dark palette`;
  - `theme setting saves and applies dark` (pump the app with Settings, choose Dark, and check `Theme.of(context).brightness`);
  - `palette lerp and copyWith keep fields`.
- [ ] **Step 2:** Run them. Expected: FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run them. Expected: PASS.
- [ ] **Step 5:** Commit `feat(theme): dark mode setting and palette`.

### Task 8: Screens read the palette

**Files:**
- Modify: every file under `lib/` that hard-codes `Colors.black`, `Colors.white` (as a surface or text on a light surface), `Color(0xFF1A1A1A)`, `Color(0xFFF6F5EF)` or `Colors.grey.shade…` text. Today that is about 30 files.
- **Keep as they are:**
  - white text and icons on emerald banners;
  - emerald and gold accents;
  - SVG art;
  - the hasanat pill.
- **Quran reader:** `ayahStyle.color = palette.mushafInk`, `pageBackgroundColor = palette.mushafPage`.
- **Black PNG icons:** `ic_settings.png`, `ic_bookmark.png`, `ic_home.png`, `ic_quran.png` where drawn on a surface. Give them `color: palette.ink` only in dark mode.
- Test: `test/core/dark_mode_test.dart`

- [ ] **Step 1:** Write the tests:
  - `no hard-coded ink or surface colours outside the palette`: scan `lib/**.dart`, except `lib/core/theme/`, for `Color(0xFF1A1A1A)`, `Color(0xFFF6F5EF)` and `Colors.black`. Expect none.
  - `dark mode screens use the dark background`: pump Home, Settings, Duas home, Hasanat, Prayer times and Bookmarks with `themeMode: dark`. Each top `Scaffold`'s resolved background is `AppPalette.dark.background`, and no exception is thrown.
  - `dark mode tints the black png icons`.
  - `quran page uses mushaf ink in dark mode`.
- [ ] **Step 2:** Run them. Expected: FAIL.
- [ ] **Step 3:** Implement file by file. Read the light value from `AppPalette.light` so the light theme is unchanged.
- [ ] **Step 4:** Run the full `flutter test`. Expected: PASS. The existing screen tests still pass in light mode.
- [ ] **Step 5:** Commit `feat(theme): every screen follows the theme`.

### Task 9: Content review and release prep

**Files:**
- Modify:
  - `tool/duas/*.json` (fixes only);
  - `pubspec.yaml` (CRLF, `1.7.0+10700`);
  - `CHANGELOG.md` (LF);
  - `README.md` (CRLF).

- [ ] **Step 1:** Dispatch an independent reviewer on the most capable model. It checks `tool/duas_harakat_review.md` and the evening texts:
  - harakat correct;
  - the meaning unchanged;
  - evening substitutions as in the book;
  - English and transliteration match.
- [ ] **Step 2:** Apply each confirmed fix, rebuild, then run `flutter test test/tool test/features/duas`. Expected: PASS.
- [ ] **Step 3:** Add `## [1.7.0] - <date>` to the CHANGELOG:
  - **Added:** daily goal, streak and weekly freeze; the evening reminder; dark mode.
  - **Changed:** evening adhkar in their own words; full harakat on every dua.
- [ ] **Step 4:** Add README lines for habits and dark mode, and bump the version.
- [ ] **Step 5:** Run `flutter analyze --no-fatal-infos` and `flutter test`. Expected: green.
- [ ] **Step 6:** Commit `chore: v1.7.0`.
