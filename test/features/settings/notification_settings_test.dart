import 'package:al_matn_hub_flutter/features/notifications/domain/notification_types.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_schedule.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/masjid_settings.dart';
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
  MasjidSettings masjid = const MasjidSettings(),
}) async {
  final c = ProviderContainer(
    overrides: [
      notificationGatewayProvider.overrideWithValue(gw),
      notificationSyncProvider.overrideWithValue(() async {}),
      masjidSettingsProvider.overrideWith(() => _FixedMasjid(masjid)),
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

class _FixedMasjid extends MasjidSettingsNotifier {
  _FixedMasjid(this.settings);
  final MasjidSettings settings;

  @override
  Future<MasjidSettings> build() async => settings;
}

Switch _switchOf(WidgetTester tester, String title) => tester.widget<Switch>(
  find.descendant(
    of: find.ancestor(of: find.text(title), matching: find.byType(Row)).first,
    matching: find.byType(Switch),
  ),
);

/// The row for one kind, found by its key: several rows read 'Adhan'.
Finder _row(NotificationKind kind) =>
    find.byKey(ValueKey('notif-${kind.name}'));

Switch _switchFor(WidgetTester tester, NotificationKind kind) =>
    tester.widget<Switch>(
      find.descendant(of: _row(kind), matching: find.byType(Switch)),
    );

void main() {
  setUp(() {
    ensureTimeZones();
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('type switches are disabled while Allow is off', (tester) async {
    await _pump(tester, FakeNotificationGateway());
    expect(_switchOf(tester, 'Allow notifications').value, isFalse);
    expect(_switchFor(tester, NotificationKind.dhuhr).onChanged, isNull);
    expect(_switchOf(tester, 'Morning adhkar').onChanged, isNull);
    expect(
      find.descendant(
        of: _row(NotificationKind.dhuhr),
        matching: find.byType(Opacity),
      ),
      findsWidgets,
    );
    expect(find.text('Dhuhr'), findsOneWidget); // its heading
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
      expect(_switchFor(tester, NotificationKind.dhuhr).onChanged, isNotNull);
      expect(_switchFor(tester, NotificationKind.dhuhr).value, isTrue);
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
    await tester.ensureVisible(_row(NotificationKind.isha));
    await tester.tap(_row(NotificationKind.isha));
    await tester.pumpAndSettle();
    expect(_switchFor(tester, NotificationKind.isha).value, isFalse);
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

  testWidgets('before masjid switch shows only for prayers with a rule', (
    tester,
  ) async {
    const dhuhrOnly = MasjidSettings(
      enabled: true,
      rules: {
        PrayerSlot.fajr: MasjidOff(),
        PrayerSlot.dhuhr: MasjidOffset(15),
        PrayerSlot.asr: MasjidOff(),
        PrayerSlot.maghrib: MasjidOff(),
        PrayerSlot.isha: MasjidFixed(20, 0),
      },
    );
    await _pump(tester, FakeNotificationGateway(), masjid: dhuhrOnly);
    expect(find.text('Masjid'), findsNWidgets(2));
    expect(_row(NotificationKind.dhuhrMasjid), findsOneWidget);
    expect(_row(NotificationKind.ishaMasjid), findsOneWidget);
    expect(_row(NotificationKind.fajrMasjid), findsNothing);
    expect(find.text('Minutes before masjid'), findsOneWidget);
    expect(find.text('10 minutes'), findsOneWidget);
  });

  testWidgets('no masjid rows while masjid times are off', (tester) async {
    await _pump(tester, FakeNotificationGateway());
    expect(find.text('Masjid'), findsNothing);
    expect(find.text('Minutes before masjid'), findsNothing);
  });

  testWidgets('daily minimum reminder shows its time while on', (tester) async {
    final gw = FakeNotificationGateway();
    final c = await _pump(tester, gw);
    await c.read(notificationPrefsProvider.notifier).setAllowed(true);
    await tester.pumpAndSettle();
    expect(find.text('Reminders'), findsOneWidget);
    expect(_switchOf(tester, 'Daily minimum').value, isFalse);
    expect(find.text('Reminder time'), findsNothing);
    await tester.ensureVisible(find.text('Daily minimum'));
    await tester.tap(find.text('Daily minimum'));
    await tester.pumpAndSettle();
    expect(
      c
          .read(notificationPrefsProvider)
          .requireValue
          .switchOn(NotificationKind.habitReminder),
      isTrue,
    );
    expect(find.text('Reminder time'), findsOneWidget);
    expect(find.text('8:00 PM'), findsOneWidget);
  });

  testWidgets('prayer alerts are grouped by prayer, adhan then masjid', (
    tester,
  ) async {
    const all = MasjidSettings(
      enabled: true,
      rules: {
        PrayerSlot.fajr: MasjidOffset(20),
        PrayerSlot.dhuhr: MasjidOffset(15),
        PrayerSlot.asr: MasjidOffset(15),
        PrayerSlot.maghrib: MasjidOffset(5),
        PrayerSlot.isha: MasjidFixed(20, 0),
      },
    );
    await _pump(tester, FakeNotificationGateway(), masjid: all);
    double y(Finder f) => tester.getTopLeft(f).dy;
    final headings = [
      for (final p in ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'])
        y(find.text(p)),
    ];
    expect([...headings]..sort(), headings);
    expect(find.text('Adhan'), findsNWidgets(5));
    expect(find.text('Masjid'), findsNWidgets(5));
    expect(find.text('Prayer alerts'), findsNothing);
    // Maghrib's heading, its adhan, its masjid, then Isha's heading.
    expect(
      y(find.text('Maghrib')),
      lessThan(y(_row(NotificationKind.maghrib))),
    );
    expect(
      y(_row(NotificationKind.maghrib)),
      lessThan(y(_row(NotificationKind.maghribMasjid))),
    );
    expect(
      y(_row(NotificationKind.maghribMasjid)),
      lessThan(y(find.text('Isha'))),
    );
    // The shared minutes row comes after the last prayer, before adhkar.
    expect(
      y(_row(NotificationKind.ishaMasjid)),
      lessThan(y(find.text('Minutes before masjid'))),
    );
    expect(
      y(find.text('Minutes before masjid')),
      lessThan(y(find.text('Adhkar'))),
    );
  });
}
