import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'prayer_schedule.dart';
import 'prayer_settings.dart';

/// Ticks once a second so countdowns stay live.
final clockProvider = StreamProvider<DateTime>(
  (ref) => Stream.periodic(const Duration(seconds: 1), (_) => DateTime.now()),
);

final nowProvider = Provider<DateTime>(
  (ref) => ref.watch(clockProvider).value ?? DateTime.now(),
);

/// Today's times in the location's own time zone; null until a location is set.
final todayPrayersProvider = Provider<PrayerDay?>((ref) {
  final settings = ref.watch(prayerSettingsProvider).value;
  final location = settings?.location;
  if (settings == null || location == null) return null;
  return computePrayerDay(
    location: location,
    method: settings.method,
    asr: settings.asr,
    now: ref.watch(nowProvider),
  );
});

final nextPrayerProvider = Provider<NextPrayer?>((ref) {
  final settings = ref.watch(prayerSettingsProvider).value;
  final location = settings?.location;
  if (settings == null || location == null) return null;
  return computeNextPrayer(
    location: location,
    method: settings.method,
    asr: settings.asr,
    now: ref.watch(nowProvider),
  );
});
