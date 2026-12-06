# Prayer Times — Design

Date: 2026-12-06
Status: Draft, awaiting approval

## Intent

Al-Matn Hub today is a Quran and Hadith reader. We want it to also be the app a
user opens to check today's prayer times — the same job a dedicated athan app
does, but inside the app they already use for reading. The user picks (or the
app detects) their city, and the app shows today's five prayers, sunrise, and a
live countdown to the next prayer.

This is the first of two pieces of work. The second — polishing the list pages
(Bookmarks, Surah list) — is separate and gets its own design afterwards.

## Goals

- Show today's Fajr, Sunrise, Dhuhr, Asr, Maghrib, Isha for the selected
  location, highlighting the next prayer and marking past ones.
- Live countdown to the next prayer, on Home and on the Prayer Times page.
- Location can be set two ways, both in Settings:
  - **Auto-detect (GPS)**, with an on/off switch. When on, the app re-checks the
    location every time it is opened or brought back to the foreground, and
    switches city when the user has moved.
  - **Manual**: a searchable list of ~26,000 world cities.
- Times are shown in **the selected city's local time**, even when it differs
  from the phone's time zone.
- Works fully offline.

## Non-goals (this round)

- Athan audio, notifications, or alarms when the app is closed. (Explicitly
  ruled out by the user: "times in-app only".)
- Qibla direction, Hijri date, monthly timetable, per-prayer minute
  adjustments, jamaah times. All could come later; none are in scope.
- List-page UI polish (separate piece of work).

## Anti-goals (would make this a failure even if it "works")

- Needing internet to see times or pick a city.
- Asking for location permission at app launch before the user has chosen to
  use location.
- Silently wrong times — e.g. a manually chosen foreign city shown in the
  phone's clock, or GPS overwriting a city the user just picked by hand.

## Constraints

- Flutter, Riverpod 3 (hand-written `Notifier`/`AsyncNotifier` providers, no
  codegen in practice), go_router `ShellRoute`, `shared_preferences` for small
  settings — follow these existing patterns
  (see `quran_reader_notifier.dart`).
- Existing visual language: emerald `#007A33` primary, gold `#B8860B` accent,
  white rounded cards (radius 16–20), `ContinueReadingBanner` style for hero
  cards, Amiri for Arabic labels.
- App already bundles ~65 MB of Hadith JSON; +1.5 MB of city data is acceptable.

## Approaches considered

**Prayer-time source**

- *Offline calculation with `adhan_dart` (chosen).* MIT, well-maintained,
  all standard methods, Hanafi/Shafi'i Asr, high-latitude rules.
- *Online API (e.g. Aladhan).* Rejected: needs internet, breaks the app's
  offline character.

**City data** — user chose **A**.

- **A. GeoNames `cities15000` (~26k cities, pop > 15k), bundled (~1.5 MB).**
  Chosen: the user's own town is almost always present; size is small next to
  the Hadith assets. Loaded lazily, not at startup.
- B. GeoNames `cities100000` (~4.5k cities, ~300 KB). Rejected: small towns
  missing; "all cities" was the ask.
- C. Download the list on first use. Rejected: picker would fail offline on
  first use.

**Location input** — user chose **both GPS and manual, with an on/off switch
for GPS**.

## Decided behaviour

### Location

- Settings has a **"Detect my location automatically"** switch and a
  **"Choose city"** row that opens the searchable list.
- **Auto-detect ON:** on app open and on resume from background, get the
  device position. Prayer times are calculated from the **exact GPS
  coordinates** (accurate in small towns); the **nearest bundled city** gives
  the display name and time zone. If the nearest city changed since last
  time, show a brief message: "Location updated to <City>".
- **Auto-detect OFF:** GPS is never used; the stored city stays.
- **Picking a city manually turns auto-detect OFF**, so GPS doesn't overwrite
  the user's choice on next open.
- **First run:** until a location is set, the Home prayer card reads
  "Set your location for prayer times". Tapping it offers
  "Use my location" / "Choose city". Permission is requested only after the
  user taps "Use my location". If permission is denied, fall back to the city
  list.
- Displayed as "City, Country" (e.g. "Lahore, Pakistan").

### Times

- Calculated by `adhan_dart` for today in the location's time zone, rolling
  over at the city's local midnight.
- After Isha, "next prayer" is tomorrow's Fajr.
- Displayed in the city's local time. When the city's UTC offset differs from
  the phone's, show a small label such as "Times in Dubai time (GMT+4)".
- Countdown is an absolute duration, so it is correct regardless of time zone.

### Settings

- **Calculation method:** defaults from the location's country (table below);
  user can override from a list of all `adhan_dart` methods. Once overridden,
  it stays fixed even if the city changes; a "Use recommended for country"
  option returns to automatic.
- **Asr:** Shafi'i/Maliki/Hanbali (standard) or Hanafi. Default: Hanafi for
  Pakistan, India, Bangladesh, Afghanistan, Turkey; standard elsewhere. User
  can override, same rule as the method.

Country → method default (others fall back to Muslim World League):

| Countries | Method |
|---|---|
| PK, IN, BD, AF | Karachi |
| SA, YE | Umm al-Qura |
| AE | Dubai |
| QA | Qatar |
| KW | Kuwait |
| EG, SD, LY, SY, LB, IQ, JO, PS | Egyptian |
| TR | Turkey |
| IR | Tehran |
| SG, MY, ID, BN | Singapore |
| US, CA | North America (ISNA) |
| All others | Muslim World League |

### Screens and navigation

```
Home
┌─────────────────────────────┐
│ Next: Asr  3:42 PM          │   ← new card at top, ContinueReadingBanner style
│ in 1h 12m        Lahore ›   │      tap → Prayer Times page
└─────────────────────────────┘
  Continue Quran …
  (gear icon in Home app bar → Settings)

Prayer Times page  (/prayer-times)
  Lahore, Pakistan  ›            ← tap → Settings
  Saturday, 6 December
  Fajr      5:31  ✓
  Sunrise   6:58
  Dhuhr    12:10  ✓
  Asr       3:42  ◀ next · in 1h 12m
  Maghrib   5:21
  Isha      6:48
  Karachi method · Hanafi Asr

Settings  (/settings)
  Prayer times
    Detect my location automatically   [switch]
    Choose city                         Lahore, Pakistan ›
    Calculation method                  Karachi (recommended) ›
    Asr method                          Hanafi ›
  About
    City data © GeoNames (CC BY 4.0)
```

- No new bottom-nav tab; both new routes live inside the existing
  `ShellRoute` and leave the nav highlighting Home.
- The `ic_settings.png` asset (already present, unused) is the gear icon.

## Data and dependencies

- New packages: `adhan_dart`, `timezone`, `geolocator`.
- City asset: preprocess GeoNames `cities15000.txt` + `countryInfo.txt` into a
  compact file under `assets/geo/` with, per city: name, ASCII name, country
  code, latitude, longitude, IANA time zone, population. Plus a country-code →
  country-name map. The preprocessing script is committed (e.g.
  `tool/build_cities.dart`) so the asset can be regenerated.
- GeoNames licence is CC BY 4.0 → attribution line in Settings → About.
- Permissions: Android `ACCESS_COARSE_LOCATION` only (city-level accuracy is
  enough); iOS `NSLocationWhenInUseUsageDescription`.
- Persisted in `shared_preferences` (keys added to `AppConstants`): auto-detect
  flag, current location (name, country, lat, lng, tz), method + whether
  overridden, Asr + whether overridden.

## Code layout

Following existing feature folders:

- `lib/features/prayer_times/` — `data/` (city repository, asset loader),
  `domain/` (prayer-time calculation, method defaults, providers),
  `presentation/` (Prayer Times page, Home card, city picker).
- `lib/features/settings/presentation/` — Settings screen.

## Testing

Unit tests (no device needed):

- Country → method and Asr defaults.
- Next-prayer selection, including after Isha (→ tomorrow's Fajr) and across
  the city's midnight.
- Times in a foreign city's time zone vs the device's.
- Nearest-city lookup and search ranking.
- Manual pick turns auto-detect off; override survives city change.

## Calls made without asking (check these)

- **Sunrise is shown but is never "next prayer".** After Fajr, the countdown
  points to Dhuhr.
- **The time format follows the phone's 12h/24h setting.**
- **If GPS fails or times out while auto-detect is on,** keep the last
  location quietly. **If permission is later revoked,** turn the switch off and
  show "Location access is off — choose a city or allow location".
- **While auto-detect is still finding the location,** show the last known
  times. Don't show a spinner on Home.
- **The city picker has a "Use my current location" row at the top.** Tapping
  it turns auto-detect on.
- **Countdown is shown as "in 1h 12m".** Under one minute it shows "in 45s".
  It updates every second.
- **The settings entry is a gear icon on Home, not a fifth tab.**
- **Coarse location permission only.**

## Left to the builder

- Exact asset format (TSV, compact JSON, gzip) and whether search/nearest-city
  runs in an isolate — whichever keeps the picker responsive.
- Search ranking details (prefix matches first, then by population is the
  suggested baseline; accent-insensitive via ASCII name).
- High-latitude rule (use `adhan_dart`'s recommended rule for the location).
- GPS timeout and fallback to last-known position.
- Exact visual styling within the existing design language.
