import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../domain/update_logic.dart';

abstract interface class UpdateService {
  bool get supported;
  Stream<UpdateState> get changes;
  Future<UpdateState> check();
  Future<UpdateState> start();
  Future<UpdateState> complete();
  Future<void> openStore();
}

class PlayUpdateService implements UpdateService {
  static const _channel = MethodChannel('almatnhub/play_updates');
  final _events = StreamController<UpdateState>.broadcast();

  PlayUpdateService() {
    if (supported) {
      _channel.setMethodCallHandler((call) async {
        if (call.method == 'state') {
          _events.add(UpdateState.fromPlay(call.arguments as Map));
        }
      });
    }
  }

  void dispose() {
    if (supported) _channel.setMethodCallHandler(null);
    _events.close();
  }

  @override
  bool get supported =>
      !kIsWeb &&
      kReleaseMode &&
      defaultTargetPlatform == TargetPlatform.android;

  @override
  Stream<UpdateState> get changes => _events.stream;

  Future<UpdateState> _request(String method) async => UpdateState.fromPlay(
    (await _channel.invokeMapMethod<Object?, Object?>(method))!,
  );

  @override
  Future<UpdateState> check() => _request('check');
  @override
  Future<UpdateState> start() => _request('start');
  @override
  Future<UpdateState> complete() => _request('complete');
  @override
  Future<void> openStore() => _channel.invokeMethod<void>('store');
}

final updateServiceProvider = Provider<UpdateService>((ref) {
  final service = PlayUpdateService();
  ref.onDispose(service.dispose);
  return service;
});

final installedVersionProvider = FutureProvider<String>(
  (ref) async => (await PackageInfo.fromPlatform()).version,
);
