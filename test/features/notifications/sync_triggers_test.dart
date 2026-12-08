import 'dart:convert';
import 'dart:io';

import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_schedule.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/masjid_settings.dart';
import 'package:al_matn_hub_flutter/features/notifications/data/notification_gateway.dart';
import 'package:al_matn_hub_flutter/features/notifications/domain/notification_prefs_notifier.dart';
import 'package:al_matn_hub_flutter/features/notifications/domain/notification_sync.dart';
import 'package:al_matn_hub_flutter/features/notifications/domain/notification_types.dart';
import 'package:al_matn_hub_flutter/features/notifications/presentation/notification_sync_listener.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_settings.dart';
import 'package:al_matn_hub_flutter/features/hasanat/data/habit_providers.dart';
import 'package:al_matn_hub_flutter/features/hasanat/data/hasanat_providers.dart';
import 'package:al_matn_hub_flutter/features/hasanat/domain/deed.dart';
import 'package:al_matn_hub_flutter/features/hasanat/domain/habit_goals.dart';
import 'package:al_matn_hub_flutter/features/hasanat/domain/hasanat_rules.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_notification_gateway.dart';
import 'prayer_fixture.dart';

final _rules = RuleBook.fromJson(
  jsonDecode(File('assets/hasanat/rules.json').readAsStringSync())
      as Map<String, dynamic>,
);

/// Counts how often a sync runs, without touching real scheduling.
class _Counter {
  int runs = 0;
}

Future<(ProviderContainer, _Counter)> _pump(WidgetTester tester) async {
  final counter = _Counter();
  final c = ProviderContainer(
    overrides: [
      notificationSyncProvider.overrideWithValue(() async {
        counter.runs++;
      }),
      // No midnight timer, and no asset load, inside a widget test.
      currentDayProvider.overrideWithBuild((ref, _) => dayKey(DateTime.now())),
      ruleBookProvider.overrideWith((ref) async => _rules),
    ],
  );
  addTearDown(c.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: const MaterialApp(
        home: NotificationSyncListener(child: SizedBox()),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (c, counter);
}

void main() {
  setUp(() {
    ensureTimeZones();
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('syncs once on first frame', (tester) async {
    final (_, counter) = await _pump(tester);
    expect(counter.runs, 1);
  });

  testWidgets('syncs again when the city changes', (tester) async {
    final (c, counter) = await _pump(tester);
    await c.read(prayerSettingsProvider.notifier).chooseCity(bahawalpur);
    await tester.pumpAndSettle();
    expect(counter.runs, 2);
  });

  testWidgets('syncs again when a notification switch changes', (tester) async {
    final (c, counter) = await _pump(tester);
    await c.read(notificationPrefsProvider.future);
    await c
        .read(notificationPrefsProvider.notifier)
        .setEnabled(NotificationKind.isha, false);
    await tester.pumpAndSettle();
    expect(counter.runs, 2);
  });

  testWidgets('syncs again on resume', (tester) async {
    final (_, counter) = await _pump(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(counter.runs, 2);
  });

  test(
    'splash opens the launch route when a notification started the app',
    () async {
      expect(
        await startRoute(
          FakeNotificationGateway(launch: '/duas/adhkar/morning'),
        ),
        '/duas/adhkar/morning',
      );
      expect(await startRoute(FakeNotificationGateway()), '/home');
      expect(await startRoute(const NoopNotificationGateway()), '/home');
    },
  );

  testWidgets('masjid settings change re-plans alerts', (tester) async {
    final (c, counter) = await _pump(tester);
    await c.read(masjidSettingsProvider.future);
    await c.read(masjidSettingsProvider.notifier).setEnabled(true);
    await tester.pumpAndSettle();
    expect(counter.runs, 2);
    await c
        .read(masjidSettingsProvider.notifier)
        .setRule(PrayerSlot.asr, const MasjidOffset(10));
    await tester.pumpAndSettle();
    expect(counter.runs, 3);
  });

  testWidgets('the listener re-syncs when the minimum is met', (tester) async {
    final (c, counter) = await _pump(tester);
    await tester.runAsync(() async {
      await c.read(deedsProvider.future);
      await c.read(habitGoalsProvider.future);
    });
    await tester.pumpAndSettle();
    final before = counter.runs;
    Deed deed(DeedKind kind, String ref) => Deed(
      t: DateTime.now(),
      day: dayKey(DateTime.now()),
      kind: kind,
      ref: ref,
      rule: 'none',
      units: 0,
      reps: 1,
      h: 10,
      n: 0,
    );
    await tester.runAsync(() async {
      final deeds = c.read(deedsProvider.notifier);
      await deeds.add(deed(DeedKind.quranPage, 'p1'));
      await deeds.add(deed(DeedKind.adhkarSet, 'morning'));
    });
    await tester.pumpAndSettle();
    expect(counter.runs, before + 1);
  });

  testWidgets('the listener re-syncs when the reminder time changes', (
    tester,
  ) async {
    final (c, counter) = await _pump(tester);
    await tester.runAsync(() => c.read(habitGoalsProvider.future));
    await tester.pumpAndSettle();
    final before = counter.runs;
    await tester.runAsync(
      () => c
          .read(habitGoalsProvider.notifier)
          .set(const HabitGoals(reminderMinutes: 21 * 60)),
    );
    await tester.pumpAndSettle();
    expect(counter.runs, before + 1);
  });
}
