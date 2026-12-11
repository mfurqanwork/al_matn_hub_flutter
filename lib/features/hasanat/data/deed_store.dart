import 'package:hive/hive.dart';

import '../domain/deed.dart';

/// Every recorded deed, oldest first. Append-only, except when the rules
/// change and past deeds are re-priced.
abstract class DeedStore {
  Future<void> add(Deed d);
  Future<void> appendRestored(Iterable<Deed> deeds);

  /// The deeds this version can read; an entry it can't is skipped.
  List<Deed> all();

  /// Writes [deeds] over the ones [all] returned, one for one and in place,
  /// so nothing is lost if the app stops halfway.
  Future<void> rewrite(List<Deed> deeds);

  /// The rules version the stored deeds were priced under; null if never.
  int? get rulesVersion;
  Future<void> setRulesVersion(int v);
}

class MemoryDeedStore implements DeedStore {
  final _deeds = <Deed>[];
  int? _version;

  @override
  Future<void> add(Deed d) async => _deeds.add(d);

  @override
  Future<void> appendRestored(Iterable<Deed> deeds) async =>
      _deeds.addAll(deeds);

  @override
  List<Deed> all() => List.unmodifiable(_deeds);

  @override
  Future<void> rewrite(List<Deed> deeds) async {
    assert(deeds.length == _deeds.length);
    _deeds.setAll(0, deeds);
  }

  @override
  int? get rulesVersion => _version;

  @override
  Future<void> setRulesVersion(int v) async => _version = v;
}

/// Deeds as plain maps in the Hive box `deeds` (auto-increment keys, so no
/// adapter), and the rules version in the box `deeds_meta`.
class HiveDeedStore implements DeedStore {
  HiveDeedStore._(this._box, this._meta);

  static Future<HiveDeedStore> open() async => HiveDeedStore._(
    await Hive.openBox<Map>('deeds'),
    await Hive.openBox<Object>('deeds_meta'),
  );

  final Box<Map> _box;
  final Box<Object> _meta;

  @override
  Future<void> add(Deed d) => _box.add(d.toJson());

  @override
  Future<void> appendRestored(Iterable<Deed> deeds) async {
    await _box.addAll(deeds.map((d) => d.toJson()));
  }

  /// Readable entries with their keys. One this version can't read (a kind
  /// from a newer version, a damaged map) is left in the box and skipped.
  List<(dynamic, Deed)> _entries() => [
    for (final key in _box.keys)
      if (_read(_box.get(key)) case final d?) (key, d),
  ];

  static Deed? _read(Map? m) {
    if (m == null) return null;
    try {
      return Deed.fromJson(m.cast<String, dynamic>());
    } catch (_) {
      return null;
    }
  }

  @override
  List<Deed> all() => [for (final (_, d) in _entries()) d];

  @override
  Future<void> rewrite(List<Deed> deeds) async {
    final entries = _entries();
    assert(deeds.length == entries.length);
    await _box.putAll({
      for (var i = 0; i < entries.length; i++) entries[i].$1: deeds[i].toJson(),
    });
  }

  @override
  int? get rulesVersion => _meta.get('rulesVersion') as int?;

  @override
  Future<void> setRulesVersion(int v) => _meta.put('rulesVersion', v);
}
