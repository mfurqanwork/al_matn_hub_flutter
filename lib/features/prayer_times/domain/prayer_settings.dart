import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../core/constants/app_constants.dart';
import 'hijri_date.dart';
import 'prayer_location.dart';
import 'prayer_method.dart';

// ── State model ──────────────────────────────────────────────────────────────

class PrayerSettings {
  const PrayerSettings({
    this.location,
    this.autoDetect = false,
    this.methodOverride,
    this.asrOverride,
    this.hijriAdjustment = 0,
  });

  final PrayerLocation? location;
  final bool autoDetect;

  /// Null means "recommended for the location's country".
  final PrayerMethod? methodOverride;
  final AsrMadhab? asrOverride;

  /// Whole days added to the Umm al-Qura Hijri date, -2 to 2.
  final int hijriAdjustment;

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
      hijriAdjustment: _readHijriAdjustment(),
    );
  }

  PrayerSettings get _current => state.value ?? const PrayerSettings();

  /// A city picked by hand. Turns auto-detect off so GPS doesn't overwrite it.
  Future<void> chooseCity(PrayerLocation location) =>
      _update(_with(location: location, autoDetect: false));

  /// A location found by GPS. Turns auto-detect on.
  Future<void> applyDetected(PrayerLocation location) =>
      _update(_with(location: location, autoDetect: true));

  Future<void> clearLocation() => _update(
    PrayerSettings(
      methodOverride: _current.methodOverride,
      asrOverride: _current.asrOverride,
      hijriAdjustment: _current.hijriAdjustment,
    ),
  );

  Future<void> setAutoDetect(bool value) => _update(_with(autoDetect: value));

  Future<void> setMethod(PrayerMethod? method) =>
      _update(_with(methodOverride: () => method));

  Future<void> setAsr(AsrMadhab? asr) => _update(_with(asrOverride: () => asr));

  /// Whole days to move the Hijri date by; clamped to -2..2.
  Future<void> setHijriAdjustment(int days) => _update(
    _with(hijriAdjustment: days.clamp(minHijriAdjustment, maxHijriAdjustment)),
  );

  // ── Helpers ───────────────────────────────────────────────────────────────

  /// The current settings with the given fields replaced. The overrides take
  /// a function so they can be set back to null.
  PrayerSettings _with({
    PrayerLocation? location,
    bool? autoDetect,
    PrayerMethod? Function()? methodOverride,
    AsrMadhab? Function()? asrOverride,
    int? hijriAdjustment,
  }) => PrayerSettings(
    location: location ?? _current.location,
    autoDetect: autoDetect ?? _current.autoDetect,
    methodOverride: methodOverride != null
        ? methodOverride()
        : _current.methodOverride,
    asrOverride: asrOverride != null ? asrOverride() : _current.asrOverride,
    hijriAdjustment: hijriAdjustment ?? _current.hijriAdjustment,
  );

  int _readHijriAdjustment() {
    final v = _prefs?.getInt(AppConstants.prefHijriAdjustment) ?? 0;
    return v < minHijriAdjustment || v > maxHijriAdjustment ? 0 : v;
  }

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
    await p.setInt(AppConstants.prefHijriAdjustment, next.hijriAdjustment);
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
