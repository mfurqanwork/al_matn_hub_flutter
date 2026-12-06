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
final _cityDateProvider = Provider<DateTime?>((ref) {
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

/// Yesterday, today and tomorrow for the current location; null until a
/// location is set.
final _prayerDaysProvider = Provider<List<PrayerDay>?>((ref) {
  final settings = ref.watch(prayerSettingsProvider).value;
  final location = settings?.location;
  final date = ref.watch(_cityDateProvider);
  if (settings == null || location == null || date == null) return null;
  return computePrayerDaysAround(
    location: location,
    method: settings.method,
    asr: settings.asr,
    date: date,
  );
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
