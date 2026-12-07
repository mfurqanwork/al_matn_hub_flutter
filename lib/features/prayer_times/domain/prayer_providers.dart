import 'package:flutter/material.dart' show DateUtils;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import 'prayer_schedule.dart';
import 'prayer_settings.dart';

/// Ticks once a second so countdowns stay live.
final clockProvider = StreamProvider<DateTime>(
  (ref) => Stream.periodic(const Duration(seconds: 1), (_) => DateTime.now()),
);

final nowProvider = Provider<DateTime>(
  (ref) => ref.watch(clockProvider).value ?? DateTime.now(),
);

/// The city-local calendar date. Changes only at the city's midnight, so the
/// schedules below aren't recomputed on every clock tick.
final cityDateProvider = Provider<DateTime?>((ref) {
  final zoneName = ref.watch(
    prayerSettingsProvider.select((s) => s.value?.location?.timezone),
  );
  if (zoneName == null) return null;
  final zone = tz.getLocation(zoneName);
  return ref.watch(
    nowProvider.select((now) {
      final local = tz.TZDateTime.from(now, zone);
      return DateTime(local.year, local.month, local.day);
    }),
  );
});

/// The phone's own calendar date, for when no city is set.
final deviceDateProvider = Provider<DateTime>(
  (ref) => ref.watch(
    nowProvider.select((now) {
      final local = now.toLocal();
      return DateTime(local.year, local.month, local.day);
    }),
  ),
);

/// Yesterday, today and tomorrow for the current location; null until a
/// location is set.
final _prayerDaysProvider = Provider<List<PrayerDay>?>((ref) {
  final settings = ref.watch(prayerSettingsProvider).value;
  final location = settings?.location;
  final date = ref.watch(cityDateProvider);
  if (settings == null || location == null || date == null) return null;
  return computePrayerDaysAround(
    location: location,
    method: settings.method,
    asr: settings.asr,
    date: date,
  );
});

/// The week the Prayer Times page swipes through: 3 days before the city
/// date, the city date, and 3 after. Null until a location is set.
final prayerWeekProvider = Provider<List<PrayerDay>?>((ref) {
  final settings = ref.watch(prayerSettingsProvider).value;
  final location = settings?.location;
  final date = ref.watch(cityDateProvider);
  if (settings == null || location == null || date == null) return null;
  return computePrayerDays(
    location: location,
    method: settings.method,
    asr: settings.asr,
    from: DateTime(date.year, date.month, date.day - 3),
    count: 7,
  );
});

/// Every day of one calendar month, for the Monthly Timetable. Depends on the
/// settings only, so clock ticks never recompute it.
final prayerMonthProvider =
    Provider.family<List<PrayerDay>?, ({int year, int month})>((ref, key) {
      final settings = ref.watch(prayerSettingsProvider).value;
      final location = settings?.location;
      if (settings == null || location == null) return null;
      return computePrayerDays(
        location: location,
        method: settings.method,
        asr: settings.asr,
        from: DateTime(key.year, key.month),
        count: DateUtils.getDaysInMonth(key.year, key.month),
      );
    });

/// The next six times for Home's carousel, Sunrise and Qiyam included.
final upcomingTimesProvider = Provider<List<UpcomingTime>?>((ref) {
  final days = ref.watch(_prayerDaysProvider);
  if (days == null) return null;
  return upcomingTimes(days, ref.watch(nowProvider));
});

/// The five times before now for Home's carousel, the one in progress last.
final recentTimesProvider = Provider<List<PastTime>?>((ref) {
  final days = ref.watch(_prayerDaysProvider);
  if (days == null) return null;
  return recentTimes(days, ref.watch(nowProvider));
});

/// Today's times in the location's own time zone; null until a location is set.
final todayPrayersProvider = Provider<PrayerDay?>(
  (ref) => ref.watch(_prayerDaysProvider)?[1],
);

final nextPrayerProvider = Provider<NextPrayer?>((ref) {
  final days = ref.watch(_prayerDaysProvider);
  if (days == null) return null;
  return nextPrayerAmong(days, ref.watch(nowProvider));
});
