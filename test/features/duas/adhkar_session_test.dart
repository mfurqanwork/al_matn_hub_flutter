import 'dart:convert';

import 'package:al_matn_hub_flutter/core/constants/app_constants.dart';
import 'package:al_matn_hub_flutter/features/duas/domain/adhkar_session.dart';
import 'package:al_matn_hub_flutter/features/duas/domain/dua_models.dart';
import 'package:al_matn_hub_flutter/features/duas/domain/duas_prefs_notifier.dart';
import 'package:al_matn_hub_flutter/features/notifications/domain/notification_sync.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_providers.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_schedule.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../notifications/prayer_fixture.dart';

void main() {
  final days = fixtureDays();
  final fajr7 = days[0].times[PrayerSlot.fajr]!;
  final asr7 = days[0].times[PrayerSlot.asr]!;
  final fajr8 = days[1].times[PrayerSlot.fajr]!;
  final asr8 = days[1].times[PrayerSlot.asr]!;
  const minute = Duration(minutes: 1);

  test('morning session before fajr belongs to yesterday', () {
    final beforeFajr = fajr7.subtract(const Duration(hours: 1));
    expect(
      sessionKey(AdhkarKind.morning, beforeFajr, days),
      'morning:2026-12-06',
    );
    expect(
      sessionKey(AdhkarKind.morning, fajr7.add(minute), days),
      'morning:2026-12-07',
    );
    expect(
      sessionKey(AdhkarKind.morning, fajr8.subtract(minute), days),
      'morning:2026-12-07',
    );
  });

  test('evening session runs from asr to next asr', () {
    expect(
      sessionKey(AdhkarKind.evening, asr7.subtract(minute), days),
      'evening:2026-12-06',
    );
    expect(
      sessionKey(AdhkarKind.evening, asr7.add(minute), days),
      'evening:2026-12-07',
    );
    expect(
      sessionKey(AdhkarKind.evening, fajr8.add(minute), days),
      'evening:2026-12-07',
    );
    expect(
      sessionKey(AdhkarKind.evening, asr8.add(minute), days),
      'evening:2026-12-08',
    );
  });

  test('sessionKey without days is the calendar date of now', () {
    expect(
      sessionKey(AdhkarKind.morning, DateTime(2026, 12, 7, 2), null),
      'morning:2026-12-07',
    );
  });

  test('sessionKey rolls over at fajr while app stays open', () {
    expect(
      sessionKey(AdhkarKind.morning, fajr8.subtract(minute), days),
      isNot(sessionKey(AdhkarKind.morning, fajr8.add(minute), days)),
    );
  });

  test('currentAdhkar is morning between fajr and asr, evening otherwise', () {
    expect(currentAdhkar(fajr7.subtract(minute), days), AdhkarKind.evening);
    expect(currentAdhkar(fajr7.add(minute), days), AdhkarKind.morning);
    expect(currentAdhkar(asr7.subtract(minute), days), AdhkarKind.morning);
    expect(currentAdhkar(asr7.add(minute), days), AdhkarKind.evening);
    expect(currentAdhkar(DateTime(2026, 12, 7, 22), null), AdhkarKind.morning);
  });

  test('firstUnreadIndex skips read ids; returns 0 when all read', () {
    const ids = ['77', '78', '79'];
    const none = AdhkarProgress(key: 'k');
    expect(none.firstUnreadIndex(ids), 0);
    const some = AdhkarProgress(key: 'k', readIds: {'77', '79'});
    expect(some.firstUnreadIndex(ids), 1);
    const all = AdhkarProgress(key: 'k', readIds: {'77', '78', '79'});
    expect(all.firstUnreadIndex(ids), 0);
  });

  group('providers', () {
    ProviderContainer container() {
      final c = ProviderContainer(
        overrides: [
          nowProvider.overrideWithValue(fixtureNow()),
          alertDaysProvider.overrideWithValue(days),
        ],
      );
      addTearDown(c.dispose);
      return c;
    }

    String saved(String key, List<String> read) => jsonEncode({
      'key': key,
      'readIds': read,
      'currentId': '78',
      'repeatsLeft': 2,
    });

    test('progress resets when the session key changes', () async {
      SharedPreferences.setMockInitialValues({
        '${AppConstants.prefAdhkarProgressPrefix}morning': saved(
          'morning:2026-12-06',
          ['77'],
        ),
      });
      final p = await container().read(
        adhkarProgressProvider(AdhkarKind.morning).future,
      );
      expect(p.key, 'morning:2026-12-07');
      expect(p.readIds, isEmpty);
      expect(p.currentId, isNull);
      expect(p.repeatsLeft, isNull);
    });

    test('progress in the same session is kept and saved', () async {
      SharedPreferences.setMockInitialValues({
        '${AppConstants.prefAdhkarProgressPrefix}morning': saved(
          'morning:2026-12-07',
          ['77'],
        ),
      });
      final c = container();
      final provider = adhkarProgressProvider(AdhkarKind.morning);
      final p = await c.read(provider.future);
      expect(p.readIds, {'77'});
      expect(p.currentId, '78');
      expect(p.repeatsLeft, 2);

      await c.read(provider.notifier).setCounter('79', 3);
      await c.read(provider.notifier).markRead('78');
      final now = c.read(provider).value!;
      expect(now.readIds, {'77', '78'});
      expect(now.currentId, '79');
      expect(now.repeatsLeft, 3);
      await c.read(provider.notifier).markRead('79');
      expect(c.read(provider).value!.currentId, isNull);

      final prefs = await SharedPreferences.getInstance();
      final stored = jsonDecode(
        prefs.getString('${AppConstants.prefAdhkarProgressPrefix}morning')!,
      );
      expect(stored['key'], 'morning:2026-12-07');
      expect((stored['readIds'] as List).toSet(), {'77', '78', '79'});
    });

    test('favourites toggle and persist', () async {
      SharedPreferences.setMockInitialValues({});
      final c = container();
      expect(await c.read(duaFavouritesProvider.future), isEmpty);
      await c.read(duaFavouritesProvider.notifier).toggle('77');
      await c.read(duaFavouritesProvider.notifier).toggle('200');
      await c.read(duaFavouritesProvider.notifier).toggle('77');
      expect(c.read(duaFavouritesProvider).value, {'200'});
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList(AppConstants.prefDuaFavourites), ['200']);
    });

    test('font scale clamps to 0.8–1.6', () async {
      SharedPreferences.setMockInitialValues({
        AppConstants.prefDuaFontScale: 3.0,
      });
      final c = container();
      expect(await c.read(duaFontScaleProvider.future), 1.6);
      final n = c.read(duaFontScaleProvider.notifier);
      await n.increase();
      expect(c.read(duaFontScaleProvider).value, 1.6);
      await n.set(0.1);
      expect(c.read(duaFontScaleProvider).value, 0.8);
      await n.decrease();
      expect(c.read(duaFontScaleProvider).value, 0.8);
      await n.increase();
      expect(c.read(duaFontScaleProvider).value, closeTo(0.9, 1e-9));
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getDouble(AppConstants.prefDuaFontScale),
        closeTo(0.9, 1e-9),
      );
    });

    test('font scale defaults to 1.0', () async {
      SharedPreferences.setMockInitialValues({});
      expect(await container().read(duaFontScaleProvider.future), 1.0);
    });
  });
}
