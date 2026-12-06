import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_location.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_providers.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_settings.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/presentation/screens/prayer_times_screen.dart';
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

Widget app(Widget child, PrayerLocation? location, DateTime now) =>
    ProviderScope(
      overrides: [
        nowProvider.overrideWithValue(now),
        prayerSettingsProvider.overrideWith(() => FixedSettings(location)),
      ],
      child: MaterialApp(home: child),
    );

void main() {
  setUpAll(tzdata.initializeTimeZones);

  testWidgets('shows all six times, the location and the method', (
    tester,
  ) async {
    // 06:00 UTC = 11:00 in Lahore: Fajr and Sunrise passed, Dhuhr next.
    await tester.pumpWidget(
      app(const PrayerTimesScreen(), lahore, DateTime.utc(2026, 12, 6, 6)),
    );
    await tester.pumpAndSettle();

    for (final name in ['Fajr', 'Sunrise', 'Dhuhr', 'Asr', 'Maghrib', 'Isha']) {
      expect(find.text(name), findsOneWidget);
    }
    expect(find.text('Lahore, Pakistan'), findsOneWidget);
    expect(find.text('Karachi method · Hanafi Asr'), findsOneWidget);
    expect(find.textContaining('· in 55m'), findsOneWidget);
    // Only Fajr is ticked: Sunrise never is.
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
  });

  testWidgets("after isha shows tomorrow's fajr", (tester) async {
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

  testWidgets('without a location asks the user to set one', (tester) async {
    await tester.pumpWidget(
      app(const PrayerTimesScreen(), null, DateTime.utc(2026, 12, 6, 6)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Set your location for prayer times'), findsOneWidget);
    expect(find.text('Choose city'), findsOneWidget);
  });
}
