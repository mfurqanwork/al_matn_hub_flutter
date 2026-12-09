<div align="center">

<img src="assets/icons/logo.png" alt="Al-Matn Hub logo" width="96">

# Al-Matn Hub

**The Quran, the six books of Hadith and today's prayer times in one calm app — without ads or an account.**

[![Release](https://img.shields.io/github/v/release/mfurqanwork/al_matn_hub_flutter?color=007a33)](https://github.com/mfurqanwork/al_matn_hub_flutter/releases/latest)
[![CI](https://github.com/mfurqanwork/al_matn_hub_flutter/actions/workflows/ci.yml/badge.svg)](https://github.com/mfurqanwork/al_matn_hub_flutter/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-b8860b.svg)](LICENSE)

<sub><b>Built with</b></sub><br>

[![Flutter](https://img.shields.io/badge/Flutter-02569b?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-0175c2?logo=dart&logoColor=white)](https://dart.dev)
[![Riverpod](https://img.shields.io/badge/Riverpod-1a1a1a)](https://riverpod.dev)
[![go_router](https://img.shields.io/badge/go__router-02569b)](https://pub.dev/packages/go_router)
[![Hive](https://img.shields.io/badge/Hive-ffa000)](https://pub.dev/packages/hive)
[![Android](https://img.shields.io/badge/Android-3ddc84?logo=android&logoColor=white)](https://www.android.com)

**[Download for Android](https://github.com/mfurqanwork/al_matn_hub_flutter/releases/latest)**

</div>

## The problem

Reading the Quran, looking up a hadith and checking when Asr starts usually means three apps, each with its own
ads, sign-in and idea of where you left off.

**Al-Matn Hub** keeps them together: the mushaf as printed, the six major hadith collections in Arabic and English,
and the day's prayer times for your city — all on the phone, picking up where you stopped.

| Home | Quran | Hadith |
| :---: | :---: | :---: |
| <img src="docs/images/home.jpg" alt="Home: next prayer, continue Quran and continue Hadith" width="240"> | <img src="docs/images/quran.jpg" alt="The surah list with search" width="240"> | <img src="docs/images/hadith.jpg" alt="The six hadith collections" width="240"> |

| Prayer times | Settings |
| :---: | :---: |
| <img src="docs/images/prayer-times.jpg" alt="Today's prayer times with the next prayer highlighted" width="240"> | <img src="docs/images/settings.jpg" alt="Settings: location, calculation method, Asr method and updates" width="240"> |

## Features

### Quran

The full mushaf page by page in the King Fahd Complex (QCF) script. Browse by surah or juz, search surahs by name,
bookmark pages, and continue from the last page you read — tracked for you, or only when you choose.

### Hadith

Sahih al-Bukhari, Sahih Muslim, Sunan Abu Dawud, Jami' at-Tirmidhi, Sunan an-Nasa'i and Sunan Ibn Majah, chapter by
chapter, Arabic with English and each hadith's reference number. Bookmark hadiths and continue where you stopped.

### Prayer times

- Fajr, Sunrise, Dhuhr, Asr, Maghrib, Isha and Qiyam (the last third of the night). Swipe through 3 days back
  and 3 days ahead.
- **Monthly Timetable:** a whole month in one table, with the Hijri date beside each day.
- **Hijri dates** from the Umm al-Qura calendar, adjustable by up to 2 days to match your local moon sighting.
- On Home, your city and today's Hijri date sit at the top. Compact cards show the prayer in progress and the next
  one counting down, with the day's earlier times a swipe back and the later ones a swipe forward.
- **Your city or your location:** search 34,000+ cities, or let the app follow you as you travel (it never asks for
  precise location).
- **The city's own time:** times are shown in the city's time zone, with a note when it differs from your phone's.
- **The right calculation:** the method and Asr method recommended for the city's country (Karachi and Hanafi in
  Pakistan, Umm al-Qura in Saudi Arabia, ISNA in North America…), or any of 22 methods you choose.
- **My masjid:** add your masjid's congregation times — minutes after the adhan or a fixed time for each prayer, and
  Jumu'ah — and they show under the adhan everywhere, with optional alerts a few minutes before.
- Calculated on the phone with [adhan](https://github.com/batoulapps/adhan-js)'s astronomy; works offline.

### Duas

Hisnul Muslim (*Fortress of the Muslim*, by Sa'id ibn Ali ibn Wahf al-Qahtani) as a grid of categories: the Arabic,
how many times to say it, the English and the reference for each dua. Search in English or Arabic, star favourites, and
change the text size. Each dua has an English **transliteration** under the Arabic (search finds it too), and notes on
when and how often to say it. **Morning and Evening Adhkar** have a tap counter and remember how far you got until the
next Fajr or Asr; after each prayer, Home offers that prayer's **after-prayer adhkar**.

### Hasanat

Counts the hasanat of the Quran pages, duas and hadith you read, each by a reward stated in authentic hadith — with its
reference — and shows where today's came from, the week, and every rule's source.

Set a **daily goal** in **Settings › Daily goal**: a minimum (a Quran page and the morning or evening adhkar by
default) that keeps your **streak** going, with one free freeze a week, and a ring of today's hasanat against a target.

### Notifications

A reminder at each prayer time, a few minutes before your masjid's congregation, and for the morning and evening
adhkar, each turned on or off in **Settings › Notifications**. They're set on the phone for the week ahead and
refreshed whenever you open the app, so they work offline; **Exact timing** makes them arrive on the minute. An optional evening
reminder nudges you when today's minimum isn't done yet.

### Dark mode

**Settings › Appearance › Theme** follows the phone, or stays Light or Dark. The Quran page reads as light text on a
warm near-black page.

### Updates without a store

The Android app checks this repository for a new release when it starts. When there is one, Home and
**Settings › App** offer it; one tap downloads it, with a progress bar, and opens Android's installer.

## Install on Android

1. Download `Al-Matn-Hub-<version>.apk` from the [latest release](https://github.com/mfurqanwork/al_matn_hub_flutter/releases/latest).
2. Open it. Android asks once to allow installs from your browser or file manager; allow it, then install.
3. From then on the app updates itself: tap **Update available** when it appears.

Android 7.0 or newer. iPhone builds aren't published (iOS doesn't allow installing apps from GitHub).

## Build from source

```sh
git clone https://github.com/mfurqanwork/al_matn_hub_flutter.git
cd al_matn_hub_flutter
flutter pub get
flutter run
```

Requires Flutter 3.41.1 (stable). Run the checks CI runs with `flutter analyze --no-fatal-infos` and `flutter test`.
See [CONTRIBUTING.md](CONTRIBUTING.md) for how changes reach `main`, and [docs/RELEASING.md](docs/RELEASING.md) for
how releases are cut and signed.

## Project layout

```
lib/
  core/            router, theme, shared widgets
  features/
    quran/         mushaf reader, surah and juz lists, bookmarks, Home
    hadith/        collections, chapters, reader
    prayer_times/  calculation, cities, location, Prayer Times page
    duas/          Hisnul Muslim: categories, reader, adhkar progress, search
    hasanat/       deed recording, rules and the Hasanat page
    notifications/ alert planning, scheduling and the Settings section
    settings/      Settings screen
    updates/       GitHub release check and in-app install
assets/            hadith collections, duas, city list, icons
tool/              build_cities.dart (regenerates assets/geo from GeoNames),
                   build_duas.dart (regenerates assets/duas from hisnmuslim.com)
```

## Credits

- **Quran text and script:** the [`quran`](https://pub.dev/packages/quran) and
  [`qcf_quran_plus`](https://pub.dev/packages/qcf_quran_plus) packages, with the King Fahd Glorious Quran Printing
  Complex's QCF fonts.
- **Prayer calculation:** [`adhan_dart`](https://pub.dev/packages/adhan_dart), a port of the Batoul Apps
  [adhan](https://github.com/batoulapps/adhan-js) library.
- **Hijri dates:** [`hijri`](https://pub.dev/packages/hijri), using the Umm al-Qura calendar.
- **City data:** [GeoNames](https://www.geonames.org/) `cities15000`, licensed
  [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
- **Duas:** *Hisnul Muslim* by Sa'id ibn Ali ibn Wahf al-Qahtani; Arabic and English text via
  [hisnmuslim.com](https://www.hisnmuslim.com/), references from the
  [M-AI-C/hisnulmuslim](https://huggingface.co/datasets/M-AI-C/hisnulmuslim) dataset.
- **Fonts:** Amiri is bundled for offline reading under the [SIL Open Font License](assets/fonts/OFL.txt).

The Quran text, fonts, hadith collections, duas and city data keep their own terms; the MIT license below covers this
project's code.

## License

[MIT](LICENSE)
