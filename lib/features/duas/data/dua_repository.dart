import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/dua_models.dart';

/// Reads the bundled Hisnul Muslim file. Offline; never calls the network.
class DuaRepository {
  const DuaRepository([this._bundle]);

  final AssetBundle? _bundle;

  static const assetPath = 'assets/duas/hisnul_muslim.json';

  Future<DuaBook> load() async {
    final raw = await (_bundle ?? rootBundle).loadString(assetPath);
    return DuaBook.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }
}
