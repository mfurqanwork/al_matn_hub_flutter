# Notifications and Supplications Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ship v1.3.0 with (A) a general local-notification system that sends prayer alerts and adhkar reminders, with a
switch for each type in Settings, and (B) a Hisnul Muslim Supplications section with a daily Morning and Evening adhkar
reader.

**Architecture:**
- **Notifications:** pure Dart works out the next 7 days of alerts from the notification preferences and the prayer
  times. One reconcile function compares that list with the phone's pending notifications. Only one adapter file
  imports `flutter_local_notifications`.
- **Duas:** a `tool/` script converts the hisnmuslim.com API (plus references from Hugging Face) into a committed asset,
  `assets/duas/hisnul_muslim.json`. The app reads it offline through a repository and Riverpod providers. Morning and
  Evening progress is saved per prayer-bounded session in SharedPreferences.

**Tech Stack:**
- Flutter with Riverpod 3 and go_router 17;
- SharedPreferences;
- `flutter_local_notifications`, `flutter_timezone`, `timezone` (already present);
- `adhan_dart`, through the existing `computePrayerDays`.

**Spec:** `docs/superpowers/specs/2026-12-07-notifications-and-supplications-design.md`. Read it before any task: the
plan argues from it.

## Global Constraints

- Version `1.3.0+10300`. Released per `docs/RELEASING.md`.
- `flutter_local_notifications` may be imported **only** in `lib/features/notifications/data/fln_notification_gateway.dart`.
  Tests use `FakeNotificationGateway`.
- The pure planning code (`lib/features/notifications/domain/**`, `lib/features/duas/domain/**`) has no plugin imports,
  no IO and no `DateTime.now()`. `now` is always a parameter.
- Prayer alerts are absolute instants: schedule `PrayerDay.times[slot]` converted to UTC, never re-read as wall-clock in
  the device zone.
- Android: declare `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, `SCHEDULE_EXACT_ALARM`. **Never** `USE_EXACT_ALARM`.
  Default mode `inexactAllowWhileIdle`. Exact only when the Exact timing switch is on **and** `canScheduleExactNotifications()`
  is true.
- Window: 7 days, at most 50 pending including the keep-going notice.
- Adhkar reminders: Fajr + 20 min and Asr + 20 min.
- Never ask for notification permission at launch. Ask only when the user turns a switch on.
- No network call to show duas. The asset is generated offline and committed.
- Evening wording comes only from the book's own text (the overrides file). Nothing is written from memory.
- Colours go through `Theme.of(context).colorScheme` wherever the theme has the entry: `primary` is `#007A33`,
  `secondary` is `#B8860B`. Category colours are named constants in `lib/features/duas/presentation/dua_category_style.dart`.
- Arabic is set in `fontFamily: 'Amiri'`, in a right-to-left `Directionality`.
- Tests: `flutter test`. Analysis: `flutter analyze` with no new issues.
- Work on branch `feature/duas-notifications`. Commit after every task.

## Review Focus

1. **The city's time zone differs from the device's.** A Karachi city on a phone set to London must alert at Karachi's
   Dhuhr instant. Test `plans prayer alerts at the city instant when device zone differs` (Task 2).
2. **The city or method changes mid-day.** Stale alerts must be cancelled, with no duplicates. Test
   `sync cancels alerts for the old city and schedules the new` (Task 4).
3. **Permission revoked in system settings after it was granted.** Sync must not throw; Settings shows "Blocked in
   system settings" under Allow notifications. Tests `sync skips scheduling when permission is not granted` (Task 4)
   and `shows blocked note when permission revoked` (Task 6).
4. **The app stays open across Fajr.** The Morning session must roll over the next time the reader opens. Test
   `sessionKey rolls over at fajr while app stays open` (Task 9).
5. **A source dua with a missing or zero repeat count.** It is shipped with `repeat: 1`, and the counter never starts at
   0. Test `repeat missing or zero becomes 1` (Task 7).

## UI checklists (from ui-consistency:finding-patterns, read 2026-12-07)

The pages counted: the 13 screens under `lib/features/*/presentation/screens`, with `lib/core/widgets`. The theme is in
`lib/main.dart` (`ColorScheme.fromSeed`, primary `#007A33`, secondary `#B8860B`, surface `grey.shade50`). There is no
`DESIGN.md`. Spacing is on a base of 4 (4, 8, 12, 16, 20, 24 in use). Radii are 16 for tiles and fields, 20 for cards
and banners, and 24 for grid cards.

**Duas home (`/duas`) against tab root page** (it's a bottom-nav root, like Hadith, Quran and Bookmarks). From
`hadith_picker_screen.dart`, 4 members of 5 candidates (the Home root is excluded: it uses `TodayTitle`).
- [ ] app bar: the logo 28×28, then 8, then the title in `titleLarge` Amiri bold; `centerTitle: false`,
      `automaticallyImplyLeading: false`, `titleSpacing: 20`, white background, foreground `#1A1A1A`, elevation 0 —
      the shared shape, 7 of 7 `titleSpacing: 20` files (search `titleSpacing: 20`, `assets/icons/logo.png`).
- [ ] app bar actions: search, ★ and the -A/+A pair as `IconButton`s, then `SizedBox(width: 8)` — as Settings and the
      Hadith reader end their actions.
- [ ] grid: `GridView.builder`, horizontal padding 20, `crossAxisCount: 2`, spacing 16/16 — 2 of 2 grids (the Hadith
      picker and the Home Quick Actions).
- [ ] category card: a new piece, as asked (the screenshot); `InkWell` with radius 24 to match the Hadith `_BookCard`.
      A coloured fill from `dua_category_style.dart`, a white title of 20 w700 at the bottom left, padding 20, the
      icon at the top right at 32 and `white70`.
- [ ] loading: `CircularProgressIndicator(color: colorScheme.primary)` centred — Settings' pattern. Error:
      `Center(Text('Couldn't load duas.'))`; avoid the `'Error: $e'` that 3 older pages show (it exposes internals).
- [ ] not copied from the Hadith picker: its literal `Color(0xFF007A33)` (the newer pages use `colorScheme.primary`,
      10 files against 12 older literal files — the newer convention wins), its `withOpacity` (deprecated), and its
      hard-coded `bookTitles` map.

**Dua reader against reader page** (the Hadith and Quran readers: a `PageView` with a progress bar). From
`hadith_reader_screen.dart`, 2 members.
- [ ] app bar: white, title left with `titleSpacing: 20`; actions ★ (favourite, filled in `colorScheme.primary` when on,
      otherwise `Icons.star_border` in black), the list icon, and close (`Icons.close`, black, 24, which pops) —
      as the Hadith reader writes bookmark plus close.
- [ ] progress: `LinearProgressIndicator(minHeight: 2)`, background `grey.shade100`, value colour primary, directly
      under the app bar — 1 of 1 reader.
- [ ] pages: `PageView.builder`, holding one `PageController` in `State` (the Hadith reader rebuilds its controller on
      every build; don't copy that).
- [ ] Arabic: Amiri, `26 × fontScale`, height 1.9, aligned right; `[3x]` after it when repeat > 1. English:
      `17 × fontScale`, height 1.6, `#333333` as in `HadithCard`. References heading: 15 w700, then 14 `grey.shade700`.
- [ ] counter: a new piece, as asked. A 72-dp circle at the bottom centre, filled `colorScheme.primary`, showing the
      white remaining number at 24 w700 and a ring of progress. A `HapticFeedback.lightImpact()` when it reaches zero
      (new here: no file uses haptics yet).
- [ ] empty list (favourites with none): a centred `grey.shade600` text "No favourites yet. Tap ★ on any dua."

**Settings › Notifications section against the Settings sections** (`settings_screen.dart`, 3 sections).
- [ ] section header: `_SectionHeader('Notifications')` between 'Prayer times' and 'App' — the shared private header,
      3 of 3.
- [ ] rows: `SettingsTile` with a leading `Icons.*_rounded` and a trailing `Switch.adaptive(activeThumbColor:
      colorScheme.primary)` — `_AutoDetectTile`'s writing (the newest), not the Hadith picker's `activeColor` literal.
- [ ] sub-groups "Prayer alerts" and "Adhkar": the same `_SectionHeader` is too large for them, so use 12 w600
      `grey.shade600` text with an 8 gap above. New here, on the base.
- [ ] spacing between rows: `SizedBox(height: 8)`, as the existing sections space their tiles.
- [ ] disabled: when Allow is off, each type's tile is wrapped in `Opacity(0.4)` with `onChanged: null`. That's the
      bottom nav's 0.4 for inactive (the only opacity convention).
- [ ] messages: a refused permission shows a `SnackBar` through `ScaffoldMessenger` (`_showMessage`, as the
      auto-detect tile does).

**Home additions** (`home_screen.dart`).
- [ ] adhkar card: `ContinueReadingBanner(title:, subtitle:, leading: Icon(...), onTap:)` placed after `PrayerCarousel`
      with a 12 gap — the shared banner, used by 5 files.
- [ ] quick action: `_ActionCard(title: 'Supplications', subtitle: 'Hisnul Muslim', icon: 'assets/icons/ic_quran.png',
      color: colorScheme.secondary)`. It reuses the Quran icon as Hadith Books does (2 of 2 cards), because there's no
      dua icon asset.
- [ ] bottom tab: a 5th `BottomNavigationBarItem` labelled 'Duas' at index 3. There's no PNG for it, so it uses
      `Icon(Icons.volunteer_activism_outlined, size: 32)` with the same opacity rule (1.0 when selected, 0.4
      otherwise). This is a call made here and reported as new.

New copy for a person to read: every string in Tasks 2, 6, 10, 11 and 12 (alert titles and bodies, setting labels,
empty states).

---

## Part A — Notification system

### Task 1: Notification types, preferences model and stable ids (pure)

**Files:**
- Create: `lib/features/notifications/domain/notification_types.dart`
- Create: `lib/features/notifications/domain/notification_prefs.dart`
- Create: `lib/features/notifications/domain/alert_id.dart`
- Test: `test/features/notifications/notification_types_test.dart`

**Interfaces — Produces:**
```dart
enum NotificationChannel { prayer, adhkar, reminders }   // Android channel ids: 'prayer_alerts','adhkar_reminders','reminders'
enum NotificationKind { fajr, dhuhr, asr, maghrib, isha, morningAdhkar, eveningAdhkar }
class NotificationTypeDef {
  final NotificationKind kind; final String group; // 'Prayer alerts' | 'Adhkar'
  final String title; final String subtitle; final bool defaultOn; final NotificationChannel channel;
}   // no Flutter import: icons are chosen in the Settings widget (Task 6)
const List<NotificationTypeDef> notificationTypes; // in the order of the Settings rows
class PlannedAlert { final int id; final NotificationChannel channel; final DateTime at /* UTC */;
  final String title; final String body; final String route; }
class NotificationPrefs {
  final bool allowed; final bool exactTiming; final Map<NotificationKind, bool> enabled;
  bool isOn(NotificationKind k);           // allowed && (enabled[k] ?? typeDef.defaultOn)
  static const defaults;                   // allowed false, exactTiming false, enabled empty
  NotificationPrefs copyWith({bool? allowed, bool? exactTiming, Map<NotificationKind,bool>? enabled});
}
int alertId(String key, DateTime atUtc, String title, String body); // 31-bit FNV-1a, positive
```

- [ ] **Step 1: Write failing tests**
  - `isOn is false for every kind while allowed is false`
  - `isOn falls back to defaultOn (true for all 7) once allowed`
  - `alertId is stable for equal input and differs when time or body changes`: the same args give the same id; +1 minute
    or a changed body gives a different id; every result satisfies `0 < id < 2^31`.
  - `notificationTypes lists 5 prayers then 2 adhkar in order`: the kinds are `[fajr, dhuhr, asr, maghrib, isha,
    morningAdhkar, eveningAdhkar]`.
- [ ] **Step 2:** `flutter test test/features/notifications/notification_types_test.dart`. Expect it to FAIL (missing
  files).
- [ ] **Step 3: Implement.**
  - Settings copy: titles 'Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha' (subtitle 'At prayer time'); 'Morning adhkar'
    ('20 min after Fajr'); 'Evening adhkar' ('20 min after Asr').
  - `alertId` hashes the UTF-8 bytes of `'$key|${atUtc.millisecondsSinceEpoch}|$title|$body'` with FNV-1a 32-bit,
    then `& 0x7fffffff`, and maps 0 to 1. Don't use `String.hashCode`: it isn't guaranteed stable across runs.
- [ ] **Step 4:** Run again; expect PASS.
- [ ] **Step 5:** Commit `feat(notifications): types, prefs model and stable alert ids`.

### Task 2: Alert planner, the 7-day rolling window (pure)

**Files:**
- Create: `lib/features/notifications/domain/alert_planner.dart`
- Test: `test/features/notifications/alert_planner_test.dart`

**Interfaces:**
- Consumes: Task 1 types; `PrayerDay`, `PrayerSlot` (`lib/features/prayer_times/domain/prayer_schedule.dart`).
- Produces:
```dart
const alertWindow = Duration(days: 7);
const alertBudget = 50;
const adhkarOffset = Duration(minutes: 20);
/// Empty when !prefs.allowed or days == null (no city).
List<PlannedAlert> planAlerts({required NotificationPrefs prefs, required List<PrayerDay>? days, required DateTime now});
```

- [ ] **Step 1: Write failing tests**, with a fixture of 8 `PrayerDay`s built by `computePrayerDays` for a fixed
  location (Bahawalpur, `Asia/Karachi`), `now` = 2026-12-07 10:00 in Karachi:
  - `returns nothing when not allowed` and `returns nothing without a city` (days null).
  - `plans only enabled kinds inside the window`: Dhuhr off removes every Dhuhr alert. Every `at` is after `now` and no
    later than `now + 7 days`.
  - `adhkar alerts are fajr and asr plus 20 minutes`: `morning.at == fajr.toUtc().add(20 min)`; the route is
    `/duas/adhkar/morning` (and `/evening`). Prayer routes are `/home`.
  - `prayer alert copy`: the title is `'Dhuhr'`, the body `"It's time for Dhuhr."`. The adhkar titles are
    `'Morning adhkar'` and `'Evening adhkar'`, the bodies `'Time for your morning adhkar.'` and
    `'Time for your evening adhkar.'`.
  - `appends keep-going notice after the last alert`: the last item has the `reminders` channel, `at == previous.at + 1
    min`, the title `'Keep your reminders coming'`, the body `'Open Al-Matn Hub to keep your prayer and adhkar alerts
    going.'`, and the route `/home`.
  - `stays within budget`: with all 7 kinds on, `length <= 50`, sorted ascending by `at`, ending with the notice.
  - `plans prayer alerts at the city instant when device zone differs` (Review Focus 1): `at ==
    day.times[PrayerSlot.dhuhr]!.toUtc()` exactly. The result doesn't depend on the device zone (`at.isUtc`).
  - `no keep-going notice when nothing else is planned`.
- [ ] **Step 2:** Run; expect FAIL.
- [ ] **Step 3: Implement `planAlerts`.**
  - For each day and each enabled kind, the instant is the slot time (or Fajr/Asr + 20 min), `.toUtc()`.
  - Keep `now < at <= now + window`, sort ascending, and take the first `alertBudget - 1`.
  - Append the notice. Each id is `alertId(kind.name, at, title, body)`, and the notice's key is `'keep-going'`.
- [ ] **Step 4:** Run; expect PASS.
- [ ] **Step 5:** Commit `feat(notifications): 7-day alert planner`.

### Task 3: Gateway port, plugin adapter, Android and iOS setup

**Files:**
- Create: `lib/features/notifications/data/notification_gateway.dart` (the port, plus `PendingNotification`)
- Create: `lib/features/notifications/data/fln_notification_gateway.dart` (the **only** plugin import)
- Create: `test/features/notifications/fake_notification_gateway.dart`
- Modify: `pubspec.yaml` (add `flutter_local_notifications`, `flutter_timezone`; check the current majors on pub.dev)
- Modify: `android/app/src/main/AndroidManifest.xml` (the 3 permissions, plus the plugin's
  `ScheduledNotificationReceiver` and `ScheduledNotificationBootReceiver` receivers, per the plugin README)
- Modify: `android/app/build.gradle.kts` (`isCoreLibraryDesugaringEnabled = true` and the `desugar_jdk_libs`
  dependency, per the plugin README)
- Modify: `ios/Runner/AppDelegate.swift` (the plugin's iOS setup per its README)
- Modify: `lib/main.dart` (set `tz.setLocalLocation` from `FlutterTimezone.getLocalTimezone()` after
  `initializeTimeZones()`; create the gateway and call `init`)
- Test: `test/features/notifications/single_import_test.dart`

**Interfaces — Produces:**
```dart
abstract class NotificationGateway {
  Future<void> init({required void Function(String route) onTap}); // creates the 3 channels; wires tap callbacks
  Future<String?> launchRoute();          // the payload if a notification tap launched the app
  Future<void> schedule(PlannedAlert alert, {required bool exact});
  Future<void> cancel(int id);
  Future<void> cancelAll();
  Future<List<int>> pendingIds();
  Future<bool> permissionGranted();
  Future<bool> requestPermission();       // Android 13+ / iOS prompt; true if granted
  Future<bool> canScheduleExact();
  Future<bool> requestExactPermission();  // opens "Alarms & reminders"; returns the new state
}
final notificationGatewayProvider = Provider<NotificationGateway>((ref) => throw UnimplementedError()); // overridden in main
```
- Channels (Android):
  - `prayer_alerts` "Prayer alerts", importance high;
  - `adhkar_reminders` "Adhkar reminders", default importance;
  - `reminders` "Reminders", low importance.
- `schedule` uses `zonedSchedule(id, title, body, TZDateTime.from(alert.at, tz.UTC), details, payload: alert.route,
  androidScheduleMode: exact ? exactAllowWhileIdle : inexactAllowWhileIdle)`.
- `FakeNotificationGateway` keeps a `Map<int, PlannedAlert>`, has settable `granted`/`exactAllowed` flags, and records
  `exactUsed` for each id.

- [ ] **Step 1: Write failing test** `flutter_local_notifications is imported only by the adapter`: walk `lib/**.dart`
  and assert that only `fln_notification_gateway.dart` contains `package:flutter_local_notifications`. Also assert
  that `AndroidManifest.xml` contains `SCHEDULE_EXACT_ALARM` and `POST_NOTIFICATIONS`, and not `USE_EXACT_ALARM`.
- [ ] **Step 2:** Run; expect FAIL.
- [ ] **Step 3:** Implement the port, the adapter, the fake and the platform setup listed above. Override
  `notificationGatewayProvider` in `main.dart`'s `ProviderScope`.
- [ ] **Step 4:** Run `flutter test` (all PASS) and `flutter build apk --debug` (it builds; this proves the desugaring
  and manifest work).
- [ ] **Step 5:** Commit `feat(notifications): gateway port and flutter_local_notifications adapter`.

### Task 4: Preferences store and the reconcile sync

**Files:**
- Create: `lib/features/notifications/domain/notification_prefs_notifier.dart`
- Create: `lib/features/notifications/domain/notification_sync.dart`
- Test: `test/features/notifications/notification_sync_test.dart`

**Interfaces:**
- Consumes: Tasks 1–3; `prayerSettingsProvider`, `cityDateProvider`, `computePrayerDays`.
- Produces:
```dart
final notificationPrefsProvider = AsyncNotifierProvider<NotificationPrefsNotifier, NotificationPrefs>(...);
// NotificationPrefsNotifier: setAllowed(bool), setExactTiming(bool), setEnabled(NotificationKind, bool)
// SharedPreferences keys: 'notif.allowed', 'notif.exact', 'notif.kind.<kind.name>'
/// 8 city days from the city date (enough to cover 7×24 h); null without a city.
final alertDaysProvider = Provider<List<PrayerDay>?>(...);
Future<void> syncNotifications({required NotificationGateway gateway, required NotificationPrefs prefs,
    required List<PrayerDay>? days, required DateTime now});
final notificationSyncProvider = Provider<Future<void> Function()>(...); // reads the current prefs/days/now and calls syncNotifications
```
- `syncNotifications` works like this:
  1. If `!prefs.allowed` or `!await gateway.permissionGranted()`, it calls `cancelAll()` and returns.
  2. Otherwise it plans the alerts, sets `exact = prefs.exactTiming && await gateway.canScheduleExact()`, and cancels
     every pending id that isn't planned.
  3. It schedules every planned id that isn't pending.

- [ ] **Step 1: Write failing tests**, using `FakeNotificationGateway` and the Task 2 fixture:
  - `first sync schedules every planned alert`
  - `second sync with the same input changes nothing`: no schedule or cancel calls.
  - `sync cancels alerts for the old city and schedules the new` (Review Focus 2): sync with the Karachi days, then
    with days for `Europe/London`. The pending ids equal the London plan exactly.
  - `turning a kind off cancels only its alerts`
  - `sync skips scheduling when permission is not granted` (Review Focus 3): `granted = false`, so nothing is pending
    and nothing throws.
  - `exact is used only when the switch is on and the OS allows it`
  - `prefs persist`: `setEnabled(dhuhr, false)` survives a new container (`SharedPreferences.setMockInitialValues`).
- [ ] **Step 2:** Run; expect FAIL.
- [ ] **Step 3:** Implement as specified.
- [ ] **Step 4:** Run; expect PASS.
- [ ] **Step 5:** Commit `feat(notifications): prefs store and reconcile sync`.

### Task 5: When sync runs, and routing a notification tap

**Files:**
- Modify: `lib/features/quran/presentation/screens/main_screen.dart` (call sync in the post-frame callback and in
  `_onResume`; `ref.listen` the prefs and `prayerSettingsProvider` and sync on change)
- Modify: `lib/main.dart` (`gateway.init(onTap: (route) => appRouter.go(route))`)
- Modify: `lib/features/quran/presentation/screens/splash_screen.dart` (go to `await gateway.launchRoute() ?? '/home'`)
- Test: `test/features/notifications/sync_triggers_test.dart`

**Interfaces — Consumes:** `notificationSyncProvider`, `notificationGatewayProvider`.

- [ ] **Step 1: Write failing widget tests**, using `MainScreen` with providers overridden by the fake gateway:
  - `syncs once on first frame`
  - `syncs again when the city changes`
  - `splash opens the launch route when a notification started the app`: the fake's `launchRoute` is
    `/duas/adhkar/morning`, and the router ends there.
- [ ] **Step 2:** Run; expect FAIL.
- [ ] **Step 3:** Implement. Guard every `context` use after an `await` with `mounted`.
- [ ] **Step 4:** Run; expect PASS.
- [ ] **Step 5:** Commit `feat(notifications): sync on launch, resume and settings change; route taps`.

### Task 6: Settings › Notifications section

**Files:**
- Create: `lib/features/settings/presentation/widgets/notification_settings_section.dart`
- Modify: `lib/features/settings/presentation/screens/settings_screen.dart` (insert between the 'Prayer times' and 'App'
  sections)
- Test: `test/features/settings/notification_settings_test.dart`

**Interfaces — Consumes:** `notificationPrefsProvider`, `notificationGatewayProvider`, `notificationTypes`,
`prayerSettingsProvider` (for the no-city note).

Follow the Settings checklist above. Rows, in order:
1. 'Allow notifications' (`Icons.notifications_active_rounded`). Value text 'Blocked in system settings' when allowed
   is true but `permissionGranted()` is false.
2. 'Exact timing' (`Icons.alarm_rounded`), value 'Alerts arrive on the minute'.
3. Sub-group 'Prayer alerts', with the 5 prayer types (`Icons.mosque_rounded`).
4. Sub-group 'Adhkar', with the 2 adhkar types (`Icons.wb_sunny_rounded` and `Icons.nights_stay_rounded`).
5. Without a city: a tile 'Set your city to get prayer and adhkar alerts' with `onTap: () =>
   context.push('/settings/city')`.

- [ ] **Step 1: Write failing widget tests**:
  - `type switches are disabled while Allow is off`: `onChanged` is null and the tile sits inside `Opacity(0.4)`.
  - `turning Allow on requests permission and keeps it on when granted`
  - `refused permission turns Allow back off and shows a snackbar` with the text `'Notifications are off for Al-Matn
    Hub. You can allow them in your phone's settings.'`
  - `exact timing on asks for exact permission; refused leaves the switch off`
  - `shows blocked note when permission revoked` (Review Focus 3)
  - `shows set-city tile without a location`
- [ ] **Step 2:** Run; expect FAIL.
- [ ] **Step 3:** Implement the section.
- [ ] **Step 4:** Run; expect PASS.
- [ ] **Step 5:** Commit `feat(settings): Notifications section`.

---

## Part B — Supplications

### Task 7: Duas converter and the committed asset

**Files:**
- Create: `tool/duas/convert.dart` (the pure conversion), `tool/build_duas.dart` (the CLI: `--fetch` downloads into
  `tool/duas/source/`, and a plain run converts)
- Create: `tool/duas/categories.json` (category → chapter ids, colour key, icon key, order)
- Create: `tool/duas/evening_overrides.json` (dua id → evening Arabic and English, taken from the book's text)
- Create: `lib/features/duas/domain/arabic_normalize.dart` (`normalizeArabic`, pure Dart, no Flutter import; the tool imports it via `package:al_matn_hub_flutter/...`)
- Create: `assets/duas/hisnul_muslim.json` (generated, then committed)
- Create: `tool/duas_evening_review.md` (generated)
- Modify: `pubspec.yaml` assets (`- assets/duas/`)
- Test: `test/tool/build_duas_test.dart`, `test/tool/fixtures/duas/` (2 chapters, 5 duas)

**Sources:**
- `http://www.hisnmuslim.com/api/en/husn_en.json` gives the chapter list, and `api/en/<id>.json` and `api/ar/<id>.json`
  give the duas. The fields are `ID`, `ARABIC_TEXT`, `LANGUAGE_ARABIC_TRANSLATED_TEXT` (a note), `TRANSLATED_TEXT`,
  `REPEAT`.
- References come from `https://datasets-server.huggingface.co/rows?dataset=M-AI-C/hisnulmuslim&config=default&split=train&offset=0&length=100`,
  paged through all 268 rows; the fields are `reference`, `arabic`, `english`, `title`.

**Interfaces — Produces** `String normalizeArabic(String s)` (strip U+064B–U+065F, U+0670, U+0640; أإآ→ا; ى→ي; ة→ه;
collapse spaces), used by Task 8, and the asset schema that Task 8 reads:
```json
{ "source": "Hisnul Muslim, Sa'id ibn Ali ibn Wahf al-Qahtani · text via hisnmuslim.com",
  "categories": [{"id":"morning","title":"Morning Adhkar","style":"teal","icon":"sun","chapterIds":[27]}],
  "chapters":   [{"id":27,"title":"Words of remembrance for morning and evening","duaIds":["75","76"]}],
  "duas":       [{"id":"75","chapterId":27,"arabic":"…","english":"…","note":"Recite Ayat al-Kursi…","repeat":1,"reference":"…"}],
  "adhkar":     {"morning":["75","76","77"],"evening":["75","76","77e"]} }
```
- Evening variants are separate duas with the id `"<id>e"`, taken from `evening_overrides.json`.
- Duas marked morning-only or evening-only appear in only one of the `adhkar` lists.
- `reference` may be `null`.
- Category "morning" opens `adhkar.morning`, and "evening" opens `adhkar.evening`.
- `convert.dart` exposes:
  `DuaBookResult convertDuaBook({required Map<String,dynamic> enIndex, required Map<int,Map<String,dynamic>> en,
  required Map<int,Map<String,dynamic>> ar, required List<Map<String,dynamic>> references, required Map categories,
  required Map eveningOverrides})`, where `DuaBookResult { Map<String,dynamic> json; List<String> unmatchedReferences;
  String eveningReview; }`.

- [ ] **Step 1: Write failing tests** on the fixture:
  - `repeat missing or zero becomes 1` (Review Focus 5)
  - `english comes from TRANSLATED_TEXT; arabic from the ar file`, trimmed, with stray `(`/`)` wrappers removed
  - `normalizeArabic strips harakat and unifies alef`: `normalizeArabic('أَصْبَحْنَا') == 'اصبحنا'`.
  - `references match by normalised arabic`: the first 40 chars after `normalizeArabic`. An unmatched dua gets `reference: null` and is listed in
    `unmatchedReferences`.
  - `evening list substitutes overrides and drops morning-only duas`
  - `evening review lists every override with both texts`
  - `every chapter belongs to exactly one category`: the converter throws on an orphan or duplicate.
- [ ] **Step 2:** Run; expect FAIL.
- [ ] **Step 3: Implement `convert.dart` and the CLI.**
  - Write `categories.json`: about 25–30 categories, Morning and Evening first, then the rest grouped by subject as in
    the spec's goal 14. Every chapter is assigned.
  - Write `evening_overrides.json` only from the evening wording the book itself states for chapter 27 (its notes and
    the Arabic in `ar/27.json`). Mark every override with `"sourceNote"` quoting where the book gives it. Drop any you
    can't source.
- [ ] **Step 4:** Run the tests (PASS). Then run `dart run tool/build_duas.dart --fetch` and `dart run
  tool/build_duas.dart`. Paste the printed count of unmatched references into the commit body.
- [ ] **Step 5:** Commit `feat(duas): Hisnul Muslim converter and generated asset`, including the asset, the
  categories, the overrides and the review sheet. Don't commit `tool/duas/source/`; add it to `.gitignore`.

### Task 8: Dua models, repository, search and Arabic normalisation

**Files:**
- Create: `lib/features/duas/domain/dua_models.dart`, `lib/features/duas/domain/dua_search.dart`
- Create: `lib/features/duas/data/dua_repository.dart`, `lib/features/duas/domain/dua_providers.dart`
- Test: `test/features/duas/dua_repository_test.dart`, `test/features/duas/dua_search_test.dart`

**Interfaces — Produces:**
```dart
class Dua { final String id; final int chapterId; final String arabic; final String english; final String? note;
  final int repeat; final String? reference; }
class DuaChapter { final int id; final String title; final List<String> duaIds; }
class DuaCategory { final String id; final String title; final String style; final String icon; final List<int> chapterIds; }
enum AdhkarKind { morning, evening }
class DuaBook { final List<DuaCategory> categories; final Map<int, DuaChapter> chapters; final Map<String, Dua> duas;
  final Map<AdhkarKind, List<String>> adhkar; final String source;
  List<Dua> duasFor(DuaListSource source, {Set<String> favourites = const {}}); }
sealed class DuaListSource { } // AdhkarSource(AdhkarKind) | ChapterSource(int) | FavouritesSource()
List<Dua> searchDuas(DuaBook book, String query); // title of chapter, english (case-insensitive), normalised arabic; min 2 chars
final duaBookProvider = FutureProvider<DuaBook>(...); // rootBundle.loadString('assets/duas/hisnul_muslim.json')
```
- [ ] **Step 1: Write failing tests**:
  - `search finds arabic without diacritics`: `'اصبحنا'` finds dua 77.
  - `search matches english case-insensitively`
  - `query shorter than 2 chars returns empty`
  - `duasFor(AdhkarSource(evening)) uses evening ids in order`
  - `real asset loads`: the asset parses, has at least 25 categories, and its first two ids are `morning` and
    `evening`.
- [ ] **Step 2:** Run; expect FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run; expect PASS.
- [ ] **Step 5:** Commit `feat(duas): models, repository and search`.

### Task 9: Adhkar sessions, favourites and text size

**Files:**
- Create: `lib/features/duas/domain/adhkar_session.dart` (pure)
- Create: `lib/features/duas/domain/duas_prefs_notifier.dart`
- Test: `test/features/duas/adhkar_session_test.dart`

**Interfaces — Produces:**
```dart
/// 'morning:2026-12-07' — the city date of the latest Fajr (morning) / Asr (evening) at or before [now];
/// without days, the calendar date of [now].
String sessionKey(AdhkarKind kind, DateTime now, List<PrayerDay>? days);
/// Which adhkar Home shows: morning from Fajr until Asr, evening from Asr until the next Fajr; morning without days.
AdhkarKind currentAdhkar(DateTime now, List<PrayerDay>? days);
class AdhkarProgress { final String key; final Set<String> readIds; final String? currentId; final int? repeatsLeft;
  int firstUnreadIndex(List<String> ids); }
final adhkarProgressProvider = AsyncNotifierProvider.family<..., AdhkarProgress, AdhkarKind>(...);
// methods: markRead(String id), setCounter(String id, int left); resets when sessionKey changes
// key 'adhkar.<kind>' JSON in SharedPreferences
final duaFavouritesProvider = AsyncNotifierProvider<..., Set<String>>(...);  // 'duas.favourites', toggle(String id)
final duaFontScaleProvider = AsyncNotifierProvider<..., double>(...);         // 'duas.fontScale', 0.8–1.6, step 0.1, default 1.0
```
- [ ] **Step 1: Write failing tests**, using the Task 2 fixture days:
  - `morning session before fajr belongs to yesterday`
  - `evening session runs from asr to next asr`
  - `sessionKey rolls over at fajr while app stays open` (Review Focus 4): the key at Fajr − 1 min ≠ the key at Fajr +
    1 min.
  - `currentAdhkar is morning between fajr and asr, evening otherwise`
  - `progress resets when the session key changes`
  - `firstUnreadIndex skips read ids; returns 0 when all read`
  - `font scale clamps to 0.8–1.6`
- [ ] **Step 2:** Run; expect FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run; expect PASS.
- [ ] **Step 5:** Commit `feat(duas): adhkar sessions, favourites and text size`.

### Task 10: Duas home grid, category chapter list, routes and the 5th tab

**Files:**
- Create: `lib/features/duas/presentation/screens/duas_home_screen.dart`,
  `lib/features/duas/presentation/screens/dua_category_screen.dart`
- Create: `lib/features/duas/presentation/dua_category_style.dart` (`style` key → `Color` constants; `icon` key →
  `IconData` const map)
- Create: `lib/features/duas/presentation/widgets/dua_category_card.dart`
- Modify: `lib/core/router.dart`. Under the shell, add `/duas` with the children `category/:id`, `chapter/:id`,
  `adhkar/:kind`, `favourites` and `search`. The reader routes take an optional `?dua=<id>`.
- Modify: `lib/features/quran/presentation/screens/main_screen.dart` (the 5 tabs: indices 0 Home, 1 Quran, 2 Hadith,
  3 Duas, 4 Bookmarks)
- Test: `test/features/duas/duas_home_screen_test.dart`

Follow the "Duas home" checklist above. The -A/+A pair calls `duaFontScaleProvider` to step 0.1 down or up.
- Category palette, muted and on the light theme: teal `#2E6B73`, plum `#5B4E7A`, forest `#2F5D50`, ochre `#8A6A2F`,
  navy `#34466E`, wine `#6E3B4A`, olive `#5E6B3A`, slate `#4A5A6A`, clay `#7A5446`, moss `#3F6B4E`.
- Tapping a card:
  - morning or evening goes to `/duas/adhkar/<kind>`;
  - a category with one chapter goes to `/duas/chapter/<id>`;
  - a category with several goes to `/duas/category/<id>`, a list of `SettingsTile(icon: Icons.menu_book_rounded,
    title: chapter.title, onTap:)`.

- [ ] **Step 1: Write failing widget tests**:
  - `grid shows Morning then Evening first`
  - `tapping Morning opens /duas/adhkar/morning`
  - `multi-chapter category opens its chapter list`
  - `Duas tab is selected on /duas routes and Bookmarks moved to index 4`
- [ ] **Step 2:** Run; expect FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run; expect PASS.
- [ ] **Step 5:** Commit `feat(duas): category grid, routes and Duas tab`.

### Task 11: The dua reader with tap counter

**Files:**
- Create: `lib/features/duas/presentation/screens/dua_reader_screen.dart`
- Create: `lib/features/duas/presentation/widgets/dua_page.dart`, `lib/features/duas/presentation/widgets/tap_counter.dart`
- Test: `test/features/duas/dua_reader_screen_test.dart`

**Interfaces — Consumes:** `DuaListSource`, `duaBookProvider`, `adhkarProgressProvider`, `duaFavouritesProvider`,
`duaFontScaleProvider`.

Constructor: `DuaReaderScreen({required DuaListSource source, String? initialDuaId})`.

Follow the "Dua reader" checklist above. The page holds:
- the Arabic in RTL Amiri, with ` [3x]` when the repeat is above 1;
- the `note`, if any, in 14 italic `grey.shade700`;
- the ✿✿✿ divider, centred, in `colorScheme.primary`;
- the English;
- the "References" heading and the reference, both omitted when the reference is null.

The page scrolls inside itself, leaving 112 dp of bottom padding for the counter.

How the counter behaves:
- It starts at `progress.repeatsLeft` when this is the session's current dua, otherwise at `dua.repeat`.
- Each tap decrements it and saves with `setCounter`.
- At 0 it calls `markRead`, plays the haptic, and `animateToPage(next)` over 250 ms. On the last dua it shows a
  `SnackBar`, `'Adhkar complete. May Allah accept it.'` (Adhkar sources only).
- Swiping forward calls `markRead` on the page swiped past (Adhkar sources only).

Where it opens:
- Adhkar sources open at `firstUnreadIndex`;
- otherwise at `initialDuaId`, or at 0.

App bar actions:
- ★ calls `toggle`;
- the list icon opens a `showModalBottomSheet` listing the duas' first lines, where tapping one jumps to it;
- close.

-A/+A live on the Duas home (Task 10) and apply here through `duaFontScaleProvider`.

- [ ] **Step 1: Write failing widget tests**:
  - `counter counts down and advances at zero`: a repeat-3 dua needs 3 taps to move to page 2, then `readIds`
    contains it.
  - `swiping forward marks the dua read in adhkar`
  - `opens at first unread dua`
  - `hides References when reference is null`
  - `star toggles favourite`
  - `arabic is right-to-left Amiri`
- [ ] **Step 2:** Run; expect FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run; expect PASS.
- [ ] **Step 5:** Commit `feat(duas): reader with tap counter and daily progress`.

### Task 12: Search, favourites list, the Home cards and attribution

**Files:**
- Create: `lib/features/duas/presentation/screens/dua_search_screen.dart` (the `TextField` written as
  `city_picker_screen.dart` writes it: `ic_search.png` prefix, radius 16, hint `'Search duas...'`)
- Modify: `lib/features/quran/presentation/screens/home_screen.dart` (the adhkar card and the Quick Actions card)
- Modify: `lib/features/settings/presentation/screens/settings_screen.dart` (About: `SettingsTile(icon:
  Icons.menu_book_rounded, title: 'Duas: Hisnul Muslim, al-Qahtani · text via hisnmuslim.com')`)
- Test: `test/features/duas/dua_search_and_home_test.dart`

The Home adhkar card:
- `title`: 'Morning Adhkar' or 'Evening Adhkar', from `currentAdhkar(now, days)`;
- `subtitle`: `'$read of $total'`, or `'Done for today'` when complete;
- `leading`: `Icon(Icons.wb_sunny_rounded / Icons.nights_stay_rounded)`;
- `onTap`: go to `/duas/adhkar/<kind>`.

The ★ on the Duas home opens `/duas/favourites`, and search results open `/duas/chapter/<chapterId>?dua=<id>`.

- [ ] **Step 1: Write failing widget tests**:
  - `search shows results for english and arabic queries`
  - `empty search shows 'No duas found'`
  - `favourites with none shows the empty note`
  - `home adhkar card says Morning Adhkar 7 of 24 after fajr`
  - `home adhkar card says Evening after asr`
  - `about lists the Hisnul Muslim credit`
- [ ] **Step 2:** Run; expect FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run; expect PASS.
- [ ] **Step 5:** Commit `feat(duas): search, favourites, Home cards and credit`.

---

## Part C — Release

### Task 13: Version, changelog, README and a check on a phone

**Files:**
- Modify: `pubspec.yaml` (`version: 1.3.0+10300`), `CHANGELOG.md` (the `## [1.3.0]` section, in the existing
  Added/Changed style), `README.md` (feature list; add a screenshot slot `docs/images/duas.jpg` only if you take one)

- [ ] **Step 1:** Run `flutter analyze` (no new issues) and `flutter test` (all PASS).
- [ ] **Step 2:** Check on a real Android phone with a debug APK:
  - allowing notifications prompts once;
  - with Exact timing on, a prayer alert set 2 min ahead (temporarily move the city or the clock) fires and its tap
    opens Home;
  - an adhkar alert's tap opens the morning reader at the first unread dua;
  - the alerts survive a reboot.

  Record what was and wasn't checked in the PR body.
- [ ] **Step 3:** Commit `chore: release 1.3.0`. Open the PR and follow `docs/RELEASING.md` for the tag and the release.
