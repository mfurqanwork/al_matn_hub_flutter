# Prayer Times Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Show today's prayer times, with a live countdown to the next prayer, for a city that is either detected by GPS (with an on/off switch) or picked from a bundled list of about 26,000 cities. Times are shown in the city's own local time.

**Architecture:** This is a new feature folder, `lib/features/prayer_times/`, using the existing patterns: hand-written Riverpod `Notifier`/`AsyncNotifier` providers, `shared_preferences` for settings, and go_router routes inside the existing `ShellRoute`.
- **Prayer times:** calculated offline by `adhan_dart` and converted to the city's IANA time zone with `timezone`.
- **GPS:** `geolocator` sits behind a small `LocationService` interface so tests can replace it with a fake.
- **City data:** a TSV asset built from GeoNames by a committed script.

**Tech Stack:** Flutter (Dart ^3.11), flutter_riverpod 3, go_router 17, shared_preferences, adhan_dart ^2.0.2, timezone, geolocator.

**Spec:** `docs/superpowers/specs/2026-12-06-prayer-times-design.md`

## Global Constraints

- Fully offline. No network calls at runtime.
- Location permission: Android `ACCESS_COARSE_LOCATION` only; iOS `NSLocationWhenInUseUsageDescription`.
- Never request location permission at app launch. Ask only after the user taps "Use my location", turns the auto-detect switch on, or taps "Use my current location".
- Picking a city manually sets auto-detect OFF.
- Times are displayed in the **city's** time zone. The countdown is an absolute duration.
- Sunrise is shown but is never "next prayer" and never ticked as past.
- Time format follows the phone's 12h/24h setting (`TimeOfDay.format(context)`).
- Countdown copy: `in 1h 12m`, `in 12m`, `in 45s`. It updates every second.
- Messages (exact copy): `Location updated to <City>` · `Location access is off — choose a city or allow location` · `Couldn't get your location` · `Set your location for prayer times`.
- Attribution in Settings → About: `City data © GeoNames (CC BY 4.0)`.
- Country → method defaults (anything else is Muslim World League):
  - PK, IN, BD, AF: Karachi
  - SA, YE: Umm al-Qura
  - AE: Dubai
  - QA: Qatar
  - KW: Kuwait
  - EG, SD, LY, SY, LB, IQ, JO, PS: Egyptian
  - TR: Turkey
  - IR: Tehran
  - SG, MY, ID, BN: Singapore
  - US, CA: North America (ISNA)
- Asr default: Hanafi for PK, IN, BD, AF, TR. Standard everywhere else.
- If the user overrides the method or Asr, the override survives city changes. "Recommended for <Country>" clears it.
- Follow existing code style: no codegen providers, and keys go in `AppConstants`.

## Review Focus

These are inputs the spec doesn't mention that are likely to break things for real users. Each has a pinned test in the task named.

1. **The city's day and the phone's day differ.** If the phone is in Pakistan at 23:30 and the city is Dubai, "today" must be Dubai's date. → Task 2 test `uses the city's local date, not the device's`.
2. **Between midnight and Fajr, and after Isha.** Before Fajr, the next prayer is today's Fajr. After Isha, it is tomorrow's Fajr. → Task 2 tests.
3. **High or polar latitude** (Tromsø in June). Calculation must not throw, and times must stay in order. → Task 2 test `polar summer does not throw`.
4. **Accents and case in search.** `sao paulo` should find São Paulo, and `LAHORE` should find Lahore. → Task 3 test.
5. **A GeoNames time zone missing from the `timezone` database.** The build script skips such cities and prints how many it skipped. Corrupt saved location JSON is treated as no location. → Task 1 script, Task 4 test.

---

### Task 1: Dependencies, platform permissions, city asset

**Files:**
- Modify: `pubspec.yaml` (deps + `assets/geo/` asset folder)
- Modify: `android/app/src/main/AndroidManifest.xml` (add `<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>`)
- Modify: `ios/Runner/Info.plist` (`NSLocationWhenInUseUsageDescription` = `Al-Matn Hub uses your location to show prayer times for your city.`)
- Create: `tool/build_cities.dart`
- Create: `assets/geo/cities.tsv`, `assets/geo/countries.tsv` (generated)
- Modify: `lib/main.dart` (call `initializeTimeZones()` from `package:timezone/data/latest_all.dart` before `runApp`)

**Interfaces:**
- Produces `assets/geo/cities.tsv`: one city per line, with tab-separated fields `name, asciiName, countryCode, latitude, longitude, timezone, population`. No header. Sorted by population, descending.
- Produces `assets/geo/countries.tsv`: `countryCode \t countryName`.

- [ ] **Step 1:** Run `flutter pub add adhan_dart:^2.0.2 timezone geolocator`. Expected: resolves without conflicts.
- [ ] **Step 2:** Download `https://download.geonames.org/export/dump/cities15000.zip` (3.4 MB) and `countryInfo.txt` (32 KB) into a fresh scratch directory, outside the repo, then unzip. *(Needs the user's OK. It is asked at plan handoff.)*
- [ ] **Step 3:** Write `tool/build_cities.dart`. Usage: `dart run tool/build_cities.dart <cities15000.txt> <countryInfo.txt>`.
  - Columns in GeoNames: 1 = name, 2 = asciiname, 4 = lat, 5 = lng, 8 = country code, 14 = population, 17 = timezone.
  - `countryInfo.txt`: skip `#` lines; column 0 = ISO code, column 4 = name.
  - Initialise `latest_all` and skip any city whose timezone `tz.getLocation` throws on. Print `kept N, skipped M (unknown tz)`.
  - Write both TSVs.
- [ ] **Step 4:** Run the script. Expected: `kept ~26,000`, a small `skipped` count, and `cities.tsv` under 2 MB.
- [ ] **Step 5:** Run `flutter analyze`. Expected: no new issues.
- [ ] **Step 6:** Commit with message `feat(prayer): add deps, location permission, GeoNames city asset`.

### Task 2: Prayer methods and day schedule (pure domain)

**Files:**
- Create: `lib/features/prayer_times/domain/prayer_location.dart`
- Create: `lib/features/prayer_times/domain/prayer_method.dart`
- Create: `lib/features/prayer_times/domain/prayer_schedule.dart`
- Test: `test/features/prayer_times/prayer_schedule_test.dart`

**Interfaces (Produces):**
```dart
class PrayerLocation {           // immutable, ==/hashCode
  const PrayerLocation({required String name, required String countryCode,
    required String countryName, required double latitude,
    required double longitude, required String timezone, required bool fromGps});
  String get label;              // '$name, $countryName'
  Map<String, Object?> toJson(); static PrayerLocation fromJson(Map<String, Object?> j);
}
enum PrayerMethod { muslimWorldLeague, egyptian, karachi, ummAlQura, dubai, qatar,
  kuwait, moonsightingCommittee, northAmerica, singapore, turkiye, tehran, algerian,
  france, gulfRegion, indonesian, jafari, jordan, morocco, portugal, russia, tunisia;
  String get label;              // e.g. 'Karachi', 'Umm al-Qura', 'North America (ISNA)', 'Turkey'
  CalculationParameters parameters(); }   // the matching CalculationMethodParameters factory
enum AsrMadhab { standard, hanafi; String get label; } // "Shafi'i, Maliki, Hanbali" / 'Hanafi'
PrayerMethod recommendedMethodFor(String countryCode);
AsrMadhab recommendedAsrFor(String countryCode);

enum PrayerSlot { fajr, sunrise, dhuhr, asr, maghrib, isha; bool get isPrayer; String get label; }
class PrayerDay { final DateTime date; final Map<PrayerSlot, tz.TZDateTime> times; }
class NextPrayer { final PrayerSlot slot; final tz.TZDateTime time; final Duration remaining; }
PrayerDay computePrayerDay({required PrayerLocation location, required PrayerMethod method,
  required AsrMadhab asr, required DateTime now});
NextPrayer computeNextPrayer({required PrayerLocation location, required PrayerMethod method,
  required AsrMadhab asr, required DateTime now});
String formatCountdown(Duration d);
String? timezoneNote(PrayerLocation location, DateTime now); // null when city offset == now.toLocal().timeZoneOffset
```
- How `computePrayerDay` works:
  - Take the city-local date: `tz.TZDateTime.from(now, tz.getLocation(location.timezone))`.
  - Build `PrayerTimes(coordinates:, date: that local date, calculationParameters:, precision: false)`.
  - Set the parameters: `madhab`, `highLatitudeRule = HighLatitudeRule.recommended(coords)`, `polarCircleResolution = PolarCircleResolution.aqrabYaum`.
  - Convert each time with `tz.TZDateTime.from(utc, location)`.
- `computeNextPrayer`: the first prayer slot (not Sunrise) whose time is after `now`. If there is none, use tomorrow's Fajr.
- `timezoneNote` returns text like `Times in Dubai time (GMT+4)`, or `GMT+5:30` for half-hour offsets.

- [ ] **Step 1: Write failing tests.** Run `setUpAll(initializeTimeZones)`. Fixtures:
  - `lahore = PrayerLocation(name:'Lahore', countryCode:'PK', countryName:'Pakistan', latitude:31.5497, longitude:74.3436, timezone:'Asia/Karachi', fromGps:false)`
  - `dubai = PrayerLocation(name:'Dubai', countryCode:'AE', countryName:'United Arab Emirates', latitude:25.0772, longitude:55.3093, timezone:'Asia/Dubai', fromGps:false)`
  - `tromso = PrayerLocation(name:'Tromsø', countryCode:'NO', countryName:'Norway', latitude:69.6496, longitude:18.9560, timezone:'Europe/Oslo', fromGps:false)`

  Tests:
  - `recommended defaults`:
    - `recommendedMethodFor('PK') == karachi`, `('SA') == ummAlQura`, `('AE') == dubai`, `('EG') == egyptian`, `('TR') == turkiye`, `('US') == northAmerica`, `('MY') == singapore`, `('GB') == muslimWorldLeague`.
    - `recommendedAsrFor('PK') == hanafi`, `('TR') == hanafi`, `('SA') == standard`.
  - `times are ordered`: for Lahore on `DateTime.utc(2026,12,6,6)`, Fajr < Sunrise < Dhuhr < Asr < Maghrib < Isha.
  - `times are in the city's zone`: every Dubai time has `timeZoneOffset == Duration(hours:4)`, and `location.name == 'Asia/Dubai'`.
  - `Lahore dhuhr is near noon`: local hour of Dhuhr is 11 or 12.
  - `hanafi asr is later than standard`.
  - `uses the city's local date, not the device's`: with `now = DateTime.utc(2026,12,6,19,30)` (00:30 on Dec 7 in Karachi, 23:30 on Dec 6 in Dubai), Dubai's `PrayerDay.date` is Dec 6 and Lahore's is Dec 7.
  - `next prayer before fajr is today's fajr`: Lahore at 03:00 local gives slot fajr on the same local date.
  - `next prayer after isha is tomorrow's fajr`: Lahore at 23:00 local gives slot fajr with date +1 and `remaining > Duration.zero`.
  - `sunrise is never next`: at 1 minute after Fajr, the next slot is Dhuhr.
  - `polar summer does not throw`: Tromsø at `DateTime.utc(2026,6,21,12)` returns 6 times and Dhuhr < Maghrib.
  - `formatCountdown`:
    - `(Duration(hours:1, minutes:12, seconds:5)) == 'in 1h 12m'`
    - `(Duration(minutes:12, seconds:59)) == 'in 12m'`
    - `(Duration(seconds:45)) == 'in 45s'`
    - `(Duration(hours:2)) == 'in 2h 0m'`
  - `timezoneNote`: Dubai returns a string containing `Dubai` and `GMT+4`. A location whose zone equals the test machine's local zone returns null. Build that location from `DateTime.now().timeZoneName` by mapping it to `UTC` when the machine is UTC; otherwise only assert the Dubai case.
  - `PrayerLocation json round-trips`.
- [ ] **Step 2:** Run `flutter test test/features/prayer_times/prayer_schedule_test.dart`. Expected: FAIL, because the symbols are undefined.
- [ ] **Step 3:** Implement the three files to the interfaces above.
- [ ] **Step 4:** Run the same test. Expected: all PASS.
- [ ] **Step 5:** Commit with message `feat(prayer): prayer methods, day schedule, next prayer`.

### Task 3: City repository (search and nearest)

**Files:**
- Create: `lib/features/prayer_times/data/city_repository.dart`
- Test: `test/features/prayer_times/city_repository_test.dart`

**Interfaces:**
- Consumes: `PrayerLocation` (Task 2), the asset format (Task 1).
- Produces:
```dart
class City { final String name, asciiName, countryCode, timezone;
  final double latitude, longitude; final int population; }
class CityRepository {
  CityRepository(List<City> cities, Map<String, String> countryNames);
  static CityRepository parse(String citiesTsv, String countriesTsv);
  List<City> search(String query, {int limit = 50});
  City nearest(double latitude, double longitude);
  String countryName(String countryCode);          // falls back to the code
  PrayerLocation toLocation(City city, {double? latitude, double? longitude, bool fromGps = false});
}
final cityRepositoryProvider = FutureProvider<CityRepository>(...); // rootBundle.loadString both assets, parse via compute()
```
- **Search:** compare case-insensitively against both `name` and `asciiName`. Ranking:
  - exact matches first, then prefix matches, then contains;
  - within a tier, by population, highest first;
  - an empty query returns the top `limit` cities by population.
- **Nearest:** a linear haversine scan.
- **`toLocation`:** uses the GPS coordinates when given, otherwise the city's own.

- [ ] **Step 1: Write failing tests.** Build the fixture TSV inline with 5 cities: São Paulo/Sao Paulo/BR, Lahore/PK, Lahore Cantonment/PK (smaller population), Dubai/AE, Karachi/PK. Countries: BR→Brazil, PK→Pakistan, AE→United Arab Emirates.
  - `search('sao paulo').first.name == 'São Paulo'`
  - `search('LAHORE').map(name) == ['Lahore','Lahore Cantonment']` (exact match first, then prefix)
  - `search('').length == 5`, ordered by population
  - `nearest(31.52, 74.35).name == 'Lahore'`
  - `nearest(25.2, 55.27).name == 'Dubai'`
  - `toLocation(lahore, latitude: 31.6, longitude: 74.4, fromGps: true)` keeps lat 31.6, `label == 'Lahore, Pakistan'`, `fromGps == true`
  - `countryName('XX') == 'XX'`
- [ ] **Step 2:** Run `flutter test test/features/prayer_times/city_repository_test.dart`. Expected: FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run the test. Expected: PASS. Also add one test that `parse(File('assets/geo/cities.tsv').readAsStringSync(), …)` yields more than 20,000 cities and that `search('Lahore').first.countryCode == 'PK'`.
- [ ] **Step 5:** Commit with message `feat(prayer): city repository with search and nearest`.

### Task 4: Prayer settings state (persisted)

**Files:**
- Modify: `lib/core/constants/app_constants.dart`. Add `prefPrayerAutoDetect = 'prayer_auto_detect'`, `prefPrayerLocation = 'prayer_location'`, `prefPrayerMethod = 'prayer_method'`, `prefPrayerAsr = 'prayer_asr'`.
- Create: `lib/features/prayer_times/domain/prayer_settings.dart`
- Test: `test/features/prayer_times/prayer_settings_test.dart`

**Interfaces:**
- Consumes: `PrayerLocation`, `PrayerMethod`, `AsrMadhab`, `recommended*For` (Task 2).
- Produces:
```dart
class PrayerSettings {
  const PrayerSettings({this.location, this.autoDetect = false, this.methodOverride, this.asrOverride});
  final PrayerLocation? location; final bool autoDetect;
  final PrayerMethod? methodOverride; final AsrMadhab? asrOverride;
  PrayerMethod get method;   // override ?? recommendedMethodFor(location?.countryCode ?? '')
  AsrMadhab get asr;         // override ?? recommendedAsrFor(...)
  bool get methodIsRecommended; bool get asrIsRecommended;
}
class PrayerSettingsNotifier extends AsyncNotifier<PrayerSettings> {
  Future<void> chooseCity(PrayerLocation location);      // sets location, autoDetect = false
  Future<void> applyDetected(PrayerLocation location);   // sets location, autoDetect = true
  Future<void> setAutoDetect(bool value);
  Future<void> setMethod(PrayerMethod? method);          // null = recommended
  Future<void> setAsr(AsrMadhab? asr);                   // null = recommended
}
final prayerSettingsProvider = AsyncNotifierProvider<PrayerSettingsNotifier, PrayerSettings>(PrayerSettingsNotifier.new);
```
- Persistence: enums are stored by `.name`. Location is stored as JSON. Invalid stored JSON or names are read as absent.

- [ ] **Step 1: Write failing tests.** Use `SharedPreferences.setMockInitialValues({})` and a fresh `ProviderContainer` per test.
  - `defaults`: location null, autoDetect false, method muslimWorldLeague.
  - `chooseCity turns auto-detect off`: `setAutoDetect(true)`, then `chooseCity(lahore)`, gives autoDetect false and method karachi.
  - `applyDetected turns auto-detect on`.
  - `override survives city change`: `setMethod(egyptian)`, then `chooseCity(dubai)`, gives method egyptian and `methodIsRecommended == false`.
  - `setMethod(null)` returns to recommended (dubai).
  - `persists across containers`: write, then a new container reads the same values.
  - `corrupt saved location is ignored`: mock `{'prayer_location': '{oops'}` gives location null with no throw.
- [ ] **Step 2:** Run the test. Expected: FAIL.
- [ ] **Step 3:** Implement, following the `QuranReaderNotifier` pattern (prefs loaded in `build`, writes through `_prefs?`).
- [ ] **Step 4:** Run the test. Expected: PASS.
- [ ] **Step 5:** Commit with message `feat(prayer): persisted prayer settings`.

### Task 5: Location service and sync

**Files:**
- Create: `lib/features/prayer_times/data/location_service.dart`
- Create: `lib/features/prayer_times/domain/location_sync.dart`
- Test: `test/features/prayer_times/location_sync_test.dart`

**Interfaces:**
- Consumes: `cityRepositoryProvider` (Task 3), `prayerSettingsProvider` (Task 4).
- Produces:
```dart
sealed class LocationResult {}
final class LocationFound extends LocationResult { LocationFound(this.latitude, this.longitude); final double latitude, longitude; }
final class LocationDenied extends LocationResult {}       // denied or deniedForever
final class LocationUnavailable extends LocationResult {}  // services off, timeout, error
abstract interface class LocationService { Future<LocationResult> locate({required bool requestPermission}); }
class GeolocatorLocationService implements LocationService { ... }
final locationServiceProvider = Provider<LocationService>((ref) => GeolocatorLocationService());

sealed class LocationSyncOutcome {}
final class SyncSkipped extends LocationSyncOutcome {}
final class SyncUnchanged extends LocationSyncOutcome {}
final class SyncUpdated extends LocationSyncOutcome { SyncUpdated(this.cityName); final String cityName; }
final class SyncTurnedOff extends LocationSyncOutcome {}
final class SyncFailed extends LocationSyncOutcome {}
class LocationSync { LocationSync(this.ref); final Ref ref;
  Future<LocationSyncOutcome> sync({required bool userInitiated}); }
final locationSyncProvider = Provider<LocationSync>((ref) => LocationSync(ref));
String? syncMessage(LocationSyncOutcome outcome, {required bool userInitiated});
```
- **`GeolocatorLocationService`:**
  - Checks `isLocationServiceEnabled`, then `checkPermission`.
  - Calls `requestPermission` only when `requestPermission` is true.
  - Then calls `getCurrentPosition(locationSettings: LocationSettings(accuracy: LocationAccuracy.low, timeLimit: Duration(seconds: 10)))`.
  - On timeout or error, falls back to `getLastKnownPosition()`. If that is null too, returns `LocationUnavailable`.
- **`sync` rules:**
  - Not `userInitiated` and auto-detect is off → `SyncSkipped`. Nothing is called.
  - `LocationFound` → `applyDetected(repo.toLocation(nearest, latitude, longitude, fromGps: true))`. Return `SyncUnchanged` if the previous location was GPS with the same name. Otherwise return `SyncUpdated(label)`.
  - `LocationDenied` → `setAutoDetect(false)`, then `SyncTurnedOff`.
  - `LocationUnavailable` → `SyncFailed`. Settings stay unchanged.
- **`syncMessage`:**
  - `SyncUpdated` → `Location updated to <City>`
  - `SyncTurnedOff` → `Location access is off — choose a city or allow location`
  - `SyncFailed` → `Couldn't get your location` when `userInitiated`, else null
  - anything else → null

- [ ] **Step 1: Write failing tests.** Use a `FakeLocationService` that records `requestPermission`, with the fixture repository from Task 3 overriding `cityRepositoryProvider`.
  - `skipped when off and not user initiated`: the fake is never called.
  - `launch sync never requests permission`: `sync(userInitiated:false)` with autoDetect on, so `requestPermission == false`.
  - `found updates city and turns auto-detect on`.
  - `same city again is unchanged`.
  - `denied turns auto-detect off`: gives `SyncTurnedOff` with autoDetect false.
  - `unavailable keeps last location quietly`: gives `SyncFailed`, the location is unchanged, and `syncMessage(..., userInitiated:false) == null`.
- [ ] **Step 2:** Run the test. Expected: FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run the test. Expected: PASS.
- [ ] **Step 5:** Commit with message `feat(prayer): location service and auto-detect sync`.

### Task 6: Live providers, shell wiring, routes

**Files:**
- Create: `lib/features/prayer_times/domain/prayer_providers.dart`
- Modify: `lib/features/quran/presentation/screens/main_screen.dart`:
  - becomes a `ConsumerStatefulWidget`;
  - runs `sync(userInitiated:false)` in `initState` (post-frame) and on `AppLifecycleListener(onResume:)`;
  - shows `syncMessage` in a `SnackBar` through `ScaffoldMessenger`.
- Modify: `lib/core/router.dart`. Add `GoRoute('/prayer-times')` and `GoRoute('/settings', routes: [GoRoute('city')])` inside the `ShellRoute`. Screens are placeholders until Tasks 9–11.
- Test: `test/features/prayer_times/prayer_providers_test.dart`

**Interfaces:**
- Produces:
```dart
final clockProvider = StreamProvider<DateTime>((ref) => Stream.periodic(const Duration(seconds: 1), (_) => DateTime.now()));
final nowProvider = Provider<DateTime>((ref) => ref.watch(clockProvider).value ?? DateTime.now());
final todayPrayersProvider = Provider<PrayerDay?>(...);  // null while settings loading or location null
final nextPrayerProvider = Provider<NextPrayer?>(...);
```
- [ ] **Step 1: Write failing test.** Override `nowProvider` with a fixed time and `prayerSettingsProvider` with Lahore.
  - `nextPrayerProvider` returns the slot computed by `computeNextPrayer` for the same inputs.
  - With no location, both providers are null.
- [ ] **Step 2:** Run the test. Expected: FAIL. Then implement it and run again: PASS.
- [ ] **Step 3:** Wire `MainScreen` and the routes. Run `flutter analyze`: no new issues. Run `flutter test`: all pass.
- [ ] **Step 4:** Commit with message `feat(prayer): live providers, launch/resume location sync, routes`.

---

UI tasks follow. Checklists were read from the code on 2026-12-06.
- **Bound:** the one app (`lib/`).
- **Kind:** "screen", the project's word: `features/*/presentation/screens/`, menu/list screens with the logo title bar.
- **Members:** 5 of 9 candidates: home, quran_menu, bookmarks, hadith_picker, hadith_chapters.
- **Left out:**
  - `main_screen` is the shell wrapper;
  - `splash` has no app bar or content of this kind;
  - the two reader screens are full-screen readers, a different kind.
- **Theme:** `ThemeData` in `lib/main.dart`.
  - `colorScheme.primary` = `#007A33`; `secondary` = `#B8860B`; scaffold background `grey.shade50`.
  - Spacing base 4: the values written are 4, 8, 12, 16, 20, 24, 32.

### Task 7: Calibrate the UI check

- [ ] Copy `lib/features/hadith/presentation/screens/hadith_chapters_screen.dart` into a temporary worktree outside the checkout. Change the title so it no longer uses `fontFamily: 'Amiri'`.
- [ ] Hand the copy to a separate agent using `ui-consistency:verifying` with the Task 9 checklist. Tell it only that "the copy differs somewhere".
- [ ] If the agent doesn't report the title font, stop and say the check is blind for it. Once it passes, record here which kind was calibrated (screen) and what the plant tested (title type bundle), then delete the worktree.

### Task 8: Shared settings row (accepted: "Shared, all three pages", 2026-12-06)

- [ ] Create `lib/core/widgets/settings_tile.dart` before Task 11, and switch `quran_menu_screen.dart` and `hadith_picker_screen.dart` to it (same look, no visual change):
  - `SettingsTile({required IconData icon, required String title, String? value, Widget? trailing, VoidCallback? onTap})`.
  - Its look is the row pasted in `quran_menu_screen.dart:55-91` and `hadith_picker_screen.dart:118-155`: white `Container`, radius 16, `Border.all(Colors.grey.shade100)`, horizontal padding 16, `Icon` size 20 `grey.shade600`, gap 12, title 14 / w500 / `grey.shade800`.
  - `trailing` carries the existing `Switch.adaptive`; `value` shows grey 14 text before a chevron when `onTap` is set.
  - Verify: `flutter analyze` clean; existing tests pass. Commit with message `refactor: extract SettingsTile from Quran and Hadith screens`.

### Task 9: Prayer Times screen

- [ ] Write `lib/features/prayer_times/presentation/screens/prayer_times_screen.dart`, following `lib/features/hadith/presentation/screens/hadith_chapters_screen.dart`, against this checklist:

  Checklist: Prayer Times screen against "screen" (decided by the folder and its logo title bar). Reference is `hadith_chapters`, chosen as the nearest sub-page with a close action (level 7). 5 members of 9 candidates in `lib/`, read 2026-12-06.
  - [ ] **App bar title:** `Row(min)`: `logo.png` 28×28, `SizedBox(8)`, `Text` `titleLarge` + `fontFamily: 'Amiri'` + bold, text `Prayer Times`. Majority: 4 of 5 across 4 files; home writes 32 and no Amiri. Search: `assets/icons/logo.png|fontFamily: 'Amiri'` over the 5 member files.
  - [ ] **App bar layout:** `centerTitle: false`, `automaticallyImplyLeading: false`, `titleSpacing: 20`. Majority: 3 of 5 across 3 files; quran_menu sets only `centerTitle`.
  - [ ] **App bar colours:** `backgroundColor: Colors.white`, `foregroundColor: Color(0xFF1A1A1A)`, `elevation: 0`. No convention: 2 set them, 3 inherit the theme's white60. Settled by the reference.
  - [ ] **Close action:** `IconButton(Icons.close, color: Colors.black, size: 24)` then `SizedBox(width: 8)` in `actions`; tap does `context.pop()`. Reference's way: 1 of 1 sub-page in the family; both reader screens also close with `Icons.close`.
  - [ ] **Scaffold background:** not set. It inherits `grey.shade50` from the theme. Only 2 of 5 set it, to the same value.
  - [ ] **Content padding:** horizontal 20. Majority, 3 of 5 (home, quran_menu, hadith_picker); bookmarks and hadith_chapters write `EdgeInsets.all(16)`.
  - [ ] **Location header** (`label` + full date via `MaterialLocalizations.formatFullDate`):
    - Tapping it does `context.push('/settings')`.
    - `timezoneNote` is shown under it when non-null, in `grey.shade600` at 12.
  - [ ] **Prayer rows:**
    - One white `Container` per slot: radius 16, `Border.all(Colors.grey.shade100)`, padding 16 × 12, 8 between rows. This matches the settings-like rows, 2 of 2.
    - Name on the left, time via `TimeOfDay.fromDateTime(t).format(context)` on the right.
    - Past prayers show `Icons.check_rounded` in `theme.colorScheme.primary`. Sunrise never shows it.
    - The next prayer's row has border and text in `theme.colorScheme.primary`, plus `· in 1h 12m` from `formatCountdown`.
  - [ ] **Footer line:** `<method label> method · <asr label> Asr` in `grey.shade600` at 12.
  - [ ] **Empty state** (no location): centred `Set your location for prayer times`, plus a `FilledButton` `Choose city` that does `context.push('/settings/city')`.
  - [ ] **Colour through the theme:** use `theme.colorScheme.primary`, not the literal `0xFF007A33`. The family hand-writes the literal in 9 files and uses the theme in 1; a literal that has a theme equivalent goes through the theme.
  - [ ] **Not copied from hadith_chapters:** its `bookTitles` map, its radius-12 chapter cards, its bare `Text('No chapters found.')`.

  Must not be copied from the reference: its `bookTitles` map, its chapter-card layout, and its `Colors.grey.shade50` scaffold literal.
  Not in this task: nothing.
  1. Re-read the checklist before writing. Do not work from memory.
  2. Report the page ready for its check. Whoever dispatched this task sends it to the checker for "screen": the one agent with `ui-consistency:verifying` kept for every page of this kind, started at the first page, never the one that wrote it or the one calibrated. Fix what it reports.
  3. Report the status here: `done` once the check has passed, or `parked — <why>`.

### Task 10: Home prayer card, gear icon, first-run sheet

- [ ] Modify `lib/core/widgets/continue_reading_banner.dart` (additive, existing callers untouched):
  - `icon` becomes `String?`;
  - add `Widget? leading`;
  - `assert(icon != null || leading != null)`;
  - `leading` replaces the image inside the same white-20% circle.
- [ ] Create `lib/features/prayer_times/presentation/widgets/next_prayer_card.dart`:
  - Uses `ContinueReadingBanner` with `title: 'Next: <Prayer>  <time>'`, `subtitle: '<countdown> · <City>'` and `leading: Icon(Icons.mosque_rounded, color: Colors.white, size: 24)`.
  - Tap does `context.push('/prayer-times')`.
  - With no location: `title: 'Prayer Times'`, `subtitle: 'Set your location for prayer times'`. Tap opens the sheet.
- [ ] Create `lib/features/prayer_times/presentation/widgets/location_setup_sheet.dart` with `Future<void> showLocationSetupSheet(BuildContext context, WidgetRef ref)`. It is a `showModalBottomSheet` with two `ListTile`s:
  - `Use my location` runs `sync(userInitiated:true)`. On `SyncTurnedOff` or `SyncFailed`, it pushes `/settings/city`. It shows `syncMessage`.
  - `Choose city` pushes `/settings/city`.
- [ ] Modify `home_screen.dart`:
  - The card goes first in the Continue section, with `SizedBox(height: 12)` after it. That gap is the one between the two existing banners, 1 of 1.
  - AppBar `actions` gets `IconButton(icon: Image.asset('assets/icons/ic_settings.png', width: 24, height: 24), onPressed: () => context.push('/settings'))`, then `SizedBox(width: 8)`.

  Checklist: Home against "screen". Home is its own reference (level 3, the page being changed). Read 2026-12-06.
  - [ ] **Hero card:** the shared `ContinueReadingBanner`, not a new card. The shared piece is used by 3 of 5 members, 4 uses (`ContinueReadingBanner\(` over `lib/features`).
  - [ ] **Card order:** prayer card, then Continue Quran, then Continue Hadith, with gap 12 between cards. Gap 12 matches home's existing gap.
  - [ ] **Settings action:** asset icon from `assets/icons/` at 24, consistent with the family's asset icons over Material ones for app chrome (`ic_search.png` in quran_menu). Trailing `SizedBox(width: 8)` as in hadith_chapters.
  - [ ] **Bottom sheet:** no precedent in the family (0 of 5). Material `showModalBottomSheet` with `ListTile`s; leading icons in `theme.colorScheme.primary`.
  - [ ] **Not copied:** home's `_getBookTitle` helper and the `withOpacity` calls (use `withValues(alpha:)` in new code).

  Not in this task: nothing.
  1. Re-read the checklist before writing. Do not work from memory.
  2. Report the page ready for its check. Whoever dispatched this task sends it to the "screen" checker (same agent as Task 9). Fix what it reports.
  3. Report the status here: `done` or `parked — <why>`.

### Task 11: Settings screen, city picker, option pickers

- [ ] Write `lib/features/settings/presentation/screens/settings_screen.dart` (`/settings`) and `lib/features/prayer_times/presentation/screens/city_picker_screen.dart` (`/settings/city`).
  - **Settings sections** (section headers 14 / w700 / `grey.shade800`, 24 above, 8 below):
    - `Prayer times`:
      - `Detect my location automatically`: a switch. Turning it on runs `sync(userInitiated:true)` and shows `syncMessage`. Turning it off runs `setAutoDetect(false)`.
      - `Choose city`: value is `label` or `Not set`; opens `/settings/city`.
      - `Calculation method`: value is `<label>` plus ` (recommended)` when recommended; opens the picker.
      - `Asr method`: same pattern.
    - `About`: `City data © GeoNames (CC BY 4.0)`.
  - **Option pickers:** `showModalBottomSheet` with `RadioListTile`s.
    - First option: `Recommended for <Country> (<label>)` → `setMethod(null)` / `setAsr(null)`.
    - Then every `PrayerMethod` / `AsrMadhab`.
  - **City picker:**
    - Search field at the top.
    - First row: `Use my current location` with `Icons.my_location_rounded`. It runs `sync(userInitiated:true)`, pops on `SyncUpdated`/`SyncUnchanged`, and otherwise shows the message.
    - Then `search(query)` results as `ListTile(title: name, subtitle: countryName)`. Tapping one runs `chooseCity(repo.toLocation(city))` and pops.
    - While `cityRepositoryProvider` loads: a centred `CircularProgressIndicator(color: theme.colorScheme.primary)`.

  Checklist: Settings and City picker against "screen". Reference `hadith_chapters` (level 7, as in Task 9). 5 members of 9 candidates in `lib/`, read 2026-12-06.
  - [ ] **App bar:** title row as in Task 9 (logo 28, gap 8, Amiri `titleLarge` bold), text `Settings` / `Choose City`. Majority, 4 of 5.
  - [ ] **App bar layout and colours:** `centerTitle: false`, `automaticallyImplyLeading: false`, `titleSpacing: 20`, white / `0xFF1A1A1A` / elevation 0. Majority 3 of 5; colours from the reference.
  - [ ] **Close action:** `Icons.close` black 24, then `SizedBox(8)`, `context.pop()`. Reference's way.
  - [ ] **Content padding:** horizontal 20. Majority, 3 of 5 (home, quran_menu, hadith_picker); bookmarks and hadith_chapters write `EdgeInsets.all(16)`.
  - [ ] **Setting rows:** the shared `SettingsTile` if Task 8 is accepted. Otherwise, the row written as quran_menu and hadith_picker write it: white, radius 16, `grey.shade100` border, icon 20 `grey.shade600`, gap 12, title 14 / w500 / `grey.shade800`. 2 of 2 across 2 files. 8 between rows.
  - [ ] **Switch:** `Switch.adaptive`, active colour `theme.colorScheme.primary`. 2 of 2 use `Switch.adaptive`; the colour goes through the theme rather than the literal they write.
  - [ ] **Search field (city picker):** written as the surah search in `quran_menu_screen.dart:212-243`:
    - `filled: true`, `fillColor: Colors.grey.shade100`, radius 16, `BorderSide.none`;
    - prefix `ic_search.png` 24 with padding 14;
    - `contentPadding` 20 × 16;
    - outer padding 20 × 16;
    - hint `Search city...`.
    - The family has only this one search field, so this is the reference's own way and not a convention.
  - [ ] **Loading:** centred `CircularProgressIndicator`. 4 files use it; colour through the theme.
  - [ ] **Colour through the theme:** no `0xFF007A33` literal (as Task 9).
  - [ ] **Not copied from hadith_chapters:** the `bookTitles` map, chapter cards, and the `grey.shade50` scaffold literal.

  Not in this task: nothing.
  1. Re-read the checklist before writing. Do not work from memory.
  2. Report the page ready for its check. Whoever dispatched this task sends it to the "screen" checker. Fix what it reports.
  3. Report the status here: `done` or `parked — <why>`.

### Task 12: Final verification

- [ ] Run `flutter analyze`. Expected: no new issues compared with `main`.
- [ ] Run `flutter test`. Expected: all pass.
- [ ] Run the app on an Android emulator or device:
  1. First run shows `Set your location for prayer times`.
  2. `Choose city` → `Lahore` shows times, the countdown ticks, and auto-detect is off.
  3. Turning on auto-detect prompts for permission and shows `Location updated to …`.
  4. Choosing `Dubai` shows the time-zone note.
  5. Overriding the method survives a city change.
- [ ] **Close the plan:** report anything under the design's "calls made" that changed, plus any `## Decided` overrides.
