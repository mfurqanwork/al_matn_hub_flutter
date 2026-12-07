import 'package:al_matn_hub_flutter/features/notifications/data/notification_gateway.dart';
import 'package:al_matn_hub_flutter/features/notifications/domain/alert_planner.dart';
import 'package:al_matn_hub_flutter/features/notifications/domain/notification_prefs.dart';
import 'package:al_matn_hub_flutter/features/notifications/domain/notification_prefs_notifier.dart';
import 'package:al_matn_hub_flutter/features/notifications/domain/notification_sync.dart';
import 'package:al_matn_hub_flutter/features/notifications/domain/notification_types.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_providers.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_notification_gateway.dart';
import 'prayer_fixture.dart';

final allOn = NotificationPrefs.defaults.copyWith(allowed: true);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final days = fixtureDays();
  final now = fixtureNow();

  test('first sync schedules every planned alert', () async {
    final gw = FakeNotificationGateway();
    await syncNotifications(gateway: gw, prefs: allOn, days: days, now: now);
    final planned = planAlerts(prefs: allOn, days: days, now: now);
    expect(gw.pending.keys.toSet(), planned.map((a) => a.id).toSet());
  });

  test('second sync with the same input changes nothing', () async {
    final gw = FakeNotificationGateway();
    await syncNotifications(gateway: gw, prefs: allOn, days: days, now: now);
    gw.scheduleCalls = 0;
    gw.cancelCalls = 0;
    await syncNotifications(gateway: gw, prefs: allOn, days: days, now: now);
    expect(gw.scheduleCalls, 0);
    expect(gw.cancelCalls, 0);
  });

  test('sync cancels alerts for the old city and schedules the new', () async {
    final gw = FakeNotificationGateway();
    await syncNotifications(gateway: gw, prefs: allOn, days: days, now: now);
    final londonDays = fixtureDays(london);
    await syncNotifications(
      gateway: gw,
      prefs: allOn,
      days: londonDays,
      now: now,
    );
    final planned = planAlerts(prefs: allOn, days: londonDays, now: now);
    expect(gw.pending.keys.toSet(), planned.map((a) => a.id).toSet());
    expect(gw.pending.length, planned.length);
  });

  test('turning a kind off cancels only its alerts', () async {
    final gw = FakeNotificationGateway();
    await syncNotifications(gateway: gw, prefs: allOn, days: days, now: now);
    final before = gw.pending.values.where((a) => a.title == 'Isha').length;
    final noDhuhr = allOn.copyWith(enabled: {NotificationKind.dhuhr: false});
    await syncNotifications(gateway: gw, prefs: noDhuhr, days: days, now: now);
    expect(gw.pending.values.where((a) => a.title == 'Dhuhr'), isEmpty);
    expect(gw.pending.values.where((a) => a.title == 'Isha').length, before);
  });

  test('sync skips scheduling when permission is not granted', () async {
    final gw = FakeNotificationGateway(granted: false);
    await syncNotifications(gateway: gw, prefs: allOn, days: days, now: now);
    expect(gw.pending, isEmpty);
    expect(gw.scheduleCalls, 0);
  });

  test(
    'exact is used only when the switch is on and the OS allows it',
    () async {
      final gw = FakeNotificationGateway(exactAllowed: false);
      final exact = allOn.copyWith(exactTiming: true);
      await syncNotifications(gateway: gw, prefs: exact, days: days, now: now);
      expect(gw.exactUsed.values, everyElement(isFalse));

      final allowed = FakeNotificationGateway(exactAllowed: true);
      await syncNotifications(
        gateway: allowed,
        prefs: allOn,
        days: days,
        now: now,
      );
      expect(allowed.exactUsed.values, everyElement(isFalse));

      final both = FakeNotificationGateway(exactAllowed: true);
      await syncNotifications(
        gateway: both,
        prefs: exact,
        days: days,
        now: now,
      );
      expect(both.exactUsed.values, everyElement(isTrue));
    },
  );

  test('turning notifications off clears everything', () async {
    final gw = FakeNotificationGateway();
    await syncNotifications(gateway: gw, prefs: allOn, days: days, now: now);
    await syncNotifications(
      gateway: gw,
      prefs: NotificationPrefs.defaults,
      days: days,
      now: now,
    );
    expect(gw.pending, isEmpty);
  });

  group('providers', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('prefs persist', () async {
      final c = ProviderContainer();
      await c.read(notificationPrefsProvider.future);
      final n = c.read(notificationPrefsProvider.notifier);
      await n.setAllowed(true);
      await n.setEnabled(NotificationKind.dhuhr, false);
      await n.setExactTiming(true);
      c.dispose();

      final c2 = ProviderContainer();
      addTearDown(c2.dispose);
      final prefs = await c2.read(notificationPrefsProvider.future);
      expect(prefs.allowed, isTrue);
      expect(prefs.exactTiming, isTrue);
      expect(prefs.isOn(NotificationKind.dhuhr), isFalse);
      expect(prefs.isOn(NotificationKind.asr), isTrue);
    });

    test('alertDaysProvider gives 8 city days, null without a city', () async {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      await c.read(prayerSettingsProvider.future);
      expect(c.read(alertDaysProvider), isNull);
      await c.read(prayerSettingsProvider.notifier).chooseCity(bahawalpur);
      final days = c.read(alertDaysProvider)!;
      expect(days, hasLength(8));
      expect(days.first.date, c.read(cityDateProvider));
    });

    test('notificationSyncProvider schedules from saved prefs', () async {
      final gw = FakeNotificationGateway();
      final c = ProviderContainer(
        overrides: [notificationGatewayProvider.overrideWithValue(gw)],
      );
      addTearDown(c.dispose);
      await c.read(prayerSettingsProvider.future);
      await c.read(prayerSettingsProvider.notifier).chooseCity(bahawalpur);
      await c.read(notificationPrefsProvider.future);
      await c.read(notificationPrefsProvider.notifier).setAllowed(true);
      await c.read(notificationSyncProvider)();
      expect(gw.pending, isNotEmpty);
      expect(gw.pending.length, lessThanOrEqualTo(alertBudget));
    });
  });
}
