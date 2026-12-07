import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_providers.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_settings.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/presentation/widgets/prayer_carousel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'prayer_schedule_test.dart' show lahore;
import 'prayer_times_screen_test.dart' show FixedSettings, app, usePhone;

Widget home(Widget child) => Scaffold(
  body: Padding(padding: const EdgeInsets.all(20), child: child),
);

class _Clock extends Notifier<DateTime> {
  @override
  DateTime build() => DateTime.utc(2026, 12, 6, 6);

  @override
  set state(DateTime value) => super.state = value;
}

final _clock = NotifierProvider<_Clock, DateTime>(_Clock.new);

void main() {
  setUpAll(tzdata.initializeTimeZones);

  testWidgets('the next time leads, with a ring and a countdown', (
    tester,
  ) async {
    usePhone(tester);
    // 06:00 UTC = 11:00 in Lahore; Dhuhr at 11:55.
    await tester.pumpWidget(
      app(home(const PrayerCarousel()), lahore, DateTime.utc(2026, 12, 6, 6)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Next'), findsOneWidget);
    expect(find.text('Dhuhr'), findsOneWidget);
    expect(find.text('-00:55:00'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    // The edge of the following card shows.
    expect(find.text('Asr'), findsOneWidget);
  });

  testWidgets('after Isha, Qiyam is next and Fajr follows', (tester) async {
    usePhone(tester);
    // 18:00 UTC = 23:00 in Lahore.
    await tester.pumpWidget(
      app(home(const PrayerCarousel()), lahore, DateTime.utc(2026, 12, 6, 18)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Qiyam'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^-0\d:\d\d:\d\d$')), findsOneWidget);
    expect(find.text('Fajr'), findsOneWidget);
  });

  testWidgets('swiping shows later times', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(
      app(home(const PrayerCarousel()), lahore, DateTime.utc(2026, 12, 6, 6)),
    );
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
      await tester.pumpAndSettle();
    }
    expect(find.text('Isha'), findsOneWidget);
  });

  testWidgets('a clock tick keeps the card the user swiped to', (tester) async {
    usePhone(tester);
    final c = ProviderContainer(
      overrides: [
        nowProvider.overrideWith((ref) => ref.watch(_clock)),
        prayerSettingsProvider.overrideWith(() => FixedSettings(lahore)),
      ],
    );
    addTearDown(c.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(home: home(const PrayerCarousel())),
      ),
    );
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
      await tester.pumpAndSettle();
    }
    expect(find.text('Isha'), findsOneWidget);

    c.read(_clock.notifier).state = DateTime.utc(2026, 12, 6, 6, 0, 1);
    await tester.pumpAndSettle();
    expect(find.text('Isha'), findsOneWidget);
    expect(find.text('Next'), findsNothing);
  });

  testWidgets('without a location invites the user to set one', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(
      app(home(const PrayerCarousel()), null, DateTime.utc(2026, 12, 6, 6)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Prayer Times'), findsOneWidget);
    expect(find.text('Tap to set your location'), findsOneWidget);
  });
}
