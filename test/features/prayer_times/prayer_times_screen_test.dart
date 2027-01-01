import 'package:al_matn_hub_flutter/features/prayer_times/domain/masjid_settings.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_location.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_method.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_providers.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_schedule.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_settings.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/presentation/screens/prayer_times_screen.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/presentation/widgets/page_dots.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/presentation/widgets/prayer_day_view.dart';
import 'package:al_matn_hub_flutter/core/widgets/app_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'prayer_schedule_test.dart' show lahore;

class FixedSettings extends PrayerSettingsNotifier {
  FixedSettings(this.location);
  final PrayerLocation? location;

  @override
  Future<PrayerSettings> build() async => PrayerSettings(location: location);
}

class FixedMasjid extends MasjidSettingsNotifier {
  FixedMasjid(this.settings);
  final MasjidSettings settings;

  @override
  Future<MasjidSettings> build() async => settings;
}

Widget app(
  Widget child,
  PrayerLocation? location,
  DateTime now, {
  MasjidSettings masjid = const MasjidSettings(),
}) => ProviderScope(
  overrides: [
    nowProvider.overrideWithValue(now),
    prayerSettingsProvider.overrideWith(() => FixedSettings(location)),
    masjidSettingsProvider.overrideWith(() => FixedMasjid(masjid)),
  ],
  child: MaterialApp(home: child),
);

/// Dhuhr at 1:30 PM at the masjid, Jumu'ah at 1:15 PM; nothing else set.
const dhuhrMasjid = MasjidSettings(
  enabled: true,
  rules: {
    PrayerSlot.fajr: MasjidOff(),
    PrayerSlot.dhuhr: MasjidFixed(13, 30),
    PrayerSlot.asr: MasjidOff(),
    PrayerSlot.maghrib: MasjidOff(),
    PrayerSlot.isha: MasjidOff(),
  },
  jumuah: MasjidFixed(13, 15),
);

class _TickingClock extends Notifier<DateTime> {
  _TickingClock(this.start);
  final DateTime start;

  @override
  DateTime build() => start;

  void tick() => state = state.add(const Duration(seconds: 1));
}

/// The widget types rebuilt when the clock moves one second on [screen].
Future<Set<Type>> rebuiltOnTick(
  WidgetTester tester,
  Widget screen,
  PrayerLocation location,
  DateTime now,
) async {
  final clock = NotifierProvider<_TickingClock, DateTime>(
    () => _TickingClock(now),
  );
  final c = ProviderContainer(
    overrides: [
      nowProvider.overrideWith((ref) => ref.watch(clock)),
      prayerSettingsProvider.overrideWith(() => FixedSettings(location)),
    ],
  );
  addTearDown(c.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: MaterialApp(home: screen),
    ),
  );
  await tester.pumpAndSettle();
  final rebuilt = <Type>{};
  debugOnRebuildDirtyWidget = (e, _) => rebuilt.add(e.widget.runtimeType);
  addTearDown(() => debugOnRebuildDirtyWidget = null);
  c.read(clock.notifier).tick();
  await tester.pump();
  debugOnRebuildDirtyWidget = null;
  return rebuilt;
}

/// A 390×844 phone, so a whole day's rows are on screen.
void usePhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  setUpAll(tzdata.initializeTimeZones);

  testWidgets("a clock tick rebuilds only today's page", (tester) async {
    usePhone(tester);
    final rebuilt = await rebuiltOnTick(
      tester,
      const PrayerTimesScreen(),
      lahore,
      DateTime.utc(2026, 12, 6, 6),
    );
    expect(rebuilt, isNot(contains(PrayerTimesScreen)));
    expect(rebuilt, contains(PrayerDayView));
  });

  testWidgets('shows all seven times, the location and the method', (
    tester,
  ) async {
    usePhone(tester);
    // 06:00 UTC = 11:00 in Lahore: Fajr and Sunrise passed, Dhuhr next.
    await tester.pumpWidget(
      app(const PrayerTimesScreen(), lahore, DateTime.utc(2026, 12, 6, 6)),
    );
    await tester.pumpAndSettle();

    for (final name in [
      'Fajr',
      'Sunrise',
      'Dhuhr',
      'Asr',
      'Maghrib',
      'Isha',
      'Qiyam',
    ]) {
      expect(find.text(name), findsOneWidget);
    }
    expect(find.text('Lahore, Pakistan'), findsOneWidget);
    expect(find.text('Karachi method · Hanafi Asr'), findsOneWidget);
    expect(find.textContaining('· in 55m'), findsOneWidget);
    // Only Fajr is ticked: Sunrise never is.
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
  });

  testWidgets("after isha shows tomorrow's fajr", (tester) async {
    usePhone(tester);
    // 18:00 UTC = 23:00 in Lahore.
    await tester.pumpWidget(
      app(const PrayerTimesScreen(), lahore, DateTime.utc(2026, 12, 6, 18)),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Next: Fajr tomorrow at'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsNWidgets(5));
  });

  testWidgets('a next prayer from last night still shows its countdown', (
    tester,
  ) async {
    usePhone(tester);
    const reykjavik = PrayerLocation(
      name: 'Reykjavík',
      countryCode: 'IS',
      countryName: 'Iceland',
      latitude: 64.1355,
      longitude: -21.8954,
      timezone: 'Atlantic/Reykjavik',
      fromGps: false,
    );
    // 00:02 on 22 June: the 21 June Maghrib (just after midnight) is next.
    await tester.pumpWidget(
      app(
        const PrayerTimesScreen(),
        reykjavik,
        DateTime.utc(2026, 6, 22, 0, 2),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Next: Maghrib at'), findsOneWidget);
    expect(find.textContaining('tomorrow'), findsNothing);
  });

  testWidgets('opens on today in the middle of a week of 7 dots', (
    tester,
  ) async {
    usePhone(tester);
    await tester.pumpWidget(
      app(const PrayerTimesScreen(), lahore, DateTime.utc(2026, 12, 6, 6)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sunday, December 6, 2026'), findsOneWidget);
    expect(find.text('26 Jumada al-Akhirah 1448'), findsOneWidget);
    expect(find.text('Monthly Timetable'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) => w is AppIcon && w.icon == AppIcons.calendar,
      ),
      findsOneWidget,
    );
    final dots = tester.widget<PageDots>(find.byType(PageDots));
    expect((dots.count, dots.index), (7, 3));
  });

  testWidgets('swiping shows the next day, without today\'s marks', (
    tester,
  ) async {
    usePhone(tester);
    await tester.pumpWidget(
      app(const PrayerTimesScreen(), lahore, DateTime.utc(2026, 12, 6, 6)),
    );
    await tester.pumpAndSettle();
    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1000);
    await tester.pumpAndSettle();

    expect(find.text('Monday, December 7, 2026'), findsOneWidget);
    expect(find.text('27 Jumada al-Akhirah 1448'), findsOneWidget);
    expect(find.text('Qiyam'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsNothing);
    expect(find.textContaining('· in'), findsNothing);
    expect(tester.widget<PageDots>(find.byType(PageDots)).index, 4);
  });

  testWidgets('the week ends 3 days after today', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(
      app(const PrayerTimesScreen(), lahore, DateTime.utc(2026, 12, 6, 6)),
    );
    await tester.pumpAndSettle();
    for (var i = 0; i < 5; i++) {
      await tester.fling(find.byType(PageView), const Offset(-400, 0), 1000);
      await tester.pumpAndSettle();
    }
    expect(find.text('Wednesday, December 9, 2026'), findsOneWidget);
    expect(tester.widget<PageDots>(find.byType(PageDots)).index, 6);
  });

  testWidgets('without a location asks the user to set one', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(
      app(const PrayerTimesScreen(), null, DateTime.utc(2026, 12, 6, 6)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Set your location for prayer times'), findsOneWidget);
    expect(find.text('Choose city'), findsOneWidget);
  });

  testWidgets('prayer page shows masjid column only when enabled', (
    tester,
  ) async {
    usePhone(tester);
    final now = DateTime.utc(2026, 12, 6, 6);
    await tester.pumpWidget(
      app(const PrayerTimesScreen(), lahore, now, masjid: dhuhrMasjid),
    );
    await tester.pumpAndSettle();
    expect(find.text('1:30 PM'), findsOneWidget);
    expect(
      find.byWidgetPredicate((w) => w is AppIcon && w.icon == AppIcons.mosque),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      app(
        const PrayerTimesScreen(),
        lahore,
        now,
        masjid: dhuhrMasjid.copyWith(enabled: false),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('1:30 PM'), findsNothing);
    expect(
      find.byWidgetPredicate((w) => w is AppIcon && w.icon == AppIcons.mosque),
      findsNothing,
    );
  });

  testWidgets("friday dhuhr row reads Jumu'ah", (tester) async {
    usePhone(tester);
    final friday = computePrayerDay(
      location: lahore,
      method: PrayerMethod.karachi,
      asr: AsrMadhab.hanafi,
      now: DateTime.utc(2026, 12, 11, 6),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PrayerDayView(
            day: friday,
            hijriAdjustment: 0,
            masjid: dhuhrMasjid,
          ),
        ),
      ),
    );
    expect(find.text("Jumu'ah"), findsOneWidget);
    expect(find.text('Dhuhr'), findsNothing);
    expect(find.text('1:15 PM'), findsOneWidget);
  });
}
