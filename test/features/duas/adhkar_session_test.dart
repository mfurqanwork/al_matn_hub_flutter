import 'dart:convert';
import 'dart:io';

import 'package:al_matn_hub_flutter/core/constants/app_constants.dart';
import 'package:al_matn_hub_flutter/features/duas/domain/adhkar_session.dart';
import 'package:al_matn_hub_flutter/features/duas/domain/dua_models.dart';
import 'package:al_matn_hub_flutter/features/duas/domain/dua_providers.dart';
import 'package:al_matn_hub_flutter/features/duas/domain/duas_prefs_notifier.dart';
import 'package:al_matn_hub_flutter/features/notifications/domain/notification_sync.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/masjid_settings.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_location.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_providers.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_schedule.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:timezone/timezone.dart' as tz;

import '../notifications/prayer_fixture.dart';
import 'dua_fixture.dart';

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

  group('after prayer', () {
    const none = MasjidSettings();
    final day7 = days[0].times;
    final dhuhr7 = day7[PrayerSlot.dhuhr]!;

    test('after-prayer lists per prayer', () {
      final book = DuaBook.fromJson(
        jsonDecode(File('assets/duas/hisnul_muslim.json').readAsStringSync())
            as Map<String, dynamic>,
      );
      List<Dua> set(AdhkarKind k) => book.duasFor(AdhkarSource(k));
      expect(
        [
          AdhkarKind.afterFajr,
          AdhkarKind.afterMaghrib,
          AdhkarKind.afterDhuhr,
          AdhkarKind.afterAsr,
          AdhkarKind.afterIsha,
        ].map((k) => set(k).length),
        [13, 12, 11, 11, 11],
      );
      int seventy(AdhkarKind k) =>
          set(k).firstWhere((d) => d.id == '70').repeat;
      expect(seventy(AdhkarKind.afterFajr), 3);
      expect(seventy(AdhkarKind.afterMaghrib), 3);
      expect(seventy(AdhkarKind.afterIsha), 1);
      expect(book.duas['70']!.repeat, 1);
      expect(set(AdhkarKind.afterFajr).last.id, '73');
      expect(set(AdhkarKind.afterMaghrib).last.id, '72');
    });

    test('kinds know their prayer and ref', () {
      expect(AdhkarKind.afterIsha.prayer, PrayerSlot.isha);
      expect(AdhkarKind.morning.prayer, isNull);
      expect(AdhkarKind.afterAsr.isAfterPrayer, isTrue);
      expect(AdhkarKind.evening.isAfterPrayer, isFalse);
      expect(AdhkarKind.afterDhuhr.ref, 'after-dhuhr');
      expect(AdhkarKind.morning.ref, 'morning');
      expect(
        AdhkarKind.afterPrayer(PrayerSlot.maghrib),
        AdhkarKind.afterMaghrib,
      );
    });

    test('window ends at next adhan', () {
      final w = afterPrayerWindow(dhuhr7.add(minute), days, none)!;
      expect(w.kind, AdhkarKind.afterDhuhr);
      expect(w.start, dhuhr7);
      expect(w.end, day7[PrayerSlot.asr]);
      // Sunrise neither starts nor ends a window.
      final w2 = afterPrayerWindow(
        day7[PrayerSlot.sunrise]!.add(minute),
        days,
        none,
      )!;
      expect(w2.kind, AdhkarKind.afterFajr);
      expect(w2.end, dhuhr7);
    });

    test('window starts at masjid time when set', () {
      final masjid = MasjidSettings(
        enabled: true,
        rules: {
          ...MasjidSettings.defaultRules,
          PrayerSlot.dhuhr: const MasjidOffset(20),
        },
      );
      expect(
        afterPrayerWindow(
          dhuhr7.add(const Duration(minutes: 10)),
          days,
          masjid,
        ),
        isNull,
      );
      final w = afterPrayerWindow(
        dhuhr7.add(const Duration(minutes: 25)),
        days,
        masjid,
      )!;
      expect(w.kind, AdhkarKind.afterDhuhr);
      expect(w.start, dhuhr7.add(const Duration(minutes: 20)));
      // Turned off, the adhan times it again.
      expect(
        afterPrayerWindow(
          dhuhr7.add(const Duration(minutes: 10)),
          days,
          masjid.copyWith(enabled: false),
        )!.start,
        dhuhr7,
      );
    });

    test('isha session runs past midnight until fajr', () {
      final late = tz.TZDateTime(dhuhr7.location, 2026, 12, 8, 1);
      final w = afterPrayerWindow(late, days, none)!;
      expect(w.kind, AdhkarKind.afterIsha);
      expect(w.start, day7[PrayerSlot.isha]);
      expect(w.end, fajr8);
      expect(
        sessionKey(AdhkarKind.afterIsha, late, days),
        'afterIsha:2026-12-07',
      );
      expect(
        sessionKey(AdhkarKind.afterDhuhr, dhuhr7.add(minute), days),
        'afterDhuhr:2026-12-07',
      );
    });

    test('no days gives no window', () {
      expect(afterPrayerWindow(fixtureNow(), null, none), isNull);
      expect(afterPrayerWindow(fixtureNow(), const [], none), isNull);
    });

    test('titleOn says After Jumu\'ah on friday', () {
      // 2026-12-11 is a Friday.
      expect(
        AdhkarKind.afterDhuhr.titleOn(DateTime(2026, 12, 11)),
        "After Jumu'ah Adhkar",
      );
      expect(
        AdhkarKind.afterDhuhr.titleOn(DateTime(2026, 12, 7)),
        'After Dhuhr Adhkar',
      );
      expect(
        AdhkarKind.afterAsr.titleOn(DateTime(2026, 12, 11)),
        'After Asr Adhkar',
      );
      expect(
        AdhkarKind.morning.titleOn(DateTime(2026, 12, 11)),
        'Morning Adhkar',
      );
    });

    test('old evening progress with 77 opens at 77e', () async {
      TestWidgetsFlutterBinding.ensureInitialized(); // loads the real asset
      final now = fixtureNow();
      SharedPreferences.setMockInitialValues({
        '${AppConstants.prefAdhkarProgressPrefix}evening': jsonEncode({
          'key': sessionKey(AdhkarKind.evening, now, days),
          'readIds': ['77'],
          'currentId': '77',
          'repeatsLeft': 1,
        }),
      });
      final c = ProviderContainer(
        overrides: [
          nowProvider.overrideWithValue(now),
          alertDaysProvider.overrideWithValue(days),
        ],
      );
      addTearDown(c.dispose);
      final book = await c.read(duaBookProvider.future);
      final ids = book.adhkar[AdhkarKind.evening]!;
      final p = await c.read(adhkarProgressProvider(AdhkarKind.evening).future);
      expect(ids.first, '75');
      expect(ids, contains('77e'));
      expect(p.firstUnreadIndex(ids), 0);
      expect(ids.where(p.readIds.contains), isEmpty);
    });

    test('finished set closes the window', () async {
      SharedPreferences.setMockInitialValues({});
      final c = ProviderContainer(
        overrides: [
          nowProvider.overrideWithValue(dhuhr7.add(minute)),
          alertDaysProvider.overrideWithValue(days),
          duaBookProvider.overrideWith((ref) async => smallBook()),
        ],
      );
      addTearDown(c.dispose);
      c.listen(currentAfterPrayerProvider, (_, _) {});
      const kind = AdhkarKind.afterDhuhr;
      await c.read(duaBookProvider.future);
      await c.read(masjidSettingsProvider.future);
      await c.read(adhkarProgressProvider(kind).future);
      expect(c.read(currentAfterPrayerProvider), kind);

      final n = c.read(adhkarProgressProvider(kind).notifier);
      await n.markRead('79a');
      expect(c.read(currentAfterPrayerProvider), kind);
      await n.markRead('300');
      expect(c.read(currentAfterPrayerProvider), isNull);
    });
    test('after isha stays due at 1 am with the real day list', () async {
      SharedPreferences.setMockInitialValues({});
      final oneAm = tz.TZDateTime(
        tz.getLocation('Asia/Karachi'),
        2026,
        12,
        8,
        1,
      );
      final c = ProviderContainer(
        overrides: [
          nowProvider.overrideWithValue(oneAm),
          prayerSettingsProvider.overrideWith(() => _CitySettings(bahawalpur)),
          duaBookProvider.overrideWith((ref) async => smallBook()),
        ],
      );
      addTearDown(c.dispose);
      c.listen(currentAfterPrayerProvider, (_, _) {});
      await c.read(prayerSettingsProvider.future);
      await c.read(duaBookProvider.future);
      await c.read(masjidSettingsProvider.future);
      await c.read(adhkarProgressProvider(AdhkarKind.afterIsha).future);
      expect(c.read(currentAfterPrayerProvider), AdhkarKind.afterIsha);
    });

    test(
      'alert days start the day before, for late alerts from last night',
      () {
        final halfPastMidnight = tz.TZDateTime(
          tz.getLocation('Asia/Karachi'),
          2026,
          12,
          8,
          0,
          30,
        );
        final days = alertDaysAt(
          const PrayerSettings(location: bahawalpur),
          halfPastMidnight,
        )!;
        expect(days.first.date, DateTime(2026, 12, 7));
      },
    );
  });
}

class _CitySettings extends PrayerSettingsNotifier {
  _CitySettings(this.location);
  final PrayerLocation location;

  @override
  Future<PrayerSettings> build() async => PrayerSettings(location: location);
}
