import 'dart:convert';

import 'package:al_matn_hub_flutter/core/constants/app_constants.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/masjid_settings.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_providers.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_schedule.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_settings.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/presentation/screens/my_masjid_screen.dart';
import 'package:al_matn_hub_flutter/features/settings/presentation/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'prayer_schedule_test.dart' show lahore;
import 'prayer_times_screen_test.dart' show FixedSettings;

/// 11:00 on 6 December 2026 in Lahore; Dhuhr is at 11:55.
final _now = DateTime.utc(2026, 12, 6, 6);

Future<ProviderContainer> pumpPage(
  WidgetTester tester,
  Widget screen, {
  double textScale = 1,
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final c = ProviderContainer(
    overrides: [
      nowProvider.overrideWithValue(_now),
      prayerSettingsProvider.overrideWith(() => FixedSettings(lahore)),
    ],
  );
  addTearDown(c.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: screen,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return c;
}

MasjidSettings settingsOf(ProviderContainer c) =>
    c.read(masjidSettingsProvider).value!;

void main() {
  setUpAll(tzdata.initializeTimeZones);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('settings has a My masjid row', (tester) async {
    await pumpPage(tester, const SettingsScreen());
    expect(find.text('My masjid'), findsOneWidget);
  });

  testWidgets('my masjid page edits a fixed time and an offset', (
    tester,
  ) async {
    final c = await pumpPage(tester, const MyMasjidScreen());
    expect(find.text('Show masjid times'), findsOneWidget);
    expect(find.text('Off'), findsNWidgets(6));

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(settingsOf(c).enabled, isTrue);

    await tester.enterText(find.byType(TextField), 'Masjid Al-Noor');
    await tester.pumpAndSettle();
    expect(settingsOf(c).name, 'Masjid Al-Noor');

    // Fajr: 15 minutes after the adhan, then 20.
    await tester.tap(find.text('Fajr'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Minutes after adhan'));
    await tester.pumpAndSettle();
    expect(settingsOf(c).rules[PrayerSlot.fajr], const MasjidOffset(15));
    await tester.tap(find.byTooltip('More minutes'));
    await tester.pumpAndSettle();
    expect(settingsOf(c).rules[PrayerSlot.fajr], const MasjidOffset(20));
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(find.text('20 min after adhan'), findsOneWidget);

    // Isha: a fixed time, accepted as the picker opens.
    await tester.tap(find.text('Isha'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fixed time'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(settingsOf(c).rules[PrayerSlot.isha], isA<MasjidFixed>());

    // Jumu'ah offers no minutes after the adhan.
    await tester.tap(find.text("Jumu'ah"));
    await tester.pumpAndSettle();
    expect(find.text('Minutes after adhan'), findsNothing);
    expect(find.text('Fixed time'), findsOneWidget);
  });

  testWidgets('fixed time before adhan warns', (tester) async {
    SharedPreferences.setMockInitialValues({
      AppConstants.prefMasjidSettings: jsonEncode(
        const MasjidSettings(
          enabled: true,
          rules: {
            PrayerSlot.fajr: MasjidOff(),
            PrayerSlot.dhuhr: MasjidFixed(11, 30),
            PrayerSlot.asr: MasjidFixed(15, 30),
            PrayerSlot.maghrib: MasjidOff(),
            PrayerSlot.isha: MasjidOff(),
          },
        ).toJson(),
      ),
    });
    await pumpPage(tester, const MyMasjidScreen());
    expect(find.text('11:30 AM'), findsOneWidget);
    expect(find.text("Before today's adhan"), findsOneWidget);
    final warning = tester.widget<Text>(find.text("Before today's adhan"));
    expect(
      warning.style?.color,
      Theme.of(tester.element(find.text('11:30 AM'))).colorScheme.error,
    );
  });

  testWidgets('my masjid page has no overflow at 1.3x', (tester) async {
    await pumpPage(
      tester,
      const MyMasjidScreen(),
      textScale: 1.3,
      size: const Size(360, 740),
    );
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Fajr'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Minutes after adhan'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
