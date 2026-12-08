import 'dart:convert';

import 'package:flutter/services.dart' show MissingPluginException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../notifications/domain/notification_sync.dart';
import '../../prayer_times/domain/masjid_settings.dart';
import '../../prayer_times/domain/prayer_providers.dart';
import 'adhkar_session.dart';
import 'dua_models.dart';
import 'dua_providers.dart';

Future<SharedPreferences?> _prefs() async {
  try {
    return await SharedPreferences.getInstance();
  } on MissingPluginException {
    return null;
  }
}

/// The session [kind] is in now. Changes only when Fajr or Asr passes, so
/// progress isn't reloaded on every clock tick.
final adhkarSessionKeyProvider = Provider.family<String, AdhkarKind>((
  ref,
  kind,
) {
  final days = ref.watch(alertDaysProvider);
  return ref.watch(nowProvider.select((now) => sessionKey(kind, now, days)));
});

/// Which adhkar Home shows now. Changes only when Fajr or Asr passes.
final currentAdhkarProvider = Provider<AdhkarKind>((ref) {
  final days = ref.watch(alertDaysProvider);
  return ref.watch(nowProvider.select((now) => currentAdhkar(now, days)));
});

/// The after-prayer set Home offers now: the open window's (see
/// [afterPrayerWindow]) until every dua in it is read. Null with no city,
/// before the window opens, while loading, or once the set is read.
final currentAfterPrayerProvider = Provider<AdhkarKind?>((ref) {
  final days = ref.watch(alertDaysProvider);
  final masjid = ref.watch(masjidSettingsProvider).value;
  if (masjid == null) return null;
  final kind = ref.watch(
    nowProvider.select((now) => afterPrayerWindow(now, days, masjid)?.kind),
  );
  if (kind == null) return null;
  final book = ref.watch(duaBookProvider).value;
  final progress = ref.watch(adhkarProgressProvider(kind)).value;
  if (book == null || progress == null) return null;
  final ids = book.adhkar[kind] ?? const <String>[];
  return ids.every(progress.readIds.contains) ? null : kind;
});

/// Which duas of today's session are read, and the counter in progress.
/// Starts empty when a new session begins.
class AdhkarProgressNotifier extends AsyncNotifier<AdhkarProgress> {
  AdhkarProgressNotifier(this.kind);

  final AdhkarKind kind;
  SharedPreferences? _store;

  String get _prefKey => '${AppConstants.prefAdhkarProgressPrefix}${kind.name}';

  @override
  Future<AdhkarProgress> build() async {
    final key = ref.watch(adhkarSessionKeyProvider(kind));
    _store = await _prefs();
    final raw = _store?.getString(_prefKey);
    if (raw != null) {
      try {
        final saved = AdhkarProgress.fromJson(
          (jsonDecode(raw) as Map).cast<String, dynamic>(),
        );
        if (saved.key == key) return saved;
      } on Object {
        // A damaged entry starts the session afresh.
      }
    }
    return AdhkarProgress(key: key);
  }

  Future<void> markRead(String id) async {
    final p = state.value;
    if (p == null) return;
    final done = p.currentId == id;
    await _save(
      p.copyWith(
        readIds: {...p.readIds, id},
        currentId: done ? () => null : null,
        repeatsLeft: done ? () => null : null,
      ),
    );
  }

  /// [id] was recorded as a deed this session.
  Future<void> markEarned(String id) async {
    final p = state.value;
    if (p == null) return;
    await _save(p.copyWith(earnedIds: {...p.earnedIds, id}));
  }

  /// The whole set was recorded as a deed this session.
  Future<void> markSetRecorded() async {
    final p = state.value;
    if (p == null) return;
    await _save(p.copyWith(setRecorded: true));
  }

  Future<void> setCounter(String id, int left) async {
    final p = state.value;
    if (p == null) return;
    await _save(p.copyWith(currentId: () => id, repeatsLeft: () => left));
  }

  Future<void> _save(AdhkarProgress p) async {
    state = AsyncData(p);
    await _store?.setString(_prefKey, jsonEncode(p.toJson()));
  }
}

final adhkarProgressProvider =
    AsyncNotifierProvider.family<
      AdhkarProgressNotifier,
      AdhkarProgress,
      AdhkarKind
    >(AdhkarProgressNotifier.new);

/// Favourite dua ids.
class DuaFavouritesNotifier extends AsyncNotifier<Set<String>> {
  SharedPreferences? _store;

  @override
  Future<Set<String>> build() async {
    _store = await _prefs();
    final saved = _store?.getStringList(AppConstants.prefDuaFavourites);
    if (saved == null) return {};
    final migrated = {for (final id in saved) _splitInto[id] ?? id};
    if (saved.any(_splitInto.containsKey)) {
      await _store?.setStringList(AppConstants.prefDuaFavourites, [
        ...migrated,
      ]);
    }
    return migrated;
  }

  /// Duas split into separate counters (v1.5.0, v1.6.0); a favourite moves
  /// to the first part.
  static const _splitInto = {
    '66': '66a',
    '67': '67a',
    '69': '69a',
    '106': '106a',
    '243': '243a',
  };

  Future<void> toggle(String id) async {
    final current = state.value ?? const <String>{};
    final next = current.contains(id)
        ? ({...current}..remove(id))
        : {...current, id};
    state = AsyncData(next);
    await _store?.setStringList(AppConstants.prefDuaFavourites, [...next]);
  }
}

final duaFavouritesProvider =
    AsyncNotifierProvider<DuaFavouritesNotifier, Set<String>>(
      DuaFavouritesNotifier.new,
    );

/// The reader's text size, 0.8–1.6 in steps of 0.1.
class DuaFontScaleNotifier extends AsyncNotifier<double> {
  static const min = 0.8;
  static const max = 1.6;
  static const step = 0.1;

  SharedPreferences? _store;

  static double _clamp(double v) =>
      ((v.clamp(min, max) * 10).round() / 10).toDouble();

  @override
  Future<double> build() async {
    _store = await _prefs();
    return _clamp(_store?.getDouble(AppConstants.prefDuaFontScale) ?? 1.0);
  }

  Future<void> set(double value) async {
    final v = _clamp(value);
    state = AsyncData(v);
    await _store?.setDouble(AppConstants.prefDuaFontScale, v);
  }

  Future<void> increase() => set((state.value ?? 1.0) + step);
  Future<void> decrease() => set((state.value ?? 1.0) - step);
}

final duaFontScaleProvider =
    AsyncNotifierProvider<DuaFontScaleNotifier, double>(
      DuaFontScaleNotifier.new,
    );

/// Whether the reader shows the transliteration under the Arabic. On by
/// default.
class ShowTransliterationNotifier extends AsyncNotifier<bool> {
  SharedPreferences? _store;

  @override
  Future<bool> build() async {
    _store = await _prefs();
    return _store?.getBool(AppConstants.prefDuaShowTransliteration) ?? true;
  }

  Future<void> set(bool value) async {
    state = AsyncData(value);
    await _store?.setBool(AppConstants.prefDuaShowTransliteration, value);
  }
}

final showTransliterationProvider =
    AsyncNotifierProvider<ShowTransliterationNotifier, bool>(
      ShowTransliterationNotifier.new,
    );
