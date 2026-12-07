import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_method.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'prayer_schedule_test.dart' show lahore, dubai;

Future<(ProviderContainer, PrayerSettingsNotifier)> load() async {
  final c = ProviderContainer();
  addTearDown(c.dispose);
  await c.read(prayerSettingsProvider.future);
  return (c, c.read(prayerSettingsProvider.notifier));
}

PrayerSettings read(ProviderContainer c) =>
    c.read(prayerSettingsProvider).requireValue;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(tzdata.initializeTimeZones);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('defaults', () async {
    final (c, _) = await load();
    final s = read(c);
    expect(s.location, isNull);
    expect(s.autoDetect, isFalse);
    expect(s.method, PrayerMethod.muslimWorldLeague);
  });

  test('chooseCity turns auto-detect off', () async {
    final (c, n) = await load();
    await n.setAutoDetect(true);
    await n.chooseCity(lahore);
    expect(read(c).autoDetect, isFalse);
    expect(read(c).location, lahore);
    expect(read(c).method, PrayerMethod.karachi);
    expect(read(c).asr, AsrMadhab.hanafi);
  });

  test('applyDetected turns auto-detect on', () async {
    final (c, n) = await load();
    await n.applyDetected(dubai);
    expect(read(c).autoDetect, isTrue);
    expect(read(c).location, dubai);
  });

  test('override survives city change', () async {
    final (c, n) = await load();
    await n.chooseCity(lahore);
    await n.setMethod(PrayerMethod.egyptian);
    await n.chooseCity(dubai);
    expect(read(c).method, PrayerMethod.egyptian);
    expect(read(c).methodIsRecommended, isFalse);
  });

  test('null override returns to recommended', () async {
    final (c, n) = await load();
    await n.chooseCity(dubai);
    await n.setMethod(PrayerMethod.egyptian);
    await n.setAsr(AsrMadhab.hanafi);
    await n.setMethod(null);
    await n.setAsr(null);
    expect(read(c).method, PrayerMethod.dubai);
    expect(read(c).methodIsRecommended, isTrue);
    expect(read(c).asr, AsrMadhab.standard);
    expect(read(c).asrIsRecommended, isTrue);
  });

  test('persists across containers', () async {
    final (_, n) = await load();
    await n.applyDetected(lahore);
    await n.setAsr(AsrMadhab.standard);
    final (c2, _) = await load();
    expect(read(c2).location, lahore);
    expect(read(c2).autoDetect, isTrue);
    expect(read(c2).asr, AsrMadhab.standard);
    expect(read(c2).asrIsRecommended, isFalse);
  });

  test('saved location with an unknown time zone is ignored', () async {
    SharedPreferences.setMockInitialValues({
      'prayer_location':
          '{"name":"X","countryCode":"XX","countryName":"X","latitude":1,'
          '"longitude":2,"timezone":"Mars/Olympus","fromGps":false}',
    });
    final (c, _) = await load();
    expect(read(c).location, isNull);
  });

  test('corrupt saved values are ignored', () async {
    SharedPreferences.setMockInitialValues({
      'prayer_location': '{oops',
      'prayer_method': 'notAMethod',
    });
    final (c, _) = await load();
    expect(read(c).location, isNull);
    expect(read(c).methodIsRecommended, isTrue);
  });

  test('the Hijri adjustment defaults to 0 and persists', () async {
    final (c, n) = await load();
    expect(read(c).hijriAdjustment, 0);
    await n.setHijriAdjustment(2);
    expect(read(c).hijriAdjustment, 2);
    final (c2, _) = await load();
    expect(read(c2).hijriAdjustment, 2);
  });

  test('other changes keep the Hijri adjustment', () async {
    final (c, n) = await load();
    await n.setHijriAdjustment(-1);
    await n.chooseCity(lahore);
    await n.setMethod(PrayerMethod.egyptian);
    await n.setAsr(AsrMadhab.standard);
    await n.setAutoDetect(true);
    expect(read(c).hijriAdjustment, -1);
  });

  test('a stored Hijri adjustment outside -2..2 reads as 0', () async {
    SharedPreferences.setMockInitialValues({'prayer_hijri_adjustment': 5});
    final (c, _) = await load();
    expect(read(c).hijriAdjustment, 0);
  });

  test('a stored Hijri adjustment of -1 reads as -1', () async {
    SharedPreferences.setMockInitialValues({'prayer_hijri_adjustment': -1});
    final (c, _) = await load();
    expect(read(c).hijriAdjustment, -1);
  });
}
