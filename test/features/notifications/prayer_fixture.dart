import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_location.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_method.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_schedule.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

const bahawalpur = PrayerLocation(
  name: 'Bahawalpur',
  countryCode: 'PK',
  countryName: 'Pakistan',
  latitude: 29.3956,
  longitude: 71.6836,
  timezone: 'Asia/Karachi',
  fromGps: false,
);

const london = PrayerLocation(
  name: 'London',
  countryCode: 'GB',
  countryName: 'United Kingdom',
  latitude: 51.5072,
  longitude: -0.1276,
  timezone: 'Europe/London',
  fromGps: false,
);

bool _tzReady = false;
void ensureTimeZones() {
  if (_tzReady) return;
  tzdata.initializeTimeZones();
  _tzReady = true;
}

/// 8 city days from 2026-12-07, as the app computes them for alerts.
List<PrayerDay> fixtureDays([PrayerLocation location = bahawalpur]) {
  ensureTimeZones();
  return computePrayerDays(
    location: location,
    method: PrayerMethod.karachi,
    asr: AsrMadhab.standard,
    from: DateTime(2026, 12, 7),
    count: 8,
  );
}

/// 2026-12-07 10:00 in Bahawalpur (05:00 UTC).
DateTime fixtureNow() {
  ensureTimeZones();
  return tz.TZDateTime(tz.getLocation('Asia/Karachi'), 2026, 12, 7, 10);
}
