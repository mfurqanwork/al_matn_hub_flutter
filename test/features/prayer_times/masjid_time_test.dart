import 'dart:convert';

import 'package:al_matn_hub_flutter/core/constants/app_constants.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/masjid_settings.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/masjid_time.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_schedule.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

late tz.Location london;

/// A prayer day in London with Dhuhr at [dhuhrH]:[dhuhrM] local time.
PrayerDay londonDay(int y, int m, int d, {int dhuhrH = 12, int dhuhrM = 15}) {
  tz.TZDateTime at(int h, int min) => tz.TZDateTime(london, y, m, d, h, min);
  return PrayerDay(
    date: DateTime(y, m, d),
    times: {
      PrayerSlot.fajr: at(5, 0),
      PrayerSlot.sunrise: at(6, 30),
      PrayerSlot.dhuhr: at(dhuhrH, dhuhrM),
      PrayerSlot.asr: at(15, 0),
      PrayerSlot.maghrib: at(18, 0),
      PrayerSlot.isha: at(19, 30),
    },
  );
}

MasjidSettings on(Map<PrayerSlot, MasjidRule> rules, {MasjidRule? jumuah}) =>
    MasjidSettings(
      enabled: true,
      rules: {...MasjidSettings.defaultRules, ...rules},
      jumuah: jumuah ?? const MasjidOff(),
    );

void main() {
  setUpAll(() {
    tzdata.initializeTimeZones();
    london = tz.getLocation('Europe/London');
  });

  // 2026-12-07 is a Monday; 2026-12-11 a Friday.
  test('offset adds minutes to the adhan', () {
    final s = on({PrayerSlot.asr: const MasjidOffset(20)});
    final t = masjidTime(s, londonDay(2026, 12, 7), PrayerSlot.asr)!;
    expect(t, tz.TZDateTime(london, 2026, 12, 7, 15, 20));
  });

  test('fixed time is on the prayer\'s date in the city zone', () {
    final s = on({PrayerSlot.isha: const MasjidFixed(20, 15)});
    final t = masjidTime(s, londonDay(2026, 12, 7), PrayerSlot.isha)!;
    expect(t.location, london);
    expect(t, tz.TZDateTime(london, 2026, 12, 7, 20, 15));
  });

  test('masjid fixed time keeps wall clock across DST', () {
    // UK clocks go forward at 01:00 on 29 March 2026.
    final s = on({PrayerSlot.dhuhr: const MasjidFixed(13, 30)});
    final sat = masjidTime(s, londonDay(2026, 3, 28), PrayerSlot.dhuhr)!;
    final sun = masjidTime(s, londonDay(2026, 3, 29), PrayerSlot.dhuhr)!;
    expect([sat.hour, sat.minute], [13, 30]);
    expect([sun.hour, sun.minute], [13, 30]);
    expect(sat.toUtc().hour, 13);
    expect(sun.toUtc().hour, 12);
  });

  test('friday uses jumuah time', () {
    final s = on({
      PrayerSlot.dhuhr: const MasjidOffset(15),
    }, jumuah: const MasjidFixed(13, 0));
    final fri = londonDay(2026, 12, 11);
    expect(
      masjidTime(s, fri, PrayerSlot.dhuhr),
      tz.TZDateTime(london, 2026, 12, 11, 13, 0),
    );
    expect(isJumuah(fri, PrayerSlot.dhuhr), isTrue);
    expect(isJumuah(fri, PrayerSlot.asr), isFalse);
    expect(isJumuah(londonDay(2026, 12, 7), PrayerSlot.dhuhr), isFalse);
    // Not Friday: Dhuhr's own rule.
    expect(
      masjidTime(s, londonDay(2026, 12, 7), PrayerSlot.dhuhr),
      tz.TZDateTime(london, 2026, 12, 7, 12, 30),
    );
  });

  test('friday falls back to dhuhr masjid setting', () {
    final s = on({PrayerSlot.dhuhr: const MasjidOffset(15)});
    expect(
      masjidTime(s, londonDay(2026, 12, 11), PrayerSlot.dhuhr),
      tz.TZDateTime(london, 2026, 12, 11, 12, 30),
    );
  });

  test('sunrise and qiyam have none, nor an off rule', () {
    final s = on({PrayerSlot.fajr: const MasjidOffset(10)});
    final day = londonDay(2026, 12, 7);
    expect(masjidTime(s, day, PrayerSlot.sunrise), isNull);
    expect(masjidTime(s, day, PrayerSlot.qiyam), isNull);
    expect(masjidTime(s, day, PrayerSlot.maghrib), isNull);
  });

  test('disabled gives null but keeps rules', () {
    final s = on({
      PrayerSlot.asr: const MasjidOffset(20),
    }).copyWith(enabled: false);
    expect(masjidTime(s, londonDay(2026, 12, 7), PrayerSlot.asr), isNull);
    expect(s.rules[PrayerSlot.asr], const MasjidOffset(20));
    expect(s.copyWith(enabled: true).enabled, isTrue);
  });

  test('defaults are off with 10 minutes before', () {
    const s = MasjidSettings();
    expect(s.enabled, isFalse);
    expect(s.name, '');
    expect(s.rules.values, everyElement(const MasjidOff()));
    expect(s.rules.keys, MasjidSettings.prayers);
    expect(s.jumuah, const MasjidOff());
    expect(s.minutesBefore, 10);
  });

  group('prefs', () {
    Future<ProviderContainer> container() async {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      await c.read(masjidSettingsProvider.future);
      return c;
    }

    test('settings round-trip through prefs', () async {
      SharedPreferences.setMockInitialValues({});
      final c = await container();
      final n = c.read(masjidSettingsProvider.notifier);
      await n.setEnabled(true);
      await n.setName('Masjid Al-Noor');
      await n.setRule(PrayerSlot.fajr, const MasjidOffset(25));
      await n.setRule(PrayerSlot.isha, const MasjidFixed(20, 15));
      await n.setJumuah(const MasjidFixed(13, 30));
      await n.setMinutesBefore(20);

      final again = await container();
      final s = again.read(masjidSettingsProvider).value!;
      expect(s.enabled, isTrue);
      expect(s.name, 'Masjid Al-Noor');
      expect(s.rules[PrayerSlot.fajr], const MasjidOffset(25));
      expect(s.rules[PrayerSlot.isha], const MasjidFixed(20, 15));
      expect(s.rules[PrayerSlot.dhuhr], const MasjidOff());
      expect(s.jumuah, const MasjidFixed(13, 30));
      expect(s.minutesBefore, 20);
    });

    test('damaged pref gives defaults', () async {
      SharedPreferences.setMockInitialValues({
        AppConstants.prefMasjidSettings: '{"enabled": tru',
      });
      final s = (await container()).read(masjidSettingsProvider).value!;
      expect(s.enabled, isFalse);
      expect(s.minutesBefore, 10);
    });

    test('out-of-range values are clamped or dropped', () async {
      SharedPreferences.setMockInitialValues({
        AppConstants.prefMasjidSettings: jsonEncode({
          'enabled': true,
          'rules': {
            'fajr': {'type': 'offset', 'minutes': 500},
            'asr': {'type': 'fixed', 'hour': 30, 'minute': 0},
            'isha': {'type': 'nonsense'},
          },
          'jumuah': {'type': 'offset', 'minutes': 10},
          'minutesBefore': 7,
        }),
      });
      final s = (await container()).read(masjidSettingsProvider).value!;
      expect(s.rules[PrayerSlot.fajr], const MasjidOffset(120));
      expect(s.rules[PrayerSlot.asr], const MasjidOff());
      expect(s.rules[PrayerSlot.isha], const MasjidOff());
      expect(s.jumuah, const MasjidOff());
      expect(s.minutesBefore, 10);
    });
  });
}
