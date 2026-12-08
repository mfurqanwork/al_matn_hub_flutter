import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_providers.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_settings.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/presentation/screens/monthly_timetable_screen.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/presentation/screens/prayer_times_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'prayer_schedule_test.dart' show lahore;
import 'prayer_times_screen_test.dart'
    show FixedSettings, app, dhuhrMasjid, rebuiltOnTick, usePhone;

class _AdjustedSettings extends PrayerSettingsNotifier {
  @override
  Future<PrayerSettings> build() async =>
      const PrayerSettings(location: lahore, hijriAdjustment: -1);
}

/// 11:00 on Sunday 6 December 2026 in Lahore.
final dec6 = DateTime.utc(2026, 12, 6, 6);

Finder dayRow(int day) => find.byKey(ValueKey('timetable-day-$day'));

void main() {
  setUpAll(tzdata.initializeTimeZones);

  testWidgets('shows the current month with its Hijri months', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(app(const MonthlyTimetableScreen(), lahore, dec6));
    await tester.pumpAndSettle();

    expect(find.text('Monthly Timetable'), findsOneWidget);
    expect(find.text('December 2026'), findsOneWidget);
    expect(find.text('Jumada al-Akhirah – Rajab 1448'), findsOneWidget);
    for (final h in ['Fajr', 'Sunrise', 'Dhuhr', 'Asr', 'Maghrib', 'Isha']) {
      expect(find.text(h), findsOneWidget);
    }
    for (var d = 1; d <= 31; d++) {
      expect(dayRow(d), findsOneWidget, reason: 'row for December $d');
    }
    // Umm al-Qura starts Rajab on 10 December.
    expect(find.byKey(const ValueKey('timetable-month-Rajab')), findsOneWidget);
  });

  testWidgets("today's row is highlighted", (tester) async {
    usePhone(tester);
    await tester.pumpWidget(app(const MonthlyTimetableScreen(), lahore, dec6));
    await tester.pumpAndSettle();

    final primary = Theme.of(tester.element(dayRow(6))).colorScheme.primary;
    Color? colourOf(int day) =>
        (tester.widget<Container>(dayRow(day)).decoration as BoxDecoration?)
            ?.color;
    expect(colourOf(6), primary);
    expect(colourOf(7), isNot(primary));
  });

  testWidgets('times carry AM or PM', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(app(const MonthlyTimetableScreen(), lahore, dec6));
    await tester.pumpAndSettle();
    final times = find.descendant(
      of: dayRow(7),
      matching: find.textContaining(RegExp(r'^\d{1,2}:\d\d [AP]M$')),
    );
    expect(times, findsNWidgets(6));
  });

  testWidgets('fits a 360 dp phone at normal text size', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(const MonthlyTimetableScreen(), lahore, dec6));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.getTopLeft(find.text('Day')).dx, greaterThanOrEqualTo(16));
    expect(tester.getTopRight(find.text('Isha')).dx, lessThanOrEqualTo(344));
  });

  testWidgets('the arrows change month', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(app(const MonthlyTimetableScreen(), lahore, dec6));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.chevron_right_rounded));
    await tester.pumpAndSettle();
    expect(find.text('January 2027'), findsOneWidget);
    expect(find.text('Rajab – Sha\'ban 1448'), findsOneWidget);
    expect(dayRow(31), findsOneWidget);

    await tester.tap(find.byIcon(Icons.chevron_left_rounded));
    await tester.tap(find.byIcon(Icons.chevron_left_rounded));
    await tester.pumpAndSettle();
    expect(find.text('November 2026'), findsOneWidget);
    expect(dayRow(30), findsOneWidget);
    expect(dayRow(31), findsNothing);
  });

  testWidgets('the Hijri adjustment moves the month start', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          nowProvider.overrideWithValue(dec6),
          prayerSettingsProvider.overrideWith(_AdjustedSettings.new),
        ],
        child: const MaterialApp(home: MonthlyTimetableScreen()),
      ),
    );
    await tester.pumpAndSettle();
    // With -1, 1 Rajab is 11 December: the label row sits between 10 and 11.
    final label = tester.getTopLeft(
      find.byKey(const ValueKey('timetable-month-Rajab')),
    );
    expect(label.dy, greaterThan(tester.getTopLeft(dayRow(10)).dy));
    expect(label.dy, lessThan(tester.getTopLeft(dayRow(11)).dy));
  });

  testWidgets('large text scrolls sideways instead of overflowing', (
    tester,
  ) async {
    usePhone(tester);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(390, 844),
          textScaler: TextScaler.linear(1.5),
        ),
        child: app(const MonthlyTimetableScreen(), lahore, dec6),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('December 2026'), findsOneWidget);
  });

  testWidgets('with large text it opens at the Day column', (tester) async {
    // A 360 dp phone at 1.5x text: the table is wider than the screen.
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(app(const MonthlyTimetableScreen(), lahore, dec6));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Day')).dx, greaterThanOrEqualTo(0));
    // Today's row was still brought into view.
    expect(tester.getTopLeft(dayRow(6)).dy, lessThan(2340 / 3));
  });

  testWidgets('a clock tick does not rebuild the table', (tester) async {
    usePhone(tester);
    final rebuilt = await rebuiltOnTick(
      tester,
      const MonthlyTimetableScreen(),
      lahore,
      dec6,
    );
    expect(rebuilt, isNot(contains(MonthlyTimetableScreen)));
  });

  testWidgets('the Prayer Times page opens it', (tester) async {
    usePhone(tester);
    final router = GoRouter(
      initialLocation: '/prayer-times',
      routes: [
        GoRoute(
          path: '/prayer-times',
          builder: (_, _) => const PrayerTimesScreen(),
          routes: [
            GoRoute(
              path: 'month',
              builder: (_, _) => const MonthlyTimetableScreen(),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          nowProvider.overrideWithValue(dec6),
          prayerSettingsProvider.overrideWith(() => FixedSettings(lahore)),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Monthly Timetable'));
    await tester.pumpAndSettle();
    expect(find.text('December 2026'), findsOneWidget);
  });

  testWidgets('without a location asks the user to set one', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(app(const MonthlyTimetableScreen(), null, dec6));
    await tester.pumpAndSettle();
    expect(find.text('Set your location for prayer times'), findsOneWidget);
  });

  testWidgets('monthly timetable shows masjid column', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(
      app(const MonthlyTimetableScreen(), lahore, dec6, masjid: dhuhrMasjid),
    );
    await tester.pumpAndSettle();
    // Under the adhan in Dhuhr's column: Dhuhr's masjid time, and
    // Jumu'ah's on Fridays.
    expect(
      find.descendant(of: dayRow(7), matching: find.text('1:30 PM')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: dayRow(11), matching: find.text('1:15 PM')),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      app(
        const MonthlyTimetableScreen(),
        lahore,
        dec6,
        masjid: dhuhrMasjid.copyWith(enabled: false),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('1:30 PM'), findsNothing);
  });
}
