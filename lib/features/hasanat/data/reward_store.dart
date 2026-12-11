import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../domain/rewards.dart';

/// Serialize the read, affordability check and single Hive write.
class RewardStore extends ValueNotifier<Rewards> {
  RewardStore(String? saved, this._write)
    : super(
        saved == null ? const Rewards() : Rewards.fromJson(jsonDecode(saved)),
      );
  final Future<void> Function(String) _write;
  Rewards get current => value;
  Future<void> _tail = Future.value();
  Future<void> get idle => _tail;

  Future<void> update(Rewards Function(Rewards) change) {
    final result = _tail.then((_) async {
      final next = change(value);
      if (identical(next, value)) return;
      await _write(jsonEncode(next.toJson()));
      value = next;
    });
    _tail = result.catchError((Object _) {});
    return result;
  }
}
