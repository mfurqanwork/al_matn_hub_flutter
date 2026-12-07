import 'package:adhan_dart/adhan_dart.dart';
import 'package:timezone/timezone.dart' as tz;

import 'prayer_location.dart';
import 'prayer_method.dart';

/// The seven times shown on the Prayer Times page. Sunrise and Qiyam (the
/// start of the last third of the night) are not prayers.
enum PrayerSlot {
  fajr('Fajr'),
  sunrise('Sunrise'),
  dhuhr('Dhuhr'),
  asr('Asr'),
  maghrib('Maghrib'),
  isha('Isha'),

  /// The night after this day's Isha, so it falls on the next calendar date.
  qiyam('Qiyam');

  const PrayerSlot(this.label);

  final String label;

  bool get isPrayer => this != sunrise && this != qiyam;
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
}) => computePrayerDays(
  location: location,
  method: method,
  asr: asr,
  from: DateTime(date.year, date.month, date.day - 1),
  count: 3,
);

/// [count] consecutive city-local days starting on the calendar date [from].
List<PrayerDay> computePrayerDays({
  required PrayerLocation location,
  required PrayerMethod method,
  required AsrMadhab asr,
  required DateTime from,
  required int count,
}) {
  final zone = tz.getLocation(location.timezone);
  return [
    for (var offset = 0; offset < count; offset++)
      _dayOffset(location, method, asr, zone, from, offset),
  ];
}

/// One time on Home's carousel, with the time before it so a ring can show
/// how much of the wait has passed.
class UpcomingTime {
  const UpcomingTime({
    required this.slot,
    required this.time,
    required this.previous,
  });

  final PrayerSlot slot;
  final tz.TZDateTime time;
  final tz.TZDateTime previous;
}

/// A time that has already begun.
typedef PastTime = ({PrayerSlot slot, tz.TZDateTime time});

/// Every time across [days], every slot included, in time order.
List<PastTime> _timeline(List<PrayerDay> days) => [
  for (final day in days)
    for (final e in day.times.entries) (slot: e.key, time: e.value),
]..sort((a, b) => a.time.compareTo(b.time));

/// The next [count] times after [now] across [days], every slot included, in
/// time order. Pass yesterday, today and tomorrow: last night's Qiyam (and,
/// far north, Isha) falls after midnight.
List<UpcomingTime> upcomingTimes(
  List<PrayerDay> days,
  DateTime now, {
  int count = 6,
}) {
  final all = _timeline(days);
  final firstAhead = all.indexWhere((e) => e.time.isAfter(now));
  if (firstAhead < 0) return const [];
  return [
    for (var i = firstAhead; i < all.length && i < firstAhead + count; i++)
      UpcomingTime(
        slot: all[i].slot,
        time: all[i].time,
        previous: i > 0 ? all[i - 1].time : all[i].time,
      ),
  ];
}

/// The last [count] times that began at or before [now] across [days],
/// oldest first: the last one is the time in progress.
List<PastTime> recentTimes(
  List<PrayerDay> days,
  DateTime now, {
  int count = 5,
}) {
  final past = _timeline(days).where((e) => !e.time.isAfter(now)).toList();
  return past.sublist(past.length - count.clamp(0, past.length));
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
  // The last third counts the night from Maghrib; where Isha's twilight runs
  // late (high latitudes in summer) it can start before Isha. Never show
  // Qiyam ahead of Isha.
  final lastThird = SunnahTimes(pt).lastThirdOfTheNight;
  final qiyam = lastThird.isBefore(pt.isha) ? pt.isha : lastThird;
  return PrayerDay(
    date: DateTime(year, month, day),
    times: {
      PrayerSlot.fajr: inZone(pt.fajr),
      PrayerSlot.sunrise: inZone(pt.sunrise),
      PrayerSlot.dhuhr: inZone(pt.dhuhr),
      PrayerSlot.asr: inZone(pt.asr),
      PrayerSlot.maghrib: inZone(pt.maghrib),
      PrayerSlot.isha: inZone(pt.isha),
      PrayerSlot.qiyam: inZone(qiyam),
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
