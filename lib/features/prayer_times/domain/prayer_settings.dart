import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../core/constants/app_constants.dart';
import 'prayer_location.dart';
import 'prayer_method.dart';

// ── State model ──────────────────────────────────────────────────────────────

class PrayerSettings {
  const PrayerSettings({
    this.location,
    this.autoDetect = false,
    this.methodOverride,
    this.asrOverride,
  });

  final PrayerLocation? location;
  final bool autoDetect;

  /// Null means "recommended for the location's country".
  final PrayerMethod? methodOverride;
  final AsrMadhab? asrOverride;

  String get _country => location?.countryCode ?? '';

  PrayerMethod get method => methodOverride ?? recommendedMethodFor(_country);
  AsrMadhab get asr => asrOverride ?? recommendedAsrFor(_country);
  bool get methodIsRecommended => methodOverride == null;
  bool get asrIsRecommended => asrOverride == null;
}

// ── Notifier ─────────────────────────────────────────────────────────────────

class PrayerSettingsNotifier extends AsyncNotifier<PrayerSettings> {
  SharedPreferences? _prefs;

  @override
  Future<PrayerSettings> build() async {
    try {
      _prefs = await SharedPreferences.getInstance();
    } on MissingPluginException {
      _prefs = null;
    }
    return PrayerSettings(
      location: _readLocation(),
      autoDetect: _prefs?.getBool(AppConstants.prefPrayerAutoDetect) ?? false,
      methodOverride: _byName(
        PrayerMethod.values,
        _prefs?.getString(AppConstants.prefPrayerMethod),
      ),
      asrOverride: _byName(
        AsrMadhab.values,
        _prefs?.getString(AppConstants.prefPrayerAsr),
      ),
    );
  }

  PrayerSettings get _current => state.value ?? const PrayerSettings();

  /// A city picked by hand. Turns auto-detect off so GPS doesn't overwrite it.
  Future<void> chooseCity(PrayerLocation location) =>
      _update(_copy(location: location, autoDetect: false));

  /// A location found by GPS. Turns auto-detect on.
  Future<void> applyDetected(PrayerLocation location) =>
      _update(_copy(location: location, autoDetect: true));

  Future<void> setAutoDetect(bool value) => _update(_copy(autoDetect: value));

  Future<void> setMethod(PrayerMethod? method) => _update(
    PrayerSettings(
      location: _current.location,
      autoDetect: _current.autoDetect,
      methodOverride: method,
      asrOverride: _current.asrOverride,
    ),
  );

  Future<void> setAsr(AsrMadhab? asr) => _update(
    PrayerSettings(
      location: _current.location,
      autoDetect: _current.autoDetect,
      methodOverride: _current.methodOverride,
      asrOverride: asr,
    ),
  );

  // ── Helpers ───────────────────────────────────────────────────────────────

  PrayerSettings _copy({PrayerLocation? location, bool? autoDetect}) =>
      PrayerSettings(
        location: location ?? _current.location,
        autoDetect: autoDetect ?? _current.autoDetect,
        methodOverride: _current.methodOverride,
        asrOverride: _current.asrOverride,
      );

  Future<void> _update(PrayerSettings next) async {
    state = AsyncData(next);
    final p = _prefs;
    if (p == null) return;
    await p.setBool(AppConstants.prefPrayerAutoDetect, next.autoDetect);
    final loc = next.location;
    if (loc == null) {
      await p.remove(AppConstants.prefPrayerLocation);
    } else {
      await p.setString(
        AppConstants.prefPrayerLocation,
        jsonEncode(loc.toJson()),
      );
    }
    await _writeName(AppConstants.prefPrayerMethod, next.methodOverride?.name);
    await _writeName(AppConstants.prefPrayerAsr, next.asrOverride?.name);
  }

  Future<void> _writeName(String key, String? name) async {
    if (name == null) {
      await _prefs?.remove(key);
    } else {
      await _prefs?.setString(key, name);
    }
  }

  PrayerLocation? _readLocation() {
    final raw = _prefs?.getString(AppConstants.prefPrayerLocation);
    if (raw == null) return null;
    try {
      final location = PrayerLocation.fromJson(
        (jsonDecode(raw) as Map).cast<String, Object?>(),
      );
      tz.getLocation(location.timezone); // throws for an unknown zone
      return location;
    } catch (_) {
      return null;
    }
  }
}

T? _byName<T extends Enum>(List<T> values, String? name) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return null;
}

// ── Provider ─────────────────────────────────────────────────────────────────

final prayerSettingsProvider =
    AsyncNotifierProvider<PrayerSettingsNotifier, PrayerSettings>(
      PrayerSettingsNotifier.new,
    );
