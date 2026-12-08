import 'dart:convert';

import 'package:flutter/services.dart' show MissingPluginException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import 'prayer_schedule.dart';

/// When the masjid prays one prayer: not set, some minutes after the adhan,
/// or at a fixed time of day.
sealed class MasjidRule {
  const MasjidRule();

  /// Reads a saved rule; anything unreadable or out of range is off.
  factory MasjidRule.fromJson(Object? json) {
    if (json is! Map) return const MasjidOff();
    switch (json['type']) {
      case 'offset':
        final m = json['minutes'];
        if (m is! int) return const MasjidOff();
        return MasjidOffset(m.clamp(0, MasjidOffset.max));
      case 'fixed':
        final h = json['hour'];
        final m = json['minute'];
        if (h is! int || m is! int) return const MasjidOff();
        if (h < 0 || h > 23 || m < 0 || m > 59) return const MasjidOff();
        return MasjidFixed(h, m);
      default:
        return const MasjidOff();
    }
  }

  Map<String, Object> toJson();
}

class MasjidOff extends MasjidRule {
  const MasjidOff();

  @override
  Map<String, Object> toJson() => {'type': 'off'};

  @override
  bool operator ==(Object other) => other is MasjidOff;

  @override
  int get hashCode => 0;
}

/// [minutes] after the adhan, 0–[max].
class MasjidOffset extends MasjidRule {
  const MasjidOffset(this.minutes);

  static const max = 120;

  final int minutes;

  @override
  Map<String, Object> toJson() => {'type': 'offset', 'minutes': minutes};

  @override
  bool operator ==(Object other) =>
      other is MasjidOffset && other.minutes == minutes;

  @override
  int get hashCode => Object.hash('offset', minutes);
}

/// At [hour]:[minute] on the prayer's date, in the city's time zone.
class MasjidFixed extends MasjidRule {
  const MasjidFixed(this.hour, this.minute);

  final int hour;
  final int minute;

  @override
  Map<String, Object> toJson() => {
    'type': 'fixed',
    'hour': hour,
    'minute': minute,
  };

  @override
  bool operator ==(Object other) =>
      other is MasjidFixed && other.hour == hour && other.minute == minute;

  @override
  int get hashCode => Object.hash('fixed', hour, minute);
}

/// The one masjid you pray at. Turning [enabled] off hides masjid times
/// everywhere but keeps everything else saved.
class MasjidSettings {
  const MasjidSettings({
    this.enabled = false,
    this.name = '',
    this.rules = defaultRules,
    this.jumuah = const MasjidOff(),
    this.minutesBefore = 10,
  });

  factory MasjidSettings.fromJson(Map<String, dynamic> j) {
    final saved = j['rules'];
    final jumuah = MasjidRule.fromJson(j['jumuah']);
    final before = j['minutesBefore'];
    return MasjidSettings(
      enabled: j['enabled'] == true,
      name: (j['name'] as String?)?.trim() ?? '',
      rules: {
        for (final p in prayers)
          p: saved is Map
              ? MasjidRule.fromJson(saved[p.name])
              : const MasjidOff(),
      },
      jumuah: jumuah is MasjidFixed ? jumuah : const MasjidOff(),
      minutesBefore: minutesBeforeChoices.contains(before) ? before as int : 10,
    );
  }

  /// The five prayers a masjid has a time for.
  static const prayers = [
    PrayerSlot.fajr,
    PrayerSlot.dhuhr,
    PrayerSlot.asr,
    PrayerSlot.maghrib,
    PrayerSlot.isha,
  ];

  static const defaultRules = <PrayerSlot, MasjidRule>{
    PrayerSlot.fajr: MasjidOff(),
    PrayerSlot.dhuhr: MasjidOff(),
    PrayerSlot.asr: MasjidOff(),
    PrayerSlot.maghrib: MasjidOff(),
    PrayerSlot.isha: MasjidOff(),
  };

  static const minutesBeforeChoices = [5, 10, 15, 20, 30];

  final bool enabled;
  final String name;

  /// One rule per prayer in [prayers].
  final Map<PrayerSlot, MasjidRule> rules;

  /// Friday's Dhuhr: [MasjidOff] or [MasjidFixed].
  final MasjidRule jumuah;

  /// How long before the masjid time its alert comes.
  final int minutesBefore;

  /// Whether any prayer, or Jumu'ah, has a time set.
  bool get anySet =>
      rules.values.any((r) => r is! MasjidOff) || jumuah is! MasjidOff;

  MasjidSettings copyWith({
    bool? enabled,
    String? name,
    Map<PrayerSlot, MasjidRule>? rules,
    MasjidRule? jumuah,
    int? minutesBefore,
  }) => MasjidSettings(
    enabled: enabled ?? this.enabled,
    name: name ?? this.name,
    rules: rules ?? this.rules,
    jumuah: jumuah ?? this.jumuah,
    minutesBefore: minutesBefore ?? this.minutesBefore,
  );

  Map<String, Object> toJson() => {
    'enabled': enabled,
    'name': name,
    'rules': {for (final e in rules.entries) e.key.name: e.value.toJson()},
    'jumuah': jumuah.toJson(),
    'minutesBefore': minutesBefore,
  };
}

class MasjidSettingsNotifier extends AsyncNotifier<MasjidSettings> {
  SharedPreferences? _store;

  @override
  Future<MasjidSettings> build() async {
    try {
      _store = await SharedPreferences.getInstance();
    } on MissingPluginException {
      _store = null;
    }
    final raw = _store?.getString(AppConstants.prefMasjidSettings);
    if (raw == null) return const MasjidSettings();
    try {
      return MasjidSettings.fromJson(
        (jsonDecode(raw) as Map).cast<String, dynamic>(),
      );
    } on Object {
      // A damaged entry starts from the defaults.
      return const MasjidSettings();
    }
  }

  Future<void> setEnabled(bool value) =>
      _save((s) => s.copyWith(enabled: value));

  Future<void> setName(String value) =>
      _save((s) => s.copyWith(name: value.trim()));

  Future<void> setRule(PrayerSlot prayer, MasjidRule rule) {
    assert(MasjidSettings.prayers.contains(prayer));
    return _save((s) => s.copyWith(rules: {...s.rules, prayer: rule}));
  }

  /// Only [MasjidOff] or [MasjidFixed].
  Future<void> setJumuah(MasjidRule rule) {
    assert(rule is! MasjidOffset);
    return _save((s) => s.copyWith(jumuah: rule));
  }

  Future<void> setMinutesBefore(int minutes) {
    assert(MasjidSettings.minutesBeforeChoices.contains(minutes));
    return _save((s) => s.copyWith(minutesBefore: minutes));
  }

  Future<void> _save(MasjidSettings Function(MasjidSettings) change) async {
    final next = change(state.value ?? await future);
    state = AsyncData(next);
    await _store?.setString(
      AppConstants.prefMasjidSettings,
      jsonEncode(next.toJson()),
    );
  }
}

final masjidSettingsProvider =
    AsyncNotifierProvider<MasjidSettingsNotifier, MasjidSettings>(
      MasjidSettingsNotifier.new,
    );
