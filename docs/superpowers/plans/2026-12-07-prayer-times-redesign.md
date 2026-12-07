# Prayer Times Redesign Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Hijri dates with an adjustment, a Qiyam time, a swipeable week on the Prayer Times page, a Monthly Timetable,
and a carousel of upcoming times on Home. Shipped as v1.1.0.

**Architecture:**
- **Pure Dart in `lib/features/prayer_times/domain/`:** Hijri conversion, day ranges and the upcoming-times list.
- **Riverpod providers:** they recompute only when the settings or the city date change.
- **Widgets:** each new widget goes in its own file under `presentation/`.

**Tech Stack:** Flutter 3.41.1, Riverpod 3, go_router, `adhan_dart` 2.0.2 (`SunnahTimes`), `hijri` ^3.0.1.

**Spec:** `docs/superpowers/specs/2026-12-07-prayer-times-redesign-design.md`

## Global Constraints

- Times are in the city's time zone, and "today" is the city's date. No network calls.
- `nextPrayerProvider` and `nextPrayerAmong` never return Sunrise or Qiyam.
- **Hijri:**
  - Umm al-Qura through `hijri`; the adjustment runs from −2 to +2 and defaults to 0.
  - Month names, exactly: Muharram, Safar, Rabi' al-Awwal, Rabi' al-Akhir, Jumada al-Ula, Jumada al-Akhirah, Rajab,
    Sha'ban, Ramadan, Shawwal, Dhu al-Qa'dah, Dhu al-Hijjah. The label reads `26 Jumada al-Akhirah 1448`.
  - The Hijri date changes at the city's midnight.
- **Reachable months:** April 1937 to October 2077. This is the `hijri` package's range (1356–1500 AH) with room for
  ±2 days.
- **Colours** come from the theme (`colorScheme.primary`, `colorScheme.secondary`). The existing neutrals stay as they
  are: text `0xFF1A1A1A`, secondary text `Colors.grey.shade600`, white cards on `Colors.grey.shade50`.
- **Copy, exactly:**
  - the button: "Monthly Timetable";
  - the timetable's app bar: "Monthly Timetable";
  - the Home badge: "Next";
  - the Settings tile title: "Hijri date";
  - the Settings options: "As calculated (Umm al-Qura)", "2 days earlier", "1 day earlier", "1 day later",
    "2 days later".
- **Files:** keep each file's line endings, no attribution lines, and an `[Unreleased]` CHANGELOG line, since `lib/`
  changes.

## Review Focus

1. **The city's date changes while a page is open:** the week recentres on the new today, and the carousel keeps
   last night's Qiyam until it passes.
2. **High latitudes** (Reykjavík in June): the next prayer is unchanged, and Qiyam is ordered after that day's Isha
   even when Isha falls after midnight.
3. **City time zone differs from the phone's:** today's highlight in the week and the timetable follows the city's
   date.
4. **Large text** (text scale 1.5): the timetable scrolls sideways instead of overflowing, and the day rows don't
   overflow.
5. **Hijri at the edges:**
   - with −2 or +2 the month-label rows move with the shifted month start;
   - a month spanning 1448–1449 shows both years in the header;
   - the arrows disable at April 1937 and October 2077.

## Page checklists (ui-consistency)

**Reference pages:**
- **Prayer Times page:** the current `prayer_times_screen.dart`, the family's reference (white rows, radius 16,
  `grey.shade100` border, 16/12 padding, 8 dp gaps, 20 dp page padding).
- **Settings:** `SettingsTile` with an 8 dp gap and `_pickOption`.
- **Home:** the column of `UpdateBanner`, then `NextPrayerCard`, with 12 dp gaps, on 20 dp page padding.

**Rules for every UI task:**
- Reuse `SettingsTile`, `_pickOption`, the app bar pattern (logo + Amiri title + close) and `ContinueReadingBanner`
  for the no-location card.
- Do not copy the reference's hard-coded greens: use `colorScheme.primary`.
- Spacing stays on the 4 dp steps already in use (4, 8, 12, 16, 20, 24).
- Card radius is 16 for rows and 24 for the Home carousel cards.

---

### Task 1: Hijri dates and the adjustment setting (domain)

**Files:**
- Create: `lib/features/prayer_times/domain/hijri_date.dart`
- Modify: `pubspec.yaml` (add `hijri: ^3.0.1`; it is CRLF)
- Modify: `lib/core/constants/app_constants.dart`
- Modify: `lib/features/prayer_times/domain/prayer_settings.dart`
- Test: `test/features/prayer_times/hijri_date_test.dart`, `test/features/prayer_times/prayer_settings_test.dart`

**Produces:**
- `class HijriDate { final int day, month, year; String get monthName; String get label; }`
- `HijriDate hijriFor(DateTime date, {int adjustment = 0})`
- `const List<String> hijriMonthNames`
- `final DateTime firstTimetableMonth = DateTime(1937, 4)` and `lastTimetableMonth = DateTime(2077, 10)`
- `PrayerSettings.hijriAdjustment` (int, default 0)
- `PrayerSettingsNotifier.setHijriAdjustment(int)`
- `AppConstants.prefHijriAdjustment = 'prayer_hijri_adjustment'`

**Steps:**
- [ ] **Write the tests first.**
  - `hijriFor(DateTime(2026,12,10))` gives day 1, month 7, year 1448, label `1 Rajab 1448`.
  - `hijriFor(DateTime(2026,12,11), adjustment: -1)` gives `1 Rajab 1448`.
  - `hijriFor(DateTime(2026,12,7), adjustment: -1)` gives `26 Jumada al-Akhirah 1448`.
  - `hijriMonthNames` equals the twelve names above.
  - The settings test: a stored `prayer_hijri_adjustment` of `-1` reads −1, a stored `5` reads 0,
    `setHijriAdjustment(2)` writes 2, and `setMethod`/`chooseCity` keep the adjustment.
- [ ] **Run** `flutter test test/features/prayer_times/hijri_date_test.dart test/features/prayer_times/prayer_settings_test.dart`.
  Expected: FAIL (missing file and member).
- [ ] **Implement.**
  - `hijriFor` shifts by `adjustment` days with `DateTime.utc` arithmetic, then calls
    `HijriCalendar.fromDate(DateTime(y, m, d))`.
  - In the settings, replace the three hand-built `PrayerSettings(...)` with one private `_with(...)` so new fields
    can't be dropped.
- [ ] **Run again.** Expected: PASS. Then run `flutter test`, which should pass.
- [ ] **Commit** `feat(prayer): Hijri dates with a day adjustment setting`.

### Task 2: Qiyam, day ranges and upcoming times (domain + providers)

**Files:**
- Modify: `lib/features/prayer_times/domain/prayer_schedule.dart`, `lib/features/prayer_times/domain/prayer_providers.dart`
- Test: `test/features/prayer_times/prayer_schedule_test.dart`, `test/features/prayer_times/prayer_providers_test.dart`

**Consumes:** Task 1 `hijriFor`, `PrayerSettings.hijriAdjustment`.

**Produces:**
- `PrayerSlot.qiyam` (label `Qiyam`, `isPrayer` false, last in `values`). `PrayerDay.times[qiyam]` is
  `SunnahTimes(pt).lastThirdOfTheNight` in the city's zone.
- `List<PrayerDay> computePrayerDays({location, method, asr, required DateTime from, required int count})`.
  `computePrayerDaysAround` now calls it.
- `class UpcomingTime { PrayerSlot slot; tz.TZDateTime time; tz.TZDateTime previous; }`
- `List<UpcomingTime> upcomingTimes(List<PrayerDay> days, DateTime now, {int count = 6})`:
  - all slots across `days` with `time > now`, in time order, then the first `count`;
  - `previous` is the latest time ≤ now for the first item, and the item before for the rest.
- **Providers:**
  - `prayerWeekProvider` (`List<PrayerDay>?`): 7 days starting 3 before the city date.
  - `prayerMonthProvider` (family keyed by `({int year, int month})`): that month's days. It depends on the settings
    only, not on `nowProvider`.
  - `upcomingTimesProvider` (`List<UpcomingTime>?`): from yesterday, today and tomorrow, with `now`.
  - `cityDateProvider`: the city's date, made public.

**Steps:**
- [ ] **Write the tests first.**
  - **Bahawalpur** (29.3956, 71.6836, `Asia/Karachi`, Karachi, Hanafi), Dec 7 2026:
    - Qiyam is after Dec 7's Isha and before Dec 8's Fajr;
    - Fajr shows `05:30` (±1 min) and Isha `18:39` (±1 min), against the owner's IslamicFinder reference.
  - **Days and the next prayer:**
    - `computePrayerDays(from: DateTime(2026,12,30), count: 4)` dates Dec 30, Dec 31, Jan 1 and Jan 2;
    - `nextPrayerAmong` at 23:00 Lahore returns Fajr, not Qiyam.
  - **`upcomingTimes`:**
    - at 23:00 Lahore on Dec 6: Qiyam first, then Fajr, Sunrise, Dhuhr, Asr and Maghrib of Dec 7, and the first
      item's `previous` is Dec 6's Isha;
    - at 00:30 on Dec 7 (days Dec 6–8): first is Dec 6's Qiyam.
  - **Providers:** the week provider's 4th day is the city date. A `prayerMonthProvider((year: 2026, month: 2))` has
    28 days.
- [ ] **Run** both test files. Expected: FAIL.
- [ ] **Implement.**
  - **Screen test fix:** add Qiyam to `prayer_times_screen_test`'s first test's name list only if Task 3 hasn't
    already rewritten it.
  - **Fix any `PrayerSlot.values` loop that assumes six slots:** the screen's tick shows only for `slot.isPrayer`,
    and Qiyam never gets a tick.
- [ ] **Run** `flutter test`. Expected: PASS.
- [ ] **Commit** `feat(prayer): Qiyam time, day ranges and upcoming times`.

### Task 3: Prayer Times page — week pager, dots, Monthly Timetable button

**Files:**
- Modify: `lib/features/prayer_times/presentation/screens/prayer_times_screen.dart`
- Create: `lib/features/prayer_times/presentation/widgets/prayer_day_view.dart` (one day's date header + rows)
- Create: `lib/features/prayer_times/presentation/widgets/page_dots.dart`
- Test: `test/features/prayer_times/prayer_times_screen_test.dart`

**Consumes:** Task 2's `prayerWeekProvider`, `cityDateProvider`, `nextPrayerProvider`, `hijriFor`.

**Checklist:**
- **Order:** the location header (unchanged), then a right-aligned
  `TextButton.icon(Icons.calendar_month_rounded, 'Monthly Timetable')` that pushes `/prayer-times/month`, then a
  `PageView` of 7 `PrayerDayView`s, then `PageDots(count: 7, index)`, then the method line and the time-zone note.
- **Date header:** a centred bold date via `MaterialLocalizations.formatFullDate`, with the Hijri label under it in
  `grey.shade600`.
- **Rows:** the current `_PrayerRow` look, plus a leading slot icon (20 dp, `grey.shade700`, primary on the next row).
  All 7 slots.
- **Today's page only:** the next-row highlight, countdown, ticks and the "Next: … tomorrow" line. Other pages show
  plain rows.
- **Dots:** the active one is 8 dp in primary, the others 6 dp in `grey.shade300`, with 6 dp spacing.
- **Opening and rollover:** the page opens on page 3. When the city date changes, it jumps to page 3 (key the
  `PageController` by the city date).

**Steps:**
- [ ] **Write the widget tests first** (the existing `app()` helper, Lahore, `DateTime.utc(2026,12,6,6)`):
  - all seven labels show, including Qiyam;
  - "Monthly Timetable" is present;
  - 7 dots;
  - fling left: the date text for Mon, Dec 7 shows (via `formatFullDate`);
  - the Hijri label for Dec 6 shows;
  - the existing countdown, tick and high-latitude tests are kept on today's page.
- [ ] **Run** the screen test. Expected: FAIL.
- [ ] **Implement, then run it again.** Expected: PASS. Then run `flutter test`.
- [ ] **Commit** `feat(prayer): swipe through the week on the Prayer Times page`.

### Task 4: Monthly Timetable

**Files:**
- Create: `lib/features/prayer_times/presentation/screens/monthly_timetable_screen.dart`
- Modify: `lib/core/router.dart` (child route `month` under `/prayer-times`)
- Test: `test/features/prayer_times/monthly_timetable_screen_test.dart`

**Consumes:** `prayerMonthProvider`, `cityDateProvider`, `hijriFor`, `firstTimetableMonth`, `lastTimetableMonth`,
`timezoneNote`.

**Checklist:**
- **App bar:** the Prayer Times app bar pattern with the title "Monthly Timetable" and a back arrow. The close
  button is replaced by `BackButton`.
- **Header:**
  - `IconButton(chevron_left)`, the month name (`DateFormat`-free: `MaterialLocalizations.formatMonthYear`), then
    `IconButton(chevron_right)`;
  - under it, the Hijri span (`Jumada al-Akhirah – Rajab 1448`, or `Dhu al-Hijjah 1448 – Muharram 1449`);
  - then the city and method line, and the time-zone note.
- **Table:**
  - **Columns:** Day, Date, Hijri, Fajr, Sunrise, Dhuhr, Asr, Maghrib, Isha. The header row is in `grey.shade600`
    w600, 12 sp.
  - **Rows:** 13 sp, 36 dp high, with alternate rows white and `grey.shade50`.
  - **Today's row:** a primary background with white text.
  - **New Hijri month:** a full-width label row before each day 1 of a Hijri month after the first row.
- **Time format:** `h:mm` without AM/PM, or `HH:mm` when `MediaQuery.alwaysUse24HourFormatOf(context)`.
- **Width:** `LayoutBuilder` checks whether the table fits. If it doesn't, it scrolls horizontally.
- **Range:** the arrows disable at the first and last reachable month. It opens on the city's current month and
  scrolls today's row into view.

**Steps:**
- [ ] **Write the widget tests first** (Lahore, Dec 6 2026):
  - "December 2026" and "Jumada al-Akhirah – Rajab 1448" show;
  - 31 day rows;
  - a "Rajab" label row;
  - today's row has the primary colour;
  - tap › and "January 2027" shows;
  - at text scale 1.5 there are no overflow exceptions (`tester.takeException()` is null);
  - from `PrayerTimesScreen`, tapping "Monthly Timetable" pushes it, using a `GoRouter` in the test.
- [ ] **Run.** Expected: FAIL.
- [ ] **Implement, then run.** Expected: PASS. Then run `flutter test`.
- [ ] **Commit** `feat(prayer): monthly timetable`.

### Task 5: Home carousel and the Hijri setting

**Files:**
- Create: `lib/features/prayer_times/presentation/widgets/prayer_carousel.dart`
- Delete: `lib/features/prayer_times/presentation/widgets/next_prayer_card.dart` and its test (replaced)
- Modify: `lib/features/quran/presentation/screens/home_screen.dart` (`NextPrayerCard` becomes `PrayerCarousel`)
- Modify: `lib/features/settings/presentation/screens/settings_screen.dart`
- Test: `test/features/prayer_times/prayer_carousel_test.dart`, `test/features/prayer_times/settings_screens_test.dart`

**Consumes:** `upcomingTimesProvider`, `nowProvider`, `prayerSettingsProvider`, `hijriFor`, `setHijriAdjustment`.

**Checklist:**
- **Carousel layout:** a `PageView` with `viewportFraction: 0.86`, 150 dp high, `padEnds: false`. Each card is white
  with radius 24, an 8 dp right margin, the `grey.shade100` border and a soft shadow.
- **The first card:**
  - a "Next" pill in `colorScheme.secondaryContainer`;
  - the slot label 28 sp bold;
  - the time 18 sp;
  - on the right, a 96 dp `CircularProgressIndicator(value: elapsed/total, strokeWidth: 6)` in primary on a
    `grey.shade200` track, with `-HH:MM:SS` inside.
- **Other cards:** the label 22 sp w700 in `grey.shade500` and the time 16 sp. Tapping any card goes to
  `/prayer-times`.
- **No location:** the same `ContinueReadingBanner` ("Prayer Times" / "Tap to set your location", mosque icon) that
  opens `showLocationSetupSheet`.
- **Home spacing:** unchanged (12 dp after the carousel).
- **Settings:** after "Asr method", an 8 dp gap, then
  `SettingsTile(icon: Icons.calendar_today_rounded, title: 'Hijri date', value: '<today label>[ · adjusted −1 day]')`.
  - It opens `_pickOption<int>` with `recommendedLabel: 'As calculated (Umm al-Qura)'`, options `[-2, -1, 1, 2]`, and
    labels "2 days earlier" … "2 days later";
  - `selected`: null when 0;
  - `onSelected`: `(v) => notifier.setHijriAdjustment(v ?? 0)`.

**Steps:**
- [ ] **Write the tests first.**
  - **Carousel**, at 23:00 Lahore: "Next" and "Qiyam" on the first card, a countdown text matching `-0\d:\d\d:\d\d`,
    and "Fajr" present.
  - **No location:** "Tap to set your location".
  - **Settings:** the Hijri tile shows `25 Jumada al-Akhirah 1448` at Dec 6 2026 with adjustment 0. Picking
    "1 day earlier" shows `24 Jumada al-Akhirah 1448 · adjusted −1 day`.
- [ ] **Run.** Expected: FAIL.
- [ ] **Implement, then run.** Expected: PASS. Then run `flutter test` and `flutter analyze --no-fatal-infos`.
- [ ] **Commit** `feat(prayer): upcoming prayers carousel on Home and the Hijri date setting`.

### Task 6: Docs, version, screenshots

**Files:** `CHANGELOG.md`, `pubspec.yaml` (`1.1.0+10100`), `README.md` (the Prayer times features), and
`docs/images/home.jpg` and `docs/images/prayer-times.jpg` (only if the web build still runs at 375×812).

- [ ] **CHANGELOG:** a `[1.1.0] - 2026-12-07` section with Added (week swipe, Monthly Timetable, Hijri dates with an
  adjustment, Qiyam, Home carousel) and Changed (CI actions on Node 24).
- [ ] **README:** describe the timetable, the Hijri dates and the week view in the Prayer times section.
- [ ] **Commit** `docs: v1.1.0 changelog, README and screenshots`.

### Task 7: Ship

- [ ] Push, open a PR to main, wait for `check` and `changelog`, then squash-merge (admin, which the owner approved).
- [ ] Tag `v1.1.0` on the merged main, then push it.
- [ ] Watch the Release run.
- [ ] Confirm `/releases/latest` is `v1.1.0` with `Al-Matn-Hub-1.1.0.apk` and a digest.
