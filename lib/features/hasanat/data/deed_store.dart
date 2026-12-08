import 'package:hive/hive.dart';

import '../domain/deed.dart';

/// Every recorded deed, oldest first. Append-only, except when the rules
/// change and past deeds are re-priced.
abstract class DeedStore {
  Future<void> add(Deed d);
  List<Deed> all();
  Future<void> replaceAll(List<Deed> deeds);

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
  List<Deed> all() => List.unmodifiable(_deeds);

  @override
  Future<void> replaceAll(List<Deed> deeds) async => _deeds
    ..clear()
    ..addAll(deeds);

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
  List<Deed> all() => [
    for (final m in _box.values) Deed.fromJson(m.cast<String, dynamic>()),
  ];

  @override
  Future<void> replaceAll(List<Deed> deeds) async {
    await _box.clear();
    await _box.addAll([for (final d in deeds) d.toJson()]);
  }

  @override
  int? get rulesVersion => _meta.get('rulesVersion') as int?;

  @override
  Future<void> setRulesVersion(int v) => _meta.put('rulesVersion', v);
}
