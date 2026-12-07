import 'package:al_matn_hub_flutter/features/notifications/data/notification_gateway.dart';
import 'package:al_matn_hub_flutter/features/notifications/domain/notification_prefs_notifier.dart';
import 'package:al_matn_hub_flutter/features/notifications/domain/notification_sync.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_settings.dart';
import 'package:al_matn_hub_flutter/features/settings/presentation/widgets/notification_settings_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../notifications/fake_notification_gateway.dart';
import '../notifications/prayer_fixture.dart';

Future<ProviderContainer> _pump(
  WidgetTester tester,
  FakeNotificationGateway gw, {
  bool withCity = true,
}) async {
  final c = ProviderContainer(
    overrides: [
      notificationGatewayProvider.overrideWithValue(gw),
      notificationSyncProvider.overrideWithValue(() async {}),
    ],
  );
  addTearDown(c.dispose);
  await c.read(prayerSettingsProvider.future);
  if (withCity) {
    await c.read(prayerSettingsProvider.notifier).chooseCity(bahawalpur);
  }
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: NotificationSettingsSection()),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return c;
}

Switch _switchOf(WidgetTester tester, String title) => tester.widget<Switch>(
  find.descendant(
    of: find.ancestor(of: find.text(title), matching: find.byType(Row)).first,
    matching: find.byType(Switch),
  ),
);

void main() {
  setUp(() {
    ensureTimeZones();
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('type switches are disabled while Allow is off', (tester) async {
    await _pump(tester, FakeNotificationGateway());
    expect(_switchOf(tester, 'Allow notifications').value, isFalse);
    expect(_switchOf(tester, 'Dhuhr').onChanged, isNull);
    expect(_switchOf(tester, 'Morning adhkar').onChanged, isNull);
    expect(
      find.ancestor(of: find.text('Dhuhr'), matching: find.byType(Opacity)),
      findsWidgets,
    );
    expect(find.text('Prayer alerts'), findsOneWidget);
    expect(find.text('Adhkar'), findsOneWidget);
  });

  testWidgets(
    'turning Allow on requests permission and keeps it on when granted',
    (tester) async {
      final gw = FakeNotificationGateway(granted: false, grantOnRequest: true);
      final c = await _pump(tester, gw);
      await tester.tap(find.text('Allow notifications'));
      await tester.pumpAndSettle();
      expect(gw.permissionRequests, 1);
      expect(c.read(notificationPrefsProvider).requireValue.allowed, isTrue);
      expect(_switchOf(tester, 'Dhuhr').onChanged, isNotNull);
      expect(_switchOf(tester, 'Dhuhr').value, isTrue);
    },
  );

  testWidgets('refused permission turns Allow back off and shows a snackbar', (
    tester,
  ) async {
    final gw = FakeNotificationGateway(granted: false, grantOnRequest: false);
    final c = await _pump(tester, gw);
    await tester.tap(find.text('Allow notifications'));
    await tester.pumpAndSettle();
    expect(c.read(notificationPrefsProvider).requireValue.allowed, isFalse);
    expect(
      find.text(
        "Notifications are off for Al-Matn Hub. You can allow them in your phone's settings.",
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'exact timing on asks for exact permission; refused leaves the switch off',
    (tester) async {
      final gw = FakeNotificationGateway(grantExactOnRequest: false);
      final c = await _pump(tester, gw);
      await c.read(notificationPrefsProvider.notifier).setAllowed(true);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Exact timing'));
      await tester.pumpAndSettle();
      expect(gw.exactRequests, 1);
      expect(
        c.read(notificationPrefsProvider).requireValue.exactTiming,
        isFalse,
      );

      gw.grantExactOnRequest = true;
      await tester.tap(find.text('Exact timing'));
      await tester.pumpAndSettle();
      expect(
        c.read(notificationPrefsProvider).requireValue.exactTiming,
        isTrue,
      );
    },
  );

  testWidgets('turning a prayer off saves it', (tester) async {
    final gw = FakeNotificationGateway();
    final c = await _pump(tester, gw);
    await c.read(notificationPrefsProvider.notifier).setAllowed(true);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Isha'));
    await tester.pumpAndSettle();
    expect(_switchOf(tester, 'Isha').value, isFalse);
  });

  testWidgets('shows blocked note when permission revoked', (tester) async {
    SharedPreferences.setMockInitialValues({'notifications_allowed': true});
    await _pump(tester, FakeNotificationGateway(granted: false));
    expect(find.text('Blocked in system settings'), findsOneWidget);
  });

  testWidgets('shows set-city tile without a location', (tester) async {
    await _pump(tester, FakeNotificationGateway(), withCity: false);
    expect(
      find.text('Set your city to get prayer and adhkar alerts'),
      findsOneWidget,
    );
  });
}
