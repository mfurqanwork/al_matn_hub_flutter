import 'dart:async';

import 'package:al_matn_hub_flutter/features/prayer_times/data/city_repository.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/data/location_service.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/location_sync.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'city_repository_test.dart' show citiesTsv, countriesTsv;
import 'prayer_schedule_test.dart' show dubai;

class FakeLocationService implements LocationService {
  FakeLocationService(this.result);
  LocationResult result;
  Completer<LocationResult>? pending;
  final List<bool> calls = [];

  @override
  Future<LocationResult> locate({required bool requestPermission}) async {
    calls.add(requestPermission);
    final p = pending;
    if (p != null) return p.future;
    return result;
  }
}

Future<(ProviderContainer, FakeLocationService)> setup(
  LocationResult result,
) async {
  final fake = FakeLocationService(result);
  final c = ProviderContainer(
    overrides: [
      locationServiceProvider.overrideWithValue(fake),
      cityRepositoryProvider.overrideWith(
        (ref) async => CityRepository.parse(citiesTsv, countriesTsv),
      ),
    ],
  );
  addTearDown(c.dispose);
  await c.read(prayerSettingsProvider.future);
  return (c, fake);
}

PrayerSettings settings(ProviderContainer c) =>
    c.read(prayerSettingsProvider).requireValue;

final lahoreFix = LocationFound(31.56, 74.34);
const dubaiManual = dubai;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(tzdata.initializeTimeZones);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('skipped when off and not user initiated', () async {
    final (c, fake) = await setup(lahoreFix);
    final out = await c.read(locationSyncProvider).sync(userInitiated: false);
    expect(out, isA<SyncSkipped>());
    expect(fake.calls, isEmpty);
  });

  test('launch sync never requests permission', () async {
    final (c, fake) = await setup(lahoreFix);
    await c.read(prayerSettingsProvider.notifier).setAutoDetect(true);
    await c.read(locationSyncProvider).sync(userInitiated: false);
    expect(fake.calls, [false]);
  });

  test('user-initiated sync requests permission', () async {
    final (c, fake) = await setup(lahoreFix);
    await c.read(locationSyncProvider).sync(userInitiated: true);
    expect(fake.calls, [true]);
  });

  test('found updates city and turns auto-detect on', () async {
    final (c, _) = await setup(lahoreFix);
    final out = await c.read(locationSyncProvider).sync(userInitiated: true);
    expect(out, isA<SyncUpdated>());
    expect((out as SyncUpdated).cityName, 'Lahore, Pakistan');
    final s = settings(c);
    expect(s.autoDetect, isTrue);
    expect(s.location!.name, 'Lahore');
    expect(s.location!.latitude, 31.56);
    expect(s.location!.fromGps, isTrue);
    expect(
      syncMessage(out, userInitiated: false),
      'Location updated to Lahore, Pakistan',
    );
  });

  test('same city again is unchanged', () async {
    final (c, _) = await setup(lahoreFix);
    final sync = c.read(locationSyncProvider);
    await sync.sync(userInitiated: true);
    final out = await sync.sync(userInitiated: false);
    expect(out, isA<SyncUnchanged>());
    expect(syncMessage(out, userInitiated: false), isNull);
  });

  test('denied turns auto-detect off', () async {
    final (c, _) = await setup(LocationDenied());
    await c.read(prayerSettingsProvider.notifier).setAutoDetect(true);
    final out = await c.read(locationSyncProvider).sync(userInitiated: false);
    expect(out, isA<SyncTurnedOff>());
    expect(settings(c).autoDetect, isFalse);
    expect(
      syncMessage(out, userInitiated: false),
      'Location access is off — choose a city or allow location',
    );
  });

  test('a city picked while GPS is working is not overwritten', () async {
    final (c, fake) = await setup(lahoreFix);
    await c.read(prayerSettingsProvider.notifier).setAutoDetect(true);
    final gate = Completer<LocationResult>();
    fake.pending = gate;
    final running = c.read(locationSyncProvider).sync(userInitiated: false);
    await c.read(prayerSettingsProvider.notifier).chooseCity(dubaiManual);
    gate.complete(lahoreFix);
    final out = await running;
    expect(out, isA<SyncSkipped>());
    expect(settings(c).location!.name, 'Dubai');
    expect(settings(c).autoDetect, isFalse);
  });

  test('unavailable keeps last location quietly', () async {
    final (c, fake) = await setup(lahoreFix);
    final sync = c.read(locationSyncProvider);
    await sync.sync(userInitiated: true);
    fake.result = LocationUnavailable();
    final out = await sync.sync(userInitiated: false);
    expect(out, isA<SyncFailed>());
    expect(settings(c).location!.name, 'Lahore');
    expect(settings(c).autoDetect, isTrue);
    expect(syncMessage(out, userInitiated: false), isNull);
    expect(syncMessage(out, userInitiated: true), "Couldn't get your location");
  });
}
