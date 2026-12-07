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

  test('isOn falls back to defaultOn (true for all 7) once allowed', () {
    final prefs = NotificationPrefs.defaults.copyWith(allowed: true);
    for (final kind in NotificationKind.values) {
      expect(prefs.isOn(kind), isTrue, reason: kind.name);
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

  test('notificationTypes lists 5 prayers then 2 adhkar in order', () {
    expect(notificationTypes.map((t) => t.kind).toList(), [
      NotificationKind.fajr,
      NotificationKind.dhuhr,
      NotificationKind.asr,
      NotificationKind.maghrib,
      NotificationKind.isha,
      NotificationKind.morningAdhkar,
      NotificationKind.eveningAdhkar,
    ]);
    expect(
      notificationTypes.take(5).every((t) => t.group == 'Prayer alerts'),
      isTrue,
    );
    expect(notificationTypes.skip(5).every((t) => t.group == 'Adhkar'), isTrue);
  });
}
