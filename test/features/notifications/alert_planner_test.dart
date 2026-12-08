import 'package:timezone/timezone.dart' as tz;
import 'package:al_matn_hub_flutter/features/prayer_times/domain/masjid_settings.dart';
import 'package:al_matn_hub_flutter/features/notifications/domain/alert_planner.dart';
import 'package:al_matn_hub_flutter/features/notifications/domain/notification_prefs.dart';
import 'package:al_matn_hub_flutter/features/notifications/domain/notification_types.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_schedule.dart';
import 'package:flutter_test/flutter_test.dart';

import 'prayer_fixture.dart';

final allOn = NotificationPrefs.defaults.copyWith(allowed: true);

void main() {
  final days = fixtureDays();
  final now = fixtureNow();

  List<PlannedAlert> real(List<PlannedAlert> alerts) =>
      alerts.where((a) => a.channel != NotificationChannel.reminders).toList();

  test('returns nothing when not allowed', () {
    expect(
      planAlerts(prefs: NotificationPrefs.defaults, days: days, now: now),
      isEmpty,
    );
  });

  test('returns nothing without a city', () {
    expect(planAlerts(prefs: allOn, days: null, now: now), isEmpty);
  });

  test('plans only enabled kinds inside the window', () {
    final prefs = allOn.copyWith(enabled: {NotificationKind.dhuhr: false});
    final alerts = planAlerts(prefs: prefs, days: days, now: now);
    expect(alerts.where((a) => a.title == 'Dhuhr'), isEmpty);
    expect(alerts.where((a) => a.title == 'Asr'), isNotEmpty);
    for (final a in alerts) {
      expect(a.at.isAfter(now), isTrue, reason: '$a');
      expect(
        a.at.isAfter(now.add(alertWindow + const Duration(minutes: 1))),
        isFalse,
        reason: '$a',
      );
    }
  });

  test('adhkar alerts are fajr and asr plus 20 minutes', () {
    final alerts = planAlerts(prefs: allOn, days: days, now: now);
    final tomorrow = days[1];
    final morning = alerts.firstWhere(
      (a) => a.at == tomorrow.times[PrayerSlot.fajr]!.toUtc().add(adhkarOffset),
    );
    expect(morning.title, 'Morning adhkar');
    expect(morning.route, '/duas/adhkar/morning');
    expect(morning.channel, NotificationChannel.adhkar);
    final evening = alerts.firstWhere(
      (a) => a.at == days[0].times[PrayerSlot.asr]!.toUtc().add(adhkarOffset),
    );
    expect(evening.title, 'Evening adhkar');
    expect(evening.route, '/duas/adhkar/evening');
    final dhuhr = alerts.firstWhere((a) => a.title == 'Dhuhr');
    expect(dhuhr.route, '/home');
    expect(dhuhr.channel, NotificationChannel.prayer);
  });

  test('prayer alert copy', () {
    final alerts = planAlerts(prefs: allOn, days: days, now: now);
    expect(
      alerts.firstWhere((a) => a.title == 'Dhuhr').body,
      "It's time for Dhuhr.",
    );
    expect(
      alerts.firstWhere((a) => a.title == 'Morning adhkar').body,
      'Time for your morning adhkar.',
    );
    expect(
      alerts.firstWhere((a) => a.title == 'Evening adhkar').body,
      'Time for your evening adhkar.',
    );
  });

  test('appends keep-going notice after the last alert', () {
    final alerts = planAlerts(prefs: allOn, days: days, now: now);
    final notice = alerts.last;
    final previous = alerts[alerts.length - 2];
    expect(notice.channel, NotificationChannel.reminders);
    expect(notice.at, previous.at.add(const Duration(minutes: 1)));
    expect(notice.title, 'Keep your reminders coming');
    expect(
      notice.body,
      'Open Al-Matn Hub to keep your prayer and adhkar alerts going.',
    );
    expect(notice.route, '/home');
    expect(
      alerts.where((a) => a.channel == NotificationChannel.reminders),
      hasLength(1),
    );
  });

  test('stays within budget', () {
    final alerts = planAlerts(prefs: allOn, days: days, now: now);
    expect(alerts.length, lessThanOrEqualTo(alertBudget));
    for (var i = 1; i < alerts.length; i++) {
      expect(alerts[i].at.isBefore(alerts[i - 1].at), isFalse);
    }
    expect(alerts.last.channel, NotificationChannel.reminders);
    expect(alerts.map((a) => a.id).toSet(), hasLength(alerts.length));
  });

  test('plans prayer alerts at the city instant when device zone differs', () {
    final alerts = planAlerts(prefs: allOn, days: days, now: now);
    final dhuhr = alerts.firstWhere((a) => a.title == 'Dhuhr');
    expect(dhuhr.at.isUtc, isTrue);
    expect(dhuhr.at, days[0].times[PrayerSlot.dhuhr]!.toUtc());
    expect(real(alerts).every((a) => a.at.isUtc), isTrue);
  });

  test('no keep-going notice when nothing else is planned', () {
    final prefs = allOn.copyWith(
      enabled: {for (final k in NotificationKind.values) k: false},
    );
    expect(planAlerts(prefs: prefs, days: days, now: now), isEmpty);
  });

  group('masjid', () {
    final withMasjid = allOn.copyWith(
      enabled: {
        for (final k in [
          NotificationKind.fajrMasjid,
          NotificationKind.dhuhrMasjid,
          NotificationKind.asrMasjid,
          NotificationKind.maghribMasjid,
          NotificationKind.ishaMasjid,
        ])
          k: true,
      },
    );
    MasjidSettings masjid({String name = '', bool enabled = true}) =>
        MasjidSettings(
          enabled: enabled,
          name: name,
          rules: {
            ...MasjidSettings.defaultRules,
            PrayerSlot.dhuhr: const MasjidOffset(15),
          },
          jumuah: const MasjidFixed(13, 15),
        );
    List<PlannedAlert> masjidAlerts(List<PlannedAlert> all) =>
        all.where((a) => a.body.contains(' in 10 minutes')).toList();

    test('masjid alert fires minutes before masjid time', () {
      final alerts = planAlerts(
        prefs: withMasjid,
        days: days,
        now: now,
        masjid: masjid(name: 'Masjid Al-Noor'),
      );
      // 2026-12-08, a Tuesday: Dhuhr's masjid time is the adhan + 15.
      final dhuhr8 = days[1].times[PrayerSlot.dhuhr]!.toUtc();
      final a = alerts.firstWhere(
        (a) => a.at == dhuhr8.add(const Duration(minutes: 5)),
      );
      expect(a.title, 'Dhuhr');
      expect(a.body, 'Dhuhr at Masjid Al-Noor in 10 minutes');
      expect(a.route, '/home');
      expect(a.channel, NotificationChannel.prayer);
      // Only Dhuhr has a time; the adhan alerts are still there.
      expect(
        masjidAlerts(
          alerts,
        ).every((a) => a.title == 'Dhuhr' || a.title == "Jumu'ah"),
        isTrue,
      );
      expect(alerts.where((a) => a.body == "It's time for Dhuhr."), isNotEmpty);
    });

    test("friday masjid alert says Jumu'ah and uses jumuah time", () {
      final alerts = planAlerts(
        prefs: withMasjid,
        days: days,
        now: now,
        masjid: masjid(),
      );
      // 2026-12-11 is a Friday: Jumu'ah at 13:15, the alert at 13:05.
      final friday = days[4];
      expect(friday.date.weekday, DateTime.friday);
      final a = masjidAlerts(alerts).firstWhere((a) => a.title == "Jumu'ah");
      final local = a.at.toLocal();
      expect(
        a.at,
        tz.TZDateTime(
          friday.times[PrayerSlot.dhuhr]!.location,
          2026,
          12,
          11,
          13,
          5,
        ).toUtc(),
        reason: '$local',
      );
      expect(a.body, "Jumu'ah at the masjid in 10 minutes");
    });

    test('masjid off hides line and alerts but keeps times', () {
      final off = masjid(enabled: false);
      expect(
        masjidAlerts(
          planAlerts(prefs: withMasjid, days: days, now: now, masjid: off),
        ),
        isEmpty,
      );
      expect(off.rules[PrayerSlot.dhuhr], const MasjidOffset(15));
      // Switches default to off.
      expect(
        masjidAlerts(
          planAlerts(prefs: allOn, days: days, now: now, masjid: masjid()),
        ),
        isEmpty,
      );
    });

    test('minutes before follows the setting', () {
      final alerts = planAlerts(
        prefs: withMasjid,
        days: days,
        now: now,
        masjid: masjid().copyWith(minutesBefore: 30),
      );
      final dhuhr8 = days[1].times[PrayerSlot.dhuhr]!.toUtc();
      final a = alerts.firstWhere(
        (a) => a.at == dhuhr8.subtract(const Duration(minutes: 15)),
      );
      expect(a.body, 'Dhuhr at the masjid in 30 minutes');
    });
  });

  group('habit reminder', () {
    final habitOn = allOn.copyWith(
      enabled: {NotificationKind.habitReminder: true},
    );
    const body =
        "Today's minimum isn't done yet. A page or a dua keeps your streak "
        'going.';
    final morning = DateTime(2026, 12, 7, 10);
    List<PlannedAlert> reminders(List<PlannedAlert> alerts) =>
        alerts.where((a) => a.title == 'Daily minimum').toList();

    test('habit reminder plans 7 days at 20:00 without a city', () {
      final alerts = reminders(
        planAlerts(
          prefs: habitOn,
          days: null,
          now: morning,
          habit: (minutes: 20 * 60, metToday: false),
        ),
      );
      expect(alerts.map((a) => a.at), [
        for (var i = 0; i < 7; i++) DateTime(2026, 12, 7 + i, 20).toUtc(),
      ]);
      for (final a in alerts) {
        expect(a.body, body);
        expect(a.route, '/hasanat');
        expect(a.channel, NotificationChannel.reminders);
        expect(a.at.isUtc, isTrue);
      }
    });

    test('without a city the keep-going notice names no prayer alerts', () {
      final alerts = planAlerts(
        prefs: habitOn,
        days: null,
        now: morning,
        habit: (minutes: 20 * 60, metToday: false),
      );
      final notice = alerts.last;
      expect(notice.title, 'Keep your reminders coming');
      expect(notice.at, DateTime(2026, 12, 13, 20, 1).toUtc());
      expect(
        notice.body,
        'Open Al-Matn Hub to keep your daily reminder going.',
      );
    });

    test("met minimum skips only today's reminder", () {
      final alerts = reminders(
        planAlerts(
          prefs: habitOn,
          days: null,
          now: morning,
          habit: (minutes: 20 * 60, metToday: true),
        ),
      );
      expect(alerts, hasLength(6));
      expect(alerts.first.at, DateTime(2026, 12, 8, 20).toUtc());
    });

    test('reminder off plans none', () {
      expect(
        planAlerts(
          prefs: allOn,
          days: null,
          now: morning,
          habit: (minutes: 20 * 60, metToday: false),
        ),
        isEmpty,
      );
      expect(
        reminders(
          planAlerts(
            prefs: allOn,
            days: days,
            now: now,
            habit: (minutes: 20 * 60, metToday: false),
          ),
        ),
        isEmpty,
      );
    });

    test('habit reminders count inside the 50 budget', () {
      final everything = habitOn.copyWith(
        enabled: {for (final k in NotificationKind.values) k: true},
      );
      final alerts = planAlerts(
        prefs: everything,
        days: days,
        now: now,
        habit: (minutes: 20 * 60, metToday: false),
      );
      expect(alerts, hasLength(alertBudget));
      expect(reminders(alerts), hasLength(7));
      for (var i = 1; i < alerts.length; i++) {
        expect(alerts[i].at.isBefore(alerts[i - 1].at), isFalse);
      }
      // The notice follows the last prayer-side alert kept.
      final notice = alerts.singleWhere(
        (a) => a.title == 'Keep your reminders coming',
      );
      final lastPrayerSide = alerts
          .where((a) => a.channel != NotificationChannel.reminders)
          .last;
      expect(notice.at, lastPrayerSide.at.add(const Duration(minutes: 1)));
    });
  });
}
