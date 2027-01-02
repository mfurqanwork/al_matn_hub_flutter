# Changelog

All notable changes to Al-Matn Hub. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [1.9.1] - 2027-01-02

- Home keeps the after-prayer adhkar first, from each adhan until the next, and marks the set done once read. Morning or evening adhkar, hasanat, Continue Quran and Continue Hadith follow below.
- Bring back the green banners for those cards.
- The monthly timetable shows prayer times only. Masjid times still appear on Home and the Prayer Times page.

## [1.9.0] - 2027-01-01

Submitted to Google Play. Coming from a GitHub APK? Google Play signs the app with a new key, so it can't update the old installation. Once the Play listing is live, save a Hasanat backup, uninstall the old app, then install from Play. Bookmarks and settings are not in that backup.

- Prepare Android for Google Play. Replace the GitHub APK installer with optional Play updates, download progress and restart when ready.
- Restore Hadith book references, offer the original Arabic alongside English and avoid a blank card where a translation is missing.
- Load Quran page fonts as you read instead of waiting for 604 fonts at startup.
- Simplify Home and location setup, add an offline privacy policy and let users clear the saved prayer location.
- Use the app's own emerald and gold icons for Home shortcuts, Settings, prayer times, adhkar and daily goals.
- Disable automatic Android backups of private reading data. Manual Hasanat backups remain available.

## [1.8.0] - 2026-12-12

- Personalize your private Hasanat profile with geometric avatars and banners. Explore 26 milestones based on your saved reading history.
- Use Noor for artwork or up to three spare streak freezes. The free weekly freeze is used first. Spending never affects hasanat.
- Longer Quran pages and hadith earn more Noor. Meeting the daily minimum adds 5 Noor once a day. Past Noor is preserved.
- Manage quiet achievement notices and save or restore a local Hasanat backup in Settings.

## [1.7.1] - 2026-12-11

- Open saved Quran pages or hadith directly from **View bookmarks** on the corresponding reading menu.
- Quran pages, hadith, duas and repeat-counter taps now qualify for hasanat in half the previous time.
- Each counted dua tap gives light haptic feedback on supported phones. Turn it off in **Settings > Duas > Counter haptics**.

## [1.7.0] - 2026-12-09

### Added

- **Daily goal and streak:** set a daily minimum in **Settings › Daily goal** (Quran pages, the morning or evening adhkar, after-prayer adhkar, hadith; one page and the adhkar by default). Every day you meet it adds to your streak, and one missed day a week is covered by a free freeze. The Hasanat page opens with a Habits card: a ring of today's hasanat against your goal, the streak, today's checklist and the week at a glance. Home's hasanat tile shows the streak.
- **Evening reminder:** an optional notification at a time you choose (8 PM by default) if today's minimum isn't done yet, in **Settings › Notifications**. It works without a city.
- **Dark mode:** **Settings › Appearance › Theme** chooses System, Light or Dark. Every screen follows it, and the Quran page turns light text on a warm near-black page.

### Changed

- Morning adhkar that are said differently in the evening now have their own evening text (أمسينا, هذه الليلة and so on), with matching English and transliteration.
- Every dua now carries full harakat, including the phrases and parts that had bare letters.
- **Settings › Notifications** groups prayer alerts by prayer: each prayer has its own heading with the adhan switch and then the masjid switch.
## [1.6.0] - 2026-12-08

### Added

- **After-prayer adhkar:** after each prayer, Home offers that prayer's adhkar until you've read them or the next prayer begins. Fajr and Maghrib have their own extras, and on Fridays Dhuhr's set is After Jumu'ah.
- **My masjid** (Settings › My masjid): your masjid's name and congregation times, each prayer either minutes after the adhan or a fixed time, plus Jumu'ah. The times show under the adhan on Home's cards, the Prayer Times page and the monthly timetable, and **Before masjid** alerts can remind you a few minutes ahead.
- **Transliteration** under every dua's Arabic, which search also matches. The new **Aa** button in the reader changes the text size and turns transliteration on or off.
- Home's quick actions now include **Bookmarks**, **Hasanat**, **Prayer times** and **Settings**.

### Changed

- **Home** is more compact: one wide card for the adhkar due now, a two-column grid for hasanat and continue reading, and four-across quick actions. The settings button sits in a tinted circle.
- The bottom bar has four tabs: Home, Quran, Hadith and Duas. Bookmarks open from Home.
- Home's prayer cards follow the prayer day, from Fajr to the next Fajr, and Friday's Dhuhr card reads Jumu'ah.
- The note shown while reading is an emerald pill with the hasanat star and the amount in gold.
- Duas are cleaned up: instructions such as when and how many times to say a dua moved out of the Arabic into a note above it, counts fixed, and 66, 67 and 243 split into their parts.

## [1.5.0] - 2026-12-08

### Added

- **Hasanat:** the app counts the hasanat of the Quran pages you read, the duas and adhkar you say and the hadith you read, using rewards stated in authentic hadith (each with its reference) and, where none is stated, the general rule that a good deed is written as ten. A page, dua or hadith counts only after the time it takes to read it.
- A **Hasanat** page with today's total and Noor, where today's hasanat came from, the last seven days, and every rule with its source. Home shows today's hasanat, and **Settings › Hasanat** turns off the short note shown while reading.
- New icons for Duas, Hadith, Hasanat and Noor.

### Changed

- The after-prayer and before-sleep tasbih now count each phrase separately, and counter taps faster than the phrase can be said don't count.

## [1.4.0] - 2026-12-07

### Changed

- Refreshed prayer times, settings, Duas and the readers with a lighter background and clearer cards. Each Dua category has its own line art.
- Amiri is bundled, so Arabic headings and surah names render offline.

### Fixed

- Hadith book names, Home's cards and the bottom bar labels no longer overflow or clip at larger text sizes.

## [1.3.0] - 2026-12-07

### Added

- **Duas:** Hisnul Muslim (*Fortress of the Muslim*) in a new **Duas** tab, as a grid of coloured categories. Each dua shows the Arabic, how many times to say it, the English and its reference. Search in English or Arabic (with or without vowel marks), star your favourites, and make the text smaller or larger.
- **Morning and Evening Adhkar** with a tap counter: tap the circle for each repeat and it moves on by itself when you finish a dua. The app remembers how far you got until the next Fajr (morning) or Asr (evening), and Home shows today's progress.
- **Notifications:** a reminder at each prayer time, and for the morning and evening adhkar 20 minutes after Fajr and Asr. **Settings › Notifications** turns them on, and each one on or off. **Exact timing** makes them arrive on the minute. Tapping an adhkar reminder opens the adhkar where you left off.

### Changed

- The bottom bar has five tabs: Home, Quran, Hadith, Duas and Bookmarks.
- Home's Quick Actions include **Supplications**.

## [1.2.0] - 2026-12-07

### Added

- **Home** shows your city and today's Hijri date at the top.
- **Home's prayer cards** keep the day's earlier times a swipe back, and open on the prayer in progress and the next one. They're shorter, with a larger name and time, and the countdown beside the time.
- **Update progress:** Settings shows a progress bar while an update downloads, with the percentage and how many megabytes are done. Home's update card shows the megabytes too.

### Changed

- **Monthly Timetable:** shaded day and date columns, banded time columns so each prayer is easy to follow down the month, and AM/PM on every time. It now fits a 360 dp phone without scrolling sideways.

## [1.1.0] - 2026-12-07

### Added

- **Prayer times by the week:** swipe the Prayer Times page through 3 days back and 3 days ahead, with dots showing where you are. Each day has an icon for every time.
- **Monthly Timetable:** every day of a month in one table (weekday, date, Hijri day, Fajr, Sunrise, Dhuhr, Asr, Maghrib, Isha) with today highlighted. Switch months with the arrows.
- **Hijri dates** on the Prayer Times page and in the timetable, from the Umm al-Qura calendar. **Settings › Prayer times › Hijri date** moves them up to 2 days either way to match your local moon sighting.
- **Qiyam:** the start of the last third of the night, shown after Isha.
- **Home:** compact prayer cards, two across: the prayer in progress, the next one counting down, and the times after it a swipe away.

### Changed

- CI and release workflows use the current GitHub Actions versions (Node 24).

## [1.0.0] - 2026-12-06

The first release on GitHub.

### Added

- **Quran:** the full mushaf, page by page in the King Fahd Complex (QCF) script, with the surah and juz lists, search, and "Continue Quran" from the last page you read.
- **Hadith:** the six major collections (Sahih al-Bukhari, Sahih Muslim, Sunan Abu Dawud, Jami' at-Tirmidhi, Sunan an-Nasa'i, Sunan Ibn Majah), chapter by chapter, Arabic with English, with reference numbers and "Continue Hadith".
- **Bookmarks** for Quran pages and hadiths.
- **Prayer times:** today's times and a countdown to the next prayer, for 34,000+ cities or your location, shown in the city's own time. Calculation method and Asr method follow the country, or your choice.
- **Settings:** location, prayer calculation, and automatic tracking of your last read page.
- **Updates:** the Android app checks GitHub for a new version, downloads it and opens the installer.
