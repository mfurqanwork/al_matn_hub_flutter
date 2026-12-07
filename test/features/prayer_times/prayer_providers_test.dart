import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_location.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_providers.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_schedule.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'prayer_schedule_test.dart' show lahore;

class _FixedSettings extends PrayerSettingsNotifier {
  _FixedSettings(this.location);
  final PrayerLocation? location;

  @override
  Future<PrayerSettings> build() async => PrayerSettings(location: location);
}

Future<ProviderContainer> container(PrayerLocation? location) async {
  final c = ProviderContainer(
    overrides: [
      nowProvider.overrideWithValue(DateTime.utc(2026, 12, 6, 6)),
      prayerSettingsProvider.overrideWith(() => _FixedSettings(location)),
    ],
  );
  addTearDown(c.dispose);
  await c.read(prayerSettingsProvider.future);
  return c;
}

class _Now extends Notifier<DateTime> {
  @override
  DateTime build() => DateTime.utc(2026, 12, 6, 6);

  void set(DateTime t) => state = t;
}

final _testNow = NotifierProvider<_Now, DateTime>(_Now.new);

Future<ProviderContainer> tickingContainer(PrayerLocation location) async {
  final c = ProviderContainer(
    overrides: [
      nowProvider.overrideWith((ref) => ref.watch(_testNow)),
      prayerSettingsProvider.overrideWith(() => _FixedSettings(location)),
    ],
  );
  addTearDown(c.dispose);
  await c.read(prayerSettingsProvider.future);
  return c;
}

void main() {
  setUpAll(tzdata.initializeTimeZones);

  test("today's times are not recomputed on every clock tick", () async {
    final c = await tickingContainer(lahore);
    final sub = c.listen(todayPrayersProvider, (_, _) {});
    addTearDown(sub.close);
    final first = c.read(todayPrayersProvider);
    c.read(_testNow.notifier).set(DateTime.utc(2026, 12, 6, 6, 0, 1));
    expect(identical(c.read(todayPrayersProvider), first), isTrue);
  });

  test("today's times move on at the city's midnight", () async {
    final c = await tickingContainer(lahore);
    final sub = c.listen(todayPrayersProvider, (_, _) {});
    addTearDown(sub.close);
    expect(c.read(todayPrayersProvider)!.date, DateTime(2026, 12, 6));
    // 19:00 UTC is midnight in Lahore (UTC+5).
    c.read(_testNow.notifier).set(DateTime.utc(2026, 12, 6, 19, 0, 1));
    expect(c.read(todayPrayersProvider)!.date, DateTime(2026, 12, 7));
  });

  test('next prayer countdown still follows the clock', () async {
    final c = await tickingContainer(lahore);
    final before = c.read(nextPrayerProvider)!;
    c.read(_testNow.notifier).set(DateTime.utc(2026, 12, 6, 6, 0, 30));
    final after = c.read(nextPrayerProvider)!;
    expect(after.time, before.time);
    expect(before.remaining - after.remaining, const Duration(seconds: 30));
  });

  test('next prayer matches computeNextPrayer for the same inputs', () async {
    final c = await container(lahore);
    final settings = c.read(prayerSettingsProvider).requireValue;
    final expected = computeNextPrayer(
      location: lahore,
      method: settings.method,
      asr: settings.asr,
      now: DateTime.utc(2026, 12, 6, 6),
    );
    final next = c.read(nextPrayerProvider)!;
    expect(next.slot, expected.slot);
    expect(next.time, expected.time);
    expect(c.read(todayPrayersProvider)!.times.length, 7);
  });

  test('no location gives null providers', () async {
    final c = await container(null);
    expect(c.read(nextPrayerProvider), isNull);
    expect(c.read(todayPrayersProvider), isNull);
    expect(c.read(prayerWeekProvider), isNull);
    expect(c.read(upcomingTimesProvider), isNull);
    expect(c.read(recentTimesProvider), isNull);
    expect(c.read(cityDateProvider), isNull);
  });

  test('the week runs from 3 days before the city date', () async {
    final c = await container(lahore);
    final week = c.read(prayerWeekProvider)!;
    expect(week.length, 7);
    expect(week[3].date, DateTime(2026, 12, 6));
    expect(week.first.date, DateTime(2026, 12, 3));
    expect(c.read(cityDateProvider), DateTime(2026, 12, 6));
  });

  test("the week moves on at the city's midnight", () async {
    final c = await tickingContainer(lahore);
    final sub = c.listen(prayerWeekProvider, (_, _) {});
    addTearDown(sub.close);
    c.read(_testNow.notifier).set(DateTime.utc(2026, 12, 6, 19, 0, 1));
    expect(c.read(prayerWeekProvider)![3].date, DateTime(2026, 12, 7));
  });

  test('a month has all its days', () async {
    final c = await container(lahore);
    final feb = c.read(prayerMonthProvider((year: 2026, month: 2)))!;
    expect(feb.length, 28);
    expect(feb.first.date, DateTime(2026, 2, 1));
    expect(feb.last.date, DateTime(2026, 2, 28));
  });

  test('a month is not recomputed on clock ticks', () async {
    final c = await tickingContainer(lahore);
    const key = (year: 2026, month: 12);
    final sub = c.listen(prayerMonthProvider(key), (_, _) {});
    addTearDown(sub.close);
    final first = c.read(prayerMonthProvider(key));
    c.read(_testNow.notifier).set(DateTime.utc(2026, 12, 6, 19, 0, 1));
    expect(identical(c.read(prayerMonthProvider(key)), first), isTrue);
  });

  test('upcoming times start with the next time after now', () async {
    final c = await container(lahore);
    // 06:00 UTC = 11:00 in Lahore: Dhuhr next.
    final up = c.read(upcomingTimesProvider)!;
    expect(up.length, 6);
    expect(up.first.slot, PrayerSlot.dhuhr);
  });

  test('recent times end with the time in progress', () async {
    final c = await container(lahore);
    // 11:00 in Lahore: Sunrise has begun, Dhuhr has not.
    final recent = c.read(recentTimesProvider)!;
    expect(recent.length, 5);
    expect(recent.last.slot, PrayerSlot.sunrise);
  });
}
