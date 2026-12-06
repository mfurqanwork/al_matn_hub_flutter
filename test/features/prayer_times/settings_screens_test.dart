import 'package:al_matn_hub_flutter/features/prayer_times/data/city_repository.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_method.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_settings.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/presentation/screens/city_picker_screen.dart';
import 'package:al_matn_hub_flutter/features/settings/presentation/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'city_repository_test.dart' show citiesTsv, countriesTsv;
import 'prayer_schedule_test.dart' show lahore;

Future<ProviderContainer> pump(WidgetTester tester, Widget screen) async {
  final c = ProviderContainer(
    overrides: [
      cityRepositoryProvider.overrideWith(
        (ref) async => CityRepository.parse(citiesTsv, countriesTsv),
      ),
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
  return c;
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
    expect(find.text('City data © GeoNames (CC BY 4.0)'), findsOneWidget);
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
}
