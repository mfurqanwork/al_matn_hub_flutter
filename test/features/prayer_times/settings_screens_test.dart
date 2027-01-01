import 'dart:async';

import 'package:al_matn_hub_flutter/features/prayer_times/data/city_repository.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/data/location_service.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_location.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_method.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_providers.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_settings.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/presentation/screens/city_picker_screen.dart';
import 'package:al_matn_hub_flutter/features/settings/presentation/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'city_repository_test.dart' show citiesTsv, countriesTsv;
import 'location_sync_test.dart' show FakeLocationService;
import 'prayer_schedule_test.dart' show lahore;

Future<ProviderContainer> pump(
  WidgetTester tester,
  Widget screen, {
  LocationService? location,
  PrayerSettingsNotifier Function()? settings,
  bool underAnotherPage = false,
}) async {
  final c = ProviderContainer(
    overrides: [
      // 11:00 on 6 December 2026 in Lahore.
      nowProvider.overrideWithValue(DateTime.utc(2026, 12, 6, 6)),
      cityRepositoryProvider.overrideWith(
        (ref) async => CityRepository.parse(citiesTsv, countriesTsv),
      ),
      if (location != null) locationServiceProvider.overrideWithValue(location),
      if (settings != null) prayerSettingsProvider.overrideWith(settings),
    ],
  );
  addTearDown(c.dispose);
  final navigator = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: MaterialApp(
        navigatorKey: navigator,
        home: underAnotherPage ? const Text('Root page') : screen,
      ),
    ),
  );
  if (underAnotherPage) {
    // Root -> "Page below" (like Settings) -> screen.
    navigator.currentState!.push(
      MaterialPageRoute<void>(builder: (_) => const Text('Page below')),
    );
    await tester.pumpAndSettle();
    navigator.currentState!.push(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
  }
  await tester.pumpAndSettle();
  return c;
}

/// Each save of a chosen city waits for its own gate, like a slow disk write.
class _SlowSettings extends PrayerSettingsNotifier {
  final gates = <Completer<void>>[];

  @override
  Future<void> chooseCity(PrayerLocation location) async {
    final gate = Completer<void>();
    gates.add(gate);
    await gate.future;
    return super.chooseCity(location);
  }
}

void main() {
  setUpAll(tzdata.initializeTimeZones);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('settings shows location, recommended methods and credit', (
    tester,
  ) async {
    final c = await pump(tester, const SettingsScreen());
    await c.read(prayerSettingsProvider.notifier).chooseCity(lahore);
    await tester.pumpAndSettle();

    expect(find.text('Detect my location automatically'), findsOneWidget);
    expect(find.text('Lahore, Pakistan'), findsOneWidget);
    expect(find.text('Karachi (recommended)'), findsOneWidget);
    expect(find.text('Hanafi (recommended)'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('City data © GeoNames (CC BY 4.0)'),
      200,
    );
    expect(find.text('City data © GeoNames (CC BY 4.0)'), findsOneWidget);
  });

  testWidgets(
    'offline policy clears location after confirmation and retains Hijri settings',
    (tester) async {
      final c = await pump(tester, const SettingsScreen());
      final settings = c.read(prayerSettingsProvider.notifier);
      await settings.applyDetected(lahore);
      await settings.setHijriAdjustment(-1);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Privacy & data'), 200);
      await tester.tap(find.text('Privacy & data'));
      await tester.pumpAndSettle();
      expect(find.text('Al-Matn Hub privacy policy'), findsOneWidget);
      await tester.tap(find.text('Clear saved location'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(c.read(prayerSettingsProvider).requireValue.location, isNotNull);
      await tester.tap(find.text('Clear saved location'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear location'));
      await tester.pumpAndSettle();
      expect(find.text('No location saved'), findsOneWidget);
      c.invalidate(prayerSettingsProvider);
      final saved = await c.read(prayerSettingsProvider.future);
      expect(saved.location, isNull);
      expect(saved.autoDetect, isFalse);
      expect(saved.hijriAdjustment, -1);
    },
  );

  testWidgets('the Hijri date tile shows and adjusts the date', (tester) async {
    final c = await pump(tester, const SettingsScreen());
    await c.read(prayerSettingsProvider.notifier).chooseCity(lahore);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Hijri date'), 200);
    // 11:00 on 6 December 2026 in Lahore.
    expect(find.text('26 Jumada al-Akhirah 1448'), findsOneWidget);

    await tester.tap(find.text('Hijri date'));
    await tester.pumpAndSettle();
    expect(find.text('As calculated (Umm al-Qura)'), findsOneWidget);
    await tester.tap(find.text('1 day earlier'));
    await tester.pumpAndSettle();
    expect(c.read(prayerSettingsProvider).requireValue.hijriAdjustment, -1);
    expect(
      find.text('25 Jumada al-Akhirah 1448 · adjusted −1 day'),
      findsOneWidget,
    );

    await tester.tap(find.text('Hijri date'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('As calculated (Umm al-Qura)'));
    await tester.pumpAndSettle();
    expect(c.read(prayerSettingsProvider).requireValue.hijriAdjustment, 0);
    expect(find.text('26 Jumada al-Akhirah 1448'), findsOneWidget);
  });

  testWidgets('settings without a location says not set', (tester) async {
    await pump(tester, const SettingsScreen());
    expect(find.text('Not set'), findsOneWidget);
  });

  testWidgets('choosing a method override, then back to recommended', (
    tester,
  ) async {
    final c = await pump(tester, const SettingsScreen());
    await c.read(prayerSettingsProvider.notifier).chooseCity(lahore);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Calculation method'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Egyptian'));
    await tester.pumpAndSettle();
    expect(
      c.read(prayerSettingsProvider).requireValue.method,
      PrayerMethod.egyptian,
    );
    expect(find.text('Egyptian'), findsOneWidget);

    await tester.tap(find.text('Calculation method'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Recommended for Pakistan (Karachi)'));
    await tester.pumpAndSettle();
    expect(
      c.read(prayerSettingsProvider).requireValue.methodIsRecommended,
      isTrue,
    );
  });

  testWidgets('city picker searches and choosing turns auto-detect off', (
    tester,
  ) async {
    final c = await pump(tester, const CityPickerScreen());
    await c.read(prayerSettingsProvider.notifier).setAutoDetect(true);

    expect(find.text('Use my current location'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'sao');
    await tester.pumpAndSettle();
    expect(find.text('São Paulo'), findsOneWidget);
    expect(find.text('Karachi'), findsNothing);

    await tester.tap(find.text('São Paulo'));
    await tester.pumpAndSettle();
    final s = c.read(prayerSettingsProvider).requireValue;
    expect(s.location!.label, 'São Paulo, Brazil');
    expect(s.autoDetect, isFalse);
  });

  testWidgets(
    'auto-detect switch shows progress and ignores taps while GPS works',
    (tester) async {
      final gps = FakeLocationService(LocationUnavailable())
        ..pending = Completer<LocationResult>();
      await pump(tester, const SettingsScreen(), location: gps);

      // The auto-detect row's own switch (Notifications has switches too).
      Finder autoDetect(Type type) => find.descendant(
        of: find
            .ancestor(
              of: find.text('Detect my location automatically'),
              matching: find.byType(Row),
            )
            .first,
        matching: find.byType(type),
      );
      await tester.tap(autoDetect(Switch));
      await tester.pump();
      expect(autoDetect(CircularProgressIndicator), findsOneWidget);
      expect(autoDetect(Switch), findsNothing);

      gps.pending!.complete(LocationUnavailable());
      await tester.pumpAndSettle();
      expect(autoDetect(Switch), findsOneWidget);
      expect(gps.calls, [true]);
    },
  );

  testWidgets('two quick taps in the city picker close only the picker', (
    tester,
  ) async {
    final slow = _SlowSettings();
    await pump(
      tester,
      const CityPickerScreen(),
      settings: () => slow,
      underAnotherPage: true,
    );
    await tester.enterText(find.byType(TextField), 'a');
    await tester.pumpAndSettle();
    final cities = find.descendant(
      of: find.byType(ListView),
      matching: find.byType(ListTile),
    );
    expect(cities, findsAtLeastNWidgets(2));

    await tester.tap(cities.at(0));
    await tester.tap(cities.at(1));
    for (final gate in slow.gates) {
      gate.complete();
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.text('Page below'), findsOneWidget);
  });

  testWidgets('use my current location ignores a second tap while GPS works', (
    tester,
  ) async {
    final gps = FakeLocationService(LocationUnavailable())
      ..pending = Completer<LocationResult>();
    await pump(tester, const CityPickerScreen(), location: gps);

    await tester.tap(find.text('Use my current location'));
    await tester.pump();
    await tester.tap(find.text('Use my current location'));
    await tester.pump();
    expect(gps.calls, [true]);

    gps.pending!.complete(LocationUnavailable());
    await tester.pumpAndSettle();
  });
}
