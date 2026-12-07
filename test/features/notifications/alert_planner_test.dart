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
}
