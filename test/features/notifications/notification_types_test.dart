import 'package:al_matn_hub_flutter/features/notifications/domain/alert_id.dart';
import 'package:al_matn_hub_flutter/features/notifications/domain/notification_prefs.dart';
import 'package:al_matn_hub_flutter/features/notifications/domain/notification_types.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('isOn is false for every kind while allowed is false', () {
    const prefs = NotificationPrefs(
      allowed: false,
      exactTiming: false,
      enabled: {NotificationKind.dhuhr: true},
    );
    for (final kind in NotificationKind.values) {
      expect(prefs.isOn(kind), isFalse, reason: kind.name);
    }
  });

  test('isOn falls back to defaultOn once allowed: on, but masjid and the '
      'daily minimum off', () {
    final prefs = NotificationPrefs.defaults.copyWith(allowed: true);
    for (final kind in NotificationKind.values) {
      expect(
        prefs.isOn(kind),
        !kind.name.endsWith('Masjid') && kind != NotificationKind.habitReminder,
        reason: kind.name,
      );
    }
    final off = prefs.copyWith(enabled: {NotificationKind.asr: false});
    expect(off.isOn(NotificationKind.asr), isFalse);
    expect(off.isOn(NotificationKind.isha), isTrue);
  });

  test(
    'alertId is stable for equal input and differs when time or body changes',
    () {
      final at = DateTime.utc(2026, 12, 7, 7, 30);
      final a = alertId('dhuhr', at, 'Dhuhr', "It's time for Dhuhr.");
      final b = alertId('dhuhr', at, 'Dhuhr', "It's time for Dhuhr.");
      final later = alertId(
        'dhuhr',
        at.add(const Duration(minutes: 1)),
        'Dhuhr',
        "It's time for Dhuhr.",
      );
      final otherBody = alertId('dhuhr', at, 'Dhuhr', 'Something else');
      expect(a, b);
      expect(a, isNot(later));
      expect(a, isNot(otherBody));
      for (final id in [a, later, otherBody]) {
        expect(id, greaterThan(0));
        expect(id, lessThan(1 << 31));
      }
    },
  );

  test('notificationTypes lists each prayer with its masjid alert, then '
      'adhkar, then reminders', () {
    expect(notificationTypes.map((t) => t.kind).toList(), [
      NotificationKind.fajr,
      NotificationKind.fajrMasjid,
      NotificationKind.dhuhr,
      NotificationKind.dhuhrMasjid,
      NotificationKind.asr,
      NotificationKind.asrMasjid,
      NotificationKind.maghrib,
      NotificationKind.maghribMasjid,
      NotificationKind.isha,
      NotificationKind.ishaMasjid,
      NotificationKind.morningAdhkar,
      NotificationKind.eveningAdhkar,
      NotificationKind.habitReminder,
    ]);
    expect(notificationTypes.take(10).map((t) => t.group).toSet(), {
      'Fajr',
      'Dhuhr',
      'Asr',
      'Maghrib',
      'Isha',
    });
    expect(typeDefFor(NotificationKind.maghrib).group, 'Maghrib');
    expect(typeDefFor(NotificationKind.maghrib).title, 'Adhan');
    expect(
      notificationTypes.skip(10).take(2).every((t) => t.group == 'Adhkar'),
      isTrue,
    );
    final masjid = typeDefFor(NotificationKind.asrMasjid);
    expect(masjid.title, 'Masjid');
    expect(masjid.group, 'Asr');
    expect(masjid.defaultOn, isFalse);
    expect(masjid.channel, NotificationChannel.prayer);
    final habit = typeDefFor(NotificationKind.habitReminder);
    expect(habit.group, 'Reminders');
    expect(habit.defaultOn, isFalse);
    expect(habit.channel, NotificationChannel.reminders);
  });
}
