# Prayer times redesign: day pager, monthly timetable, Home carousel and Hijri dates — design

## Why

The Prayer Times page lists only today's six times, and Home shows the next prayer as one line in a green banner. The
owner wants it to feel like a modern athan app. They sent three reference screenshots from IslamicFinder's Athan app:
a monthly timetable, a single day's times with dots to swipe between days, and Home's "Next" card with a countdown
ring, with the following prayers as cards beside it.

Success means four things:
- On Home, the next time appears as a card with a ring counting down, and swiping shows the times after it.
- On the Prayer Times page, swiping moves between 3 days back and 3 days ahead.
- One tap on "Monthly Timetable" shows the whole month, and the arrows move between months.
- Hijri dates match the local calendar once the owner sets the adjustment.

## Goals

1. **Day view** on the Prayer Times page:
   - one page per day for the week around today (3 back, today, 3 ahead), with 7 dots;
   - each page shows the date, its Hijri date, and rows with an icon for Fajr, Sunrise, Dhuhr, Asr, Maghrib, Isha
     and Qiyam.
2. **Monthly Timetable**:
   - reached from a "Monthly Timetable" text button with a calendar icon on the Prayer Times page;
   - one row per day with the weekday, the day of the month, the Hijri day and the six times, with today highlighted;
   - ‹ › arrows to switch months.
3. **Home carousel**: the next time is a card with a "Next" badge and a countdown ring. The cards after it scroll
   sideways, with the edge of the following card showing.
4. **Hijri dates**:
   - calculated with the Umm al-Qura calendar;
   - a whole-day adjustment from −2 to +2 in **Settings › Prayer times**, defaulting to 0.
5. **Qiyam**: the start of the last third of the night, shown as a time like Sunrise and never treated as a prayer.

## Non-goals

- Adhan notifications or sounds. The speaker icons in the reference are notification toggles, and the app has no
  notifications. That is a separate project.
- Share buttons, menstrual mode, goals, ads, a Qibla compass, home-screen widgets.
- Days beyond ±3 in the day view: the Monthly Timetable covers them (the owner chose option A).
- A Hijri date on Home's header, and a Hijri calendar view.
- Changing how prayer times are calculated, or the calculation method and Asr settings.

## Anti-goals

- Any network call. Times and Hijri dates are calculated on the phone, as today.
- Showing a non-prayer (Sunrise, Qiyam) as the "next prayer" on the Prayer Times page. `nextPrayerProvider` keeps its
  meaning.
- Losing what the current page gets right:
  - times shown in the city's own time zone, with the note when that differs from the phone's;
  - past prayers ticked;
  - the high-latitude case where last night's Isha falls after midnight.
- Recomputing schedules every second. The clock ticks each second; schedules change only when the city's date
  changes, as in `prayer_providers.dart` today.

## Approaches

**Hijri dates**
- **Chosen (owner, option A):** the `hijri` package (Umm al-Qura, about 49k downloads a month, updated May 2026), plus a
  whole-day adjustment.
  - Checked for December 2026: Umm al-Qura puts 1 Rajab 1448 on Dec 10; the owner's IslamicFinder timetable for
    Bahawalpur puts it on Dec 11. An adjustment of −1 matches every day of that month.
- Rejected: calculated with no adjustment (option B), which can be a day off the local mosque; no Hijri at all
  (option C).
- Rejected: writing our own Umm al-Qura tables, which would duplicate a maintained package.

**Day view range**
- **Chosen (owner, option A):** a fixed week (3 back, today, 3 ahead) with 7 dots, opening on today.
- Rejected (B): unlimited swiping with a "Today" button. Dots can't show an unlimited range, and it overlaps the
  timetable.

**Home**
- **Chosen:** a horizontal `PageView` with `viewportFraction` below 1, so the following card's edge shows. Its cards
  are the upcoming times in time order.
- This was the one sensible approach. A plain horizontal list doesn't snap to cards, and a vertical stack would push
  the Continue banners down.

## Decisions

### Hijri dates

- **The date conversion is pure Dart.** A function in the prayer-times domain takes a Gregorian date and the
  adjustment, and returns a Hijri day, month and year. The adjustment is applied by shifting the Gregorian date by
  that many days before converting.
  - Example: with −1, Dec 11 2026 converts as Dec 10, giving 1 Rajab 1448.
- **Month names are our own English list**, not the package's spellings: Muharram, Safar, Rabi' al-Awwal,
  Rabi' al-Akhir, Jumada al-Ula, Jumada al-Akhirah, Rajab, Sha'ban, Ramadan, Shawwal, Dhu al-Qa'dah, Dhu al-Hijjah.
  - The full form is `26 Jumada al-Akhirah 1448`.
- **The Hijri date changes at the city's midnight**, not at Maghrib, matching the reference timetable. (Owner can
  overrule.)
- **The adjustment is stored** in `SharedPreferences` next to the other prayer settings. It is part of `PrayerSettings`
  with a `setHijriAdjustment(int)` on the notifier. Values outside −2..+2 read as 0.
- **Settings › Prayer times gets a new tile** after "Asr method":
  - title "Hijri date";
  - value: today's Hijri date, plus `· adjusted −1 day` when the adjustment isn't 0;
  - tapping opens the same option sheet the method pickers use, with the options "2 days earlier", "1 day earlier",
    "As calculated (Umm al-Qura)", "1 day later" and "2 days later".

### Qiyam

- **What it is:** a seventh `PrayerSlot` (`qiyam`, label "Qiyam") with `isPrayer == false`, like Sunrise. Its time is
  `adhan_dart`'s `SunnahTimes.lastThirdOfTheNight`.
- **A day's Qiyam is the night that follows that day's Isha**, so its time falls on the next calendar date. It is
  listed last, matching the reference's order. (Owner can overrule.)
- **Calculation needs tomorrow's Fajr.** `SunnahTimes` computes it from the `PrayerTimes` it is given, so no extra
  day needs to be passed in.
- **Everything that loops over `PrayerSlot.values` must keep working.** In particular, `nextPrayerAmong` already
  skips non-prayers.

### Prayer Times page (day view)

- **App bar:** unchanged (logo, "Prayer Times", close).
- **Below it, in order:**
  - the location header (unchanged, tap → Settings);
  - a right-aligned `TextButton.icon` with `Icons.calendar_month_rounded` and "Monthly Timetable", which pushes
    `/prayer-times/month`;
  - the day pager;
  - the 7 dots;
  - the method line and the time-zone note.
- **Each day page:**
  - a centred, bold date (`Mon, December 07, 2026`, in the app's locale formatting) with the Hijri date under it;
  - then the seven rows, each with a slot icon, its label, and its time right-aligned.
- **Today's page** keeps today's markings:
  - the next prayer's row is highlighted with its countdown;
  - past prayers get the tick;
  - the "Next: Fajr tomorrow…" line appears when the next prayer isn't one of today's rows.
- **Other days** show plain rows.
- **Paging:** the pager opens on today, the middle page. When the city's date changes while the page is open, the
  window moves so today is the middle page again.
- **Dots:** 7 dots, the active one in the theme's primary colour and slightly larger, and the others grey.
- **Slot icons:** a distinct Material icon per slot. The builder picks them; Fajr, Sunrise, Maghrib and Isha should
  read as different times of day.

### Monthly Timetable

- **Route:** `/prayer-times/month`, a child of `/prayer-times`, inside the shell. The app bar reads "Monthly Timetable"
  with a back arrow.
- **Header:**
  - ‹ and › icon buttons around the month (`December 2026`);
  - under it, the Hijri months the month spans (`Jumada al-Akhirah – Rajab 1448`, or `… 1448 – … 1449` across a
    year);
  - then the city and method line.
- **Range:** it opens on the city's current month. The arrows move one month at a time, within the `hijri` package's
  range (March 1937 to October 2077; it throws outside 1356–1500 AH). At either end the arrow is disabled. *(Builder
  check; my call.)* The Hijri function can therefore return a non-null date for every date the app can reach.
- **Table:**
  - **Columns:** Day (`Tue`), the day of the month, Hijri day, Fajr, Sunrise, Dhuhr, Asr, Maghrib, Isha. Qiyam is not
    a column.
  - **Time format:** `h:mm` without AM/PM, or `HH:mm` when the phone uses 24-hour time
    (`MediaQuery.alwaysUse24HourFormatOf`).
  - **New Hijri month:** a thin label row names the new month (`Rajab`) before its day 1, as in the reference.
  - **Today:** its row is highlighted in the primary colour with white text.
  - **Width:** the table must fit a 360 dp wide phone at normal text size. When it doesn't (large text), it scrolls
    sideways rather than wrapping.
- **Time zone:** times are in the city's time zone, as on the day view, and the time-zone note is shown when it
  applies.

### Home carousel

- **Placement:** it replaces `NextPrayerCard`, in the same place (after `UpdateBanner`, before the Continue banners).
- **With no location set**, it stays a single banner, "Prayer Times · Tap to set your location", as today.
- **Cards:** the next 6 times after now in time order, across all seven slots and crossing into tomorrow.
- **The first card:**
  - a "Next" badge;
  - the slot name, large;
  - its time;
  - a ring on the right with the countdown (`-00:27:13`) inside it.
  - The ring fills with the share elapsed between the previous time and this one.
- **Later cards:** the slot name and the time, in a quieter style, with no ring.
- **Tapping any card** opens `/prayer-times`.
- **Note on what was said earlier:** the first card can be Sunrise or Qiyam when that comes before the next prayer. This
  is how the reference behaves, and it is the only way Qiyam ever shows on Home. (I had said Qiyam would "never count
  as next prayer"; that still holds for the Prayer Times page.)
- **Look:** white cards with a 24 dp radius, the "Next" badge in the theme's amber or secondary colour, and the ring's
  progress in the primary colour. The countdown refreshes from `nowProvider`.

### Data and providers

- **A function for a range of days:** `computePrayerDays(location, method, asr, from, count)` returns `count`
  consecutive `PrayerDay`s.
  - The day pager uses 7 days around today, the timetable uses a whole month, and the carousel uses yesterday, today
    and tomorrow, like `_prayerDaysProvider` now. *(Builder check; my call.)* Yesterday is needed because a day's Qiyam
    falls after midnight (about 01:00–01:40 in Bahawalpur): it is still upcoming after midnight, and it is the
    "previous time" the ring fills from before Fajr. It also keeps the high-latitude case (last night's Isha after
    midnight) working.
  - `computePrayerDaysAround` becomes a call to it.
- **`PrayerDay` gains a Hijri date.** Alternatively a separate lookup, if that keeps `PrayerDay` free of settings.
  Builder's call.
- **Providers:** a week provider and a month provider (a family keyed by year and month). Both are recomputed only
  when the settings or the city date change.

## Constraints

- Flutter 3.41.1, Riverpod 3, go_router; tests with `flutter_test`.
- Theme:
  - colours from the theme (`colorScheme.primary` = emerald `0xFF007A33`), not new hard-coded greens;
  - the off-white page background and white cards already in use;
  - `SettingsTile` and the option sheet reused in Settings.
- Keep each file's line endings (several files are CRLF).
- A CHANGELOG `[Unreleased]` entry, since `lib/` changes.
- No attribution lines in commits or PRs.

## Left to the builder

- The exact slot icons, the ring's stroke width and sizes, and the card's height.
- Whether the Hijri date lives on `PrayerDay` or in a separate lookup.
- The table's column widths, as long as it fits 360 dp at normal text size.
- Splitting the screen into files. Widgets that grow large go in `presentation/widgets/`.

## Tests that prove it

- **Hijri:**
  - Dec 10 2026 at 0 → 1 Rajab 1448;
  - Dec 11 2026 at −1 → 1 Rajab 1448;
  - Dec 7 2026 at −1 → 26 Jumada al-Akhirah 1448;
  - the month names spelled as above;
  - an out-of-range stored adjustment reads as 0.
- **Qiyam:** for Bahawalpur on Dec 7 2026 (Karachi, Hanafi), the time falls after that day's Isha and before Dec 8's
  Fajr. `nextPrayerAmong` never returns it.
- **Days:** `computePrayerDays` returns a month's days in order, including across the turn of the year.
- **Carousel:**
  - 6 upcoming times in time order;
  - the first one counts down;
  - after Isha the list continues with Qiyam and tomorrow's Fajr.
- **Widgets:**
  - the day pager opens on today, a swipe shows tomorrow's date, and there are 7 dots;
  - "Monthly Timetable" opens the table for the current month, and › shows the next month's name;
  - today's row is highlighted;
  - the Settings tile changes the Hijri date it shows.
