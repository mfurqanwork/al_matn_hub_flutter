import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_location.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_method.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_schedule.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

const lahore = PrayerLocation(
  name: 'Lahore',
  countryCode: 'PK',
  countryName: 'Pakistan',
  latitude: 31.5497,
  longitude: 74.3436,
  timezone: 'Asia/Karachi',
  fromGps: false,
);
const dubai = PrayerLocation(
  name: 'Dubai',
  countryCode: 'AE',
  countryName: 'United Arab Emirates',
  latitude: 25.0772,
  longitude: 55.3093,
  timezone: 'Asia/Dubai',
  fromGps: false,
);
const tromso = PrayerLocation(
  name: 'Tromsø',
  countryCode: 'NO',
  countryName: 'Norway',
  latitude: 69.6496,
  longitude: 18.9560,
  timezone: 'Europe/Oslo',
  fromGps: false,
);

PrayerDay dayFor(
  PrayerLocation loc,
  DateTime now, {
  AsrMadhab asr = AsrMadhab.standard,
}) => computePrayerDay(
  location: loc,
  method: recommendedMethodFor(loc.countryCode),
  asr: asr,
  now: now,
);

NextPrayer nextFor(PrayerLocation loc, DateTime now) => computeNextPrayer(
  location: loc,
  method: recommendedMethodFor(loc.countryCode),
  asr: recommendedAsrFor(loc.countryCode),
  now: now,
);

void main() {
  setUpAll(tzdata.initializeTimeZones);

  test('recommended defaults', () {
    expect(recommendedMethodFor('PK'), PrayerMethod.karachi);
    expect(recommendedMethodFor('SA'), PrayerMethod.ummAlQura);
    expect(recommendedMethodFor('AE'), PrayerMethod.dubai);
    expect(recommendedMethodFor('EG'), PrayerMethod.egyptian);
    expect(recommendedMethodFor('TR'), PrayerMethod.turkiye);
    expect(recommendedMethodFor('US'), PrayerMethod.northAmerica);
    expect(recommendedMethodFor('MY'), PrayerMethod.singapore);
    expect(recommendedMethodFor('GB'), PrayerMethod.muslimWorldLeague);
    expect(recommendedAsrFor('PK'), AsrMadhab.hanafi);
    expect(recommendedAsrFor('TR'), AsrMadhab.hanafi);
    expect(recommendedAsrFor('SA'), AsrMadhab.standard);
  });

  test('times are ordered', () {
    final t = dayFor(lahore, DateTime.utc(2026, 12, 6, 6)).times;
    final order = [
      PrayerSlot.fajr,
      PrayerSlot.sunrise,
      PrayerSlot.dhuhr,
      PrayerSlot.asr,
      PrayerSlot.maghrib,
      PrayerSlot.isha,
    ];
    for (var i = 1; i < order.length; i++) {
      expect(
        t[order[i - 1]]!.isBefore(t[order[i]]!),
        isTrue,
        reason: '${order[i - 1]} before ${order[i]}',
      );
    }
  });

  test("times are in the city's zone", () {
    final t = dayFor(dubai, DateTime.utc(2026, 12, 6, 6)).times;
    for (final time in t.values) {
      expect(time.timeZoneOffset, const Duration(hours: 4));
      expect(time.location.name, 'Asia/Dubai');
    }
  });

  test('Lahore dhuhr is near noon', () {
    final dhuhr = dayFor(
      lahore,
      DateTime.utc(2026, 12, 6, 6),
    ).times[PrayerSlot.dhuhr]!;
    expect(dhuhr.hour, anyOf(11, 12));
  });

  test('hanafi asr is later than standard', () {
    final now = DateTime.utc(2026, 12, 6, 6);
    final std = dayFor(lahore, now).times[PrayerSlot.asr]!;
    final hanafi = dayFor(
      lahore,
      now,
      asr: AsrMadhab.hanafi,
    ).times[PrayerSlot.asr]!;
    expect(hanafi.isAfter(std), isTrue);
  });

  test("uses the city's local date, not the device's", () {
    // 00:30 on Dec 7 in Karachi, 23:30 on Dec 6 in Dubai.
    final now = DateTime.utc(2026, 12, 6, 19, 30);
    final d = dayFor(dubai, now).date;
    final l = dayFor(lahore, now).date;
    expect([d.year, d.month, d.day], [2026, 12, 6]);
    expect([l.year, l.month, l.day], [2026, 12, 7]);
  });

  test("next prayer before fajr is today's fajr", () {
    final karachi = tz.getLocation('Asia/Karachi');
    final now = tz.TZDateTime(karachi, 2026, 12, 6, 3);
    final next = nextFor(lahore, now);
    expect(next.slot, PrayerSlot.fajr);
    expect([next.time.year, next.time.month, next.time.day], [2026, 12, 6]);
  });

  test("next prayer after isha is tomorrow's fajr", () {
    final karachi = tz.getLocation('Asia/Karachi');
    final now = tz.TZDateTime(karachi, 2026, 12, 6, 23);
    final next = nextFor(lahore, now);
    expect(next.slot, PrayerSlot.fajr);
    expect([next.time.year, next.time.month, next.time.day], [2026, 12, 7]);
    expect(next.remaining > Duration.zero, isTrue);
  });

  test('sunrise is never next', () {
    final fajr = dayFor(
      lahore,
      DateTime.utc(2026, 12, 6, 6),
    ).times[PrayerSlot.fajr]!;
    final next = nextFor(lahore, fajr.add(const Duration(minutes: 1)));
    expect(next.slot, PrayerSlot.dhuhr);
  });

  test('polar summer does not throw', () {
    final t = dayFor(tromso, DateTime.utc(2026, 6, 21, 12)).times;
    expect(t.length, 7);
    expect(t[PrayerSlot.dhuhr]!.isBefore(t[PrayerSlot.maghrib]!), isTrue);
  });

  test('a prayer after local midnight is still next', () {
    const reykjavik = PrayerLocation(
      name: 'Reykjavík',
      countryCode: 'IS',
      countryName: 'Iceland',
      latitude: 64.1355,
      longitude: -21.8954,
      timezone: 'Atlantic/Reykjavik',
      fromGps: false,
    );
    // Find the 21 June Maghrib, which falls after midnight local time.
    final june21 = dayFor(reykjavik, DateTime.utc(2026, 6, 21, 12));
    final maghrib = june21.times[PrayerSlot.maghrib]!;
    expect(maghrib.day, 22, reason: 'fixture: Maghrib after midnight');
    final next = nextFor(
      reykjavik,
      maghrib.subtract(const Duration(minutes: 2)),
    );
    expect(next.slot, PrayerSlot.maghrib);
    expect(next.time, maghrib);
  });

  test('polar times are ordered in summer and winter', () {
    for (final now in [
      DateTime.utc(2026, 6, 21, 12),
      DateTime.utc(2026, 12, 21, 12),
    ]) {
      final t = dayFor(tromso, now).times;
      final order = PrayerSlot.values.map((s) => t[s]!).toList();
      for (var i = 1; i < order.length; i++) {
        expect(
          order[i - 1].isBefore(order[i]),
          isTrue,
          reason:
              '$now: ${PrayerSlot.values[i - 1]} before ${PrayerSlot.values[i]}',
        );
      }
    }
  });

  test('formatCountdown', () {
    expect(
      formatCountdown(const Duration(hours: 1, minutes: 12, seconds: 5)),
      'in 1h 12m',
    );
    expect(formatCountdown(const Duration(minutes: 12, seconds: 59)), 'in 12m');
    expect(formatCountdown(const Duration(seconds: 45)), 'in 45s');
    expect(formatCountdown(const Duration(hours: 2)), 'in 2h 0m');
  });

  test('timezoneNote names the city and its offset', () {
    final now = DateTime.utc(2026, 12, 6, 6);
    if (now.toLocal().timeZoneOffset == const Duration(hours: 4)) return;
    final note = timezoneNote(dubai, now);
    expect(note, contains('Dubai'));
    expect(note, contains('GMT+4'));
  });

  test('timezoneNote is null when offsets match', () {
    final now = DateTime.utc(2026, 12, 6, 6);
    final offset = now.toLocal().timeZoneOffset;
    // A fixed-offset Etc zone with the machine's current offset, where one
    // exists (Etc/GMT signs are inverted).
    if (offset.inMinutes % 60 != 0) return;
    final h = offset.inHours;
    final name = h == 0 ? 'Etc/UTC' : 'Etc/GMT${h > 0 ? '-' : '+'}${h.abs()}';
    final here = PrayerLocation(
      name: 'Here',
      countryCode: 'XX',
      countryName: 'Here',
      latitude: 0,
      longitude: 0,
      timezone: name,
      fromGps: false,
    );
    expect(timezoneNote(here, now), isNull);
  });

  test('PrayerLocation json round-trips', () {
    expect(PrayerLocation.fromJson(lahore.toJson()), lahore);
    expect(lahore.label, 'Lahore, Pakistan');
  });

  group('Qiyam', () {
    test('is not a prayer and comes last', () {
      expect(PrayerSlot.qiyam.label, 'Qiyam');
      expect(PrayerSlot.qiyam.isPrayer, isFalse);
      expect(PrayerSlot.values.last, PrayerSlot.qiyam);
    });

    test("falls in the night after that day's Isha", () {
      final days = daysFor(bahawalpur, DateTime(2026, 12, 7), 2);
      final qiyam = days[0].times[PrayerSlot.qiyam]!;
      expect(qiyam.isAfter(days[0].times[PrayerSlot.isha]!), isTrue);
      expect(qiyam.isBefore(days[1].times[PrayerSlot.fajr]!), isTrue);
      expect([qiyam.month, qiyam.day], [12, 8]);
    });

    test('never comes before Isha, even when Isha runs late', () {
      // Zurich with the Singapore method in early June: the last third of
      // the night, counted from Maghrib, starts before Isha.
      const zurich = PrayerLocation(
        name: 'Zurich',
        countryCode: 'CH',
        countryName: 'Switzerland',
        latitude: 47.3769,
        longitude: 8.5417,
        timezone: 'Europe/Zurich',
        fromGps: false,
      );
      final days = computePrayerDays(
        location: zurich,
        method: PrayerMethod.singapore,
        asr: recommendedAsrFor('CH'),
        from: DateTime(2026, 6, 1),
        count: 14,
      );
      for (final day in days) {
        final t = day.times;
        expect(
          t[PrayerSlot.qiyam]!.isBefore(t[PrayerSlot.isha]!),
          isFalse,
          reason: '${day.date}',
        );
      }
    });

    test("Bahawalpur matches the owner's IslamicFinder timetable", () {
      final t = daysFor(bahawalpur, DateTime(2026, 12, 7), 1)[0].times;
      expect(minutesOfDay(t[PrayerSlot.fajr]!), closeTo(5 * 60 + 30, 1));
      expect(minutesOfDay(t[PrayerSlot.dhuhr]!), closeTo(12 * 60 + 5, 1));
      expect(minutesOfDay(t[PrayerSlot.isha]!), closeTo(18 * 60 + 39, 1));
    });

    test('is never the next prayer', () {
      final karachi = tz.getLocation('Asia/Karachi');
      final next = nextFor(lahore, tz.TZDateTime(karachi, 2026, 12, 6, 23));
      expect(next.slot, PrayerSlot.fajr);
    });
  });

  test('computePrayerDays runs across the turn of the year', () {
    final days = daysFor(lahore, DateTime(2026, 12, 30), 4);
    expect(days.map((d) => d.date).toList(), [
      DateTime(2026, 12, 30),
      DateTime(2026, 12, 31),
      DateTime(2027, 1, 1),
      DateTime(2027, 1, 2),
    ]);
  });

  group('upcomingTimes', () {
    late final karachi = tz.getLocation('Asia/Karachi');

    test('after Isha: Qiyam, then the next day in order', () {
      final days = daysFor(lahore, DateTime(2026, 12, 5), 3);
      final now = tz.TZDateTime(karachi, 2026, 12, 6, 23);
      final up = upcomingTimes(days, now);
      expect(up.map((u) => u.slot).toList(), [
        PrayerSlot.qiyam,
        PrayerSlot.fajr,
        PrayerSlot.sunrise,
        PrayerSlot.dhuhr,
        PrayerSlot.asr,
        PrayerSlot.maghrib,
      ]);
      expect(up[0].previous, days[1].times[PrayerSlot.isha]);
      expect(up[1].previous, up[0].time);
      expect(up[1].time, days[2].times[PrayerSlot.fajr]);
    });

    test("after midnight, last night's Qiyam is still ahead", () {
      final days = daysFor(lahore, DateTime(2026, 12, 6), 3);
      final now = tz.TZDateTime(karachi, 2026, 12, 7, 0, 30);
      final up = upcomingTimes(days, now);
      expect(up.first.slot, PrayerSlot.qiyam);
      expect(up.first.time, days[0].times[PrayerSlot.qiyam]);
      expect(up.first.previous, days[0].times[PrayerSlot.isha]);
    });

    test('count limits the list', () {
      final days = daysFor(lahore, DateTime(2026, 12, 5), 3);
      final now = tz.TZDateTime(karachi, 2026, 12, 6, 11);
      expect(upcomingTimes(days, now, count: 3).length, 3);
      expect(upcomingTimes(days, now).first.slot, PrayerSlot.dhuhr);
    });
  });

  group('recentTimes', () {
    late final karachi = tz.getLocation('Asia/Karachi');

    test('the times before now, oldest first, ending with the current one', () {
      final days = daysFor(lahore, DateTime(2026, 12, 5), 3);
      final now = tz.TZDateTime(karachi, 2026, 12, 6, 12, 30);
      final recent = recentTimes(days, now);
      expect(recent.map((r) => r.slot).toList(), [
        PrayerSlot.isha,
        PrayerSlot.qiyam,
        PrayerSlot.fajr,
        PrayerSlot.sunrise,
        PrayerSlot.dhuhr,
      ]);
      expect(recent.first.time, days[0].times[PrayerSlot.isha]);
      expect(recent.last.time, days[1].times[PrayerSlot.dhuhr]);
    });

    test('count limits the list', () {
      final days = daysFor(lahore, DateTime(2026, 12, 5), 3);
      final now = tz.TZDateTime(karachi, 2026, 12, 6, 12, 30);
      expect(recentTimes(days, now, count: 2).map((r) => r.slot).toList(), [
        PrayerSlot.sunrise,
        PrayerSlot.dhuhr,
      ]);
    });
  });
}

const bahawalpur = PrayerLocation(
  name: 'Bahawalpur',
  countryCode: 'PK',
  countryName: 'Pakistan',
  latitude: 29.3956,
  longitude: 71.6836,
  timezone: 'Asia/Karachi',
  fromGps: false,
);

List<PrayerDay> daysFor(PrayerLocation loc, DateTime from, int count) =>
    computePrayerDays(
      location: loc,
      method: recommendedMethodFor(loc.countryCode),
      asr: recommendedAsrFor(loc.countryCode),
      from: from,
      count: count,
    );

int minutesOfDay(DateTime t) => t.hour * 60 + t.minute;
