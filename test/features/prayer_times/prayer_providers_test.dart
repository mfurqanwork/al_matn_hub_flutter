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

void main() {
  setUpAll(tzdata.initializeTimeZones);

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
    expect(c.read(todayPrayersProvider)!.times.length, 6);
  });

  test('no location gives null providers', () async {
    final c = await container(null);
    expect(c.read(nextPrayerProvider), isNull);
    expect(c.read(todayPrayersProvider), isNull);
  });
}
