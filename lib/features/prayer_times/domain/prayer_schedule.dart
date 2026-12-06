import 'package:adhan_dart/adhan_dart.dart';
import 'package:timezone/timezone.dart' as tz;

import 'prayer_location.dart';
import 'prayer_method.dart';

/// The six times shown on the Prayer Times page. Sunrise is not a prayer.
enum PrayerSlot {
  fajr('Fajr'),
  sunrise('Sunrise'),
  dhuhr('Dhuhr'),
  asr('Asr'),
  maghrib('Maghrib'),
  isha('Isha');

  const PrayerSlot(this.label);

  final String label;

  bool get isPrayer => this != sunrise;
}

/// One city-local day of prayer times, each in the city's time zone.
class PrayerDay {
  const PrayerDay({required this.date, required this.times});

  /// The city-local calendar date (time part is midnight).
  final DateTime date;
  final Map<PrayerSlot, tz.TZDateTime> times;
}

class NextPrayer {
  const NextPrayer({
    required this.slot,
    required this.time,
    required this.remaining,
  });

  final PrayerSlot slot;
  final tz.TZDateTime time;
  final Duration remaining;
}

PrayerDay computePrayerDay({
  required PrayerLocation location,
  required PrayerMethod method,
  required AsrMadhab asr,
  required DateTime now,
}) {
  final zone = tz.getLocation(location.timezone);
  final local = tz.TZDateTime.from(now, zone);
  return _dayFor(
    location,
    method,
    asr,
    zone,
    local.year,
    local.month,
    local.day,
  );
}

NextPrayer computeNextPrayer({
  required PrayerLocation location,
  required PrayerMethod method,
  required AsrMadhab asr,
  required DateTime now,
}) {
  final local = tz.TZDateTime.from(now, tz.getLocation(location.timezone));
  return nextPrayerAmong(
    computePrayerDaysAround(
      location: location,
      method: method,
      asr: asr,
      date: DateTime(local.year, local.month, local.day),
    ),
    now,
  );
}

/// Yesterday, today and tomorrow around the city-local [date], in that order.
List<PrayerDay> computePrayerDaysAround({
  required PrayerLocation location,
  required PrayerMethod method,
  required AsrMadhab asr,
  required DateTime date,
}) {
  final zone = tz.getLocation(location.timezone);
  return [
    for (final offset in const [-1, 0, 1])
      _dayOffset(location, method, asr, zone, date, offset),
  ];
}

PrayerDay _dayOffset(
  PrayerLocation location,
  PrayerMethod method,
  AsrMadhab asr,
  tz.Location zone,
  DateTime date,
  int offset,
) {
  final d = DateTime.utc(date.year, date.month, date.day + offset);
  return _dayFor(location, method, asr, zone, d.year, d.month, d.day);
}

/// The earliest prayer after [now] across [days]. At high latitudes
/// Maghrib/Isha can fall after local midnight, so the next prayer may belong
/// to yesterday's schedule; pass yesterday, today and tomorrow.
NextPrayer nextPrayerAmong(List<PrayerDay> days, DateTime now) {
  NextPrayer? best;
  for (final day in days) {
    for (final slot in PrayerSlot.values) {
      if (!slot.isPrayer) continue;
      final time = day.times[slot]!;
      if (time.isAfter(now) && (best == null || time.isBefore(best.time))) {
        best = NextPrayer(
          slot: slot,
          time: time,
          remaining: time.difference(now),
        );
      }
    }
  }
  return best!;
}

PrayerDay _dayFor(
  PrayerLocation location,
  PrayerMethod method,
  AsrMadhab asr,
  tz.Location zone,
  int year,
  int month,
  int day,
) {
  final coordinates = Coordinates(location.latitude, location.longitude);
  final params = method.parameters()
    ..madhab = asr.madhab
    ..highLatitudeRule = HighLatitudeRule.recommended(coordinates)
    ..polarCircleResolution = PolarCircleResolution.aqrabBalad;
  final pt = PrayerTimes(
    coordinates: coordinates,
    date: DateTime.utc(year, month, day),
    calculationParameters: params,
  );
  tz.TZDateTime inZone(DateTime t) => tz.TZDateTime.from(t, zone);
  return PrayerDay(
    date: DateTime(year, month, day),
    times: {
      PrayerSlot.fajr: inZone(pt.fajr),
      PrayerSlot.sunrise: inZone(pt.sunrise),
      PrayerSlot.dhuhr: inZone(pt.dhuhr),
      PrayerSlot.asr: inZone(pt.asr),
      PrayerSlot.maghrib: inZone(pt.maghrib),
      PrayerSlot.isha: inZone(pt.isha),
    },
  );
}

/// `in 1h 12m`, `in 12m`, `in 45s`.
String formatCountdown(Duration d) {
  if (d.isNegative) d = Duration.zero;
  final h = d.inHours;
  final m = d.inMinutes.remainder(60);
  if (h > 0) return 'in ${h}h ${m}m';
  if (m > 0) return 'in ${m}m';
  return 'in ${d.inSeconds}s';
}

/// `Times in Dubai time (GMT+4)` when the city's current UTC offset differs
/// from the phone's; null otherwise.
String? timezoneNote(PrayerLocation location, DateTime now) {
  final cityOffset = tz.TZDateTime.from(
    now,
    tz.getLocation(location.timezone),
  ).timeZoneOffset;
  if (cityOffset == now.toLocal().timeZoneOffset) return null;
  return 'Times in ${location.name} time (${_gmt(cityOffset)})';
}

String _gmt(Duration offset) {
  final sign = offset.isNegative ? '-' : '+';
  final abs = offset.abs();
  final h = abs.inHours;
  final m = abs.inMinutes.remainder(60);
  if (h == 0 && m == 0) return 'GMT';
  return m == 0 ? 'GMT$sign$h' : 'GMT$sign$h:${m.toString().padLeft(2, '0')}';
}
