# Changelog

All notable changes to Al-Matn Hub. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow [Semantic Versioning](https://semver.org/).

## [Unreleased]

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
