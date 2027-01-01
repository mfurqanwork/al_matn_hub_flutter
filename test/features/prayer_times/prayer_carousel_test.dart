import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_providers.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_settings.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/presentation/widgets/prayer_carousel.dart';
import 'package:al_matn_hub_flutter/core/widgets/app_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'prayer_schedule_test.dart' show lahore;
import 'prayer_times_screen_test.dart'
    show FixedSettings, app, dhuhrMasjid, usePhone;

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

  testWidgets('cards are compact: two fit across a phone', (tester) async {
    usePhone(tester);
    // 07:30 UTC = 12:30 in Lahore: Dhuhr has begun, Asr is next.
    await tester.pumpWidget(
      app(
        home(const PrayerCarousel()),
        lahore,
        DateTime.utc(2026, 12, 6, 7, 30),
      ),
    );
    await tester.pumpAndSettle();
    final carousel = tester.getSize(find.byType(PageView)).width;
    final card = tester.getSize(find.byKey(const ValueKey('prayer-card-2')));
    expect(card.width, lessThan(carousel / 2));
    expect(card.height, lessThan(120));
  });

  testWidgets('the countdown sits beside the time, not below it', (
    tester,
  ) async {
    usePhone(tester);
    // 11:00 in Lahore: Dhuhr next, at 11:55.
    await tester.pumpWidget(
      app(home(const PrayerCarousel()), lahore, DateTime.utc(2026, 12, 6, 6)),
    );
    await tester.pumpAndSettle();
    final countdown = tester.getBottomRight(find.text('-00:55:00'));
    final time = tester.getBottomRight(
      find.descendant(
        of: find.byKey(const ValueKey('prayer-card-2')),
        matching: find.textContaining(RegExp(r'^\d{1,2}:\d\d [AP]M$')),
      ),
    );
    expect(countdown.dy, closeTo(time.dy, 2));
    expect(countdown.dx, greaterThan(time.dx));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the current prayer is Now and the next one counts down', (
    tester,
  ) async {
    usePhone(tester);
    // 07:30 UTC = 12:30 in Lahore: Dhuhr (11:55) has begun, Asr is next.
    await tester.pumpWidget(
      app(
        home(const PrayerCarousel()),
        lahore,
        DateTime.utc(2026, 12, 6, 7, 30),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Now'), findsOneWidget);
    expect(find.text('Dhuhr'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    expect(find.text('Asr'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^-0\d:\d\d:\d\d$')), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    // Now comes first, on the left.
    expect(
      tester.getTopLeft(find.text('Dhuhr')).dx,
      lessThan(tester.getTopLeft(find.text('Asr')).dx),
    );
  });

  testWidgets('between Sunrise and Dhuhr there is no Now card', (tester) async {
    usePhone(tester);
    // 06:00 UTC = 11:00 in Lahore; Dhuhr at 11:55.
    await tester.pumpWidget(
      app(home(const PrayerCarousel()), lahore, DateTime.utc(2026, 12, 6, 6)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Now'), findsNothing);
    // Sunrise, the time in progress, is first; it is not a prayer.
    expect(find.text('Sunrise'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    expect(find.text('Dhuhr'), findsOneWidget);
    expect(find.text('-00:55:00'), findsOneWidget);
  });

  testWidgets('after Isha, Isha is Now and Qiyam is next', (tester) async {
    usePhone(tester);
    // 18:00 UTC = 23:00 in Lahore.
    await tester.pumpWidget(
      app(home(const PrayerCarousel()), lahore, DateTime.utc(2026, 12, 6, 18)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Isha'), findsOneWidget);
    expect(find.text('Qiyam'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^-0\d:\d\d:\d\d$')), findsOneWidget);
  });

  testWidgets('opens at the time in progress; earlier ones are a swipe back', (
    tester,
  ) async {
    usePhone(tester);
    // 12:30 in Lahore: Dhuhr in progress, Fajr and Sunrise before it.
    await tester.pumpWidget(
      app(
        home(const PrayerCarousel()),
        lahore,
        DateTime.utc(2026, 12, 6, 7, 30),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('prayer-card-2'))).dx,
      tester.getTopLeft(find.byType(PageView)).dx,
    );
    expect(find.text('Fajr'), findsNothing);
    await tester.dragUntilVisible(
      find.text('Fajr'),
      find.byType(PageView),
      const Offset(150, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('Fajr'), findsOneWidget);
  });

  testWidgets('swiping shows later times', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(
      app(home(const PrayerCarousel()), lahore, DateTime.utc(2026, 12, 6, 6)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Isha'), findsNothing);
    await tester.dragUntilVisible(
      find.text('Isha'),
      find.byType(PageView),
      const Offset(-150, 0),
    );
    await tester.pumpAndSettle();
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
    await tester.dragUntilVisible(
      find.text('Isha'),
      find.byType(PageView),
      const Offset(-150, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('Next'), findsNothing);

    c.read(_clock.notifier).state = DateTime.utc(2026, 12, 6, 6, 0, 1);
    await tester.pumpAndSettle();
    expect(find.text('Isha'), findsOneWidget);
    expect(find.text('Next'), findsNothing);
  });

  testWidgets('the cards follow the clock to a new prayer and a new day', (
    tester,
  ) async {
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
    expect(find.text('Next').hitTestable(), findsOneWidget);

    // 17:30 in Lahore: Maghrib is in progress.
    c.read(_clock.notifier).state = DateTime.utc(2026, 12, 6, 12, 30);
    await tester.pumpAndSettle();
    expect(find.text('Now').hitTestable(), findsOneWidget);
    expect(find.text('Maghrib').hitTestable(), findsOneWidget);

    // Past the next Fajr: the new prayer day opens at its Fajr.
    c.read(_clock.notifier).state = DateTime.utc(2026, 12, 7, 1);
    await tester.pumpAndSettle();
    expect(find.text('Now').hitTestable(), findsOneWidget);
    expect(find.text('Fajr').hitTestable(), findsOneWidget);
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

  testWidgets('carousel shows masjid line when enabled', (tester) async {
    usePhone(tester);
    // 12:30 in Lahore on Sunday 6 December: Dhuhr in progress.
    await tester.pumpWidget(
      app(
        home(const PrayerCarousel()),
        lahore,
        DateTime.utc(2026, 12, 6, 7, 30),
        masjid: dhuhrMasjid,
      ),
    );
    await tester.pumpAndSettle();
    final line = find.descendant(
      of: find.byKey(const ValueKey('prayer-card-2')),
      matching: find.text('1:30 PM'),
    );
    expect(line, findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) => w is AppIcon && w.icon == AppIcons.mosque && w.size == 16,
      ),
      findsOneWidget,
    );
  });

  testWidgets('masjid off hides line and alerts but keeps times', (
    tester,
  ) async {
    usePhone(tester);
    await tester.pumpWidget(
      app(
        home(const PrayerCarousel()),
        lahore,
        DateTime.utc(2026, 12, 6, 7, 30),
        masjid: dhuhrMasjid.copyWith(enabled: false),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('1:30 PM'), findsNothing);
    expect(
      find.byWidgetPredicate(
        (w) => w is AppIcon && w.icon == AppIcons.mosque && w.size == 16,
      ),
      findsNothing,
    );
  });

  testWidgets("friday card reads Jumu'ah", (tester) async {
    usePhone(tester);
    // 12:30 in Lahore on Friday 11 December.
    await tester.pumpWidget(
      app(
        home(const PrayerCarousel()),
        lahore,
        DateTime.utc(2026, 12, 11, 7, 30),
        masjid: dhuhrMasjid,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text("Jumu'ah"), findsOneWidget);
    expect(find.text('Dhuhr'), findsNothing);
    expect(find.text('1:15 PM'), findsOneWidget);
  });
}
