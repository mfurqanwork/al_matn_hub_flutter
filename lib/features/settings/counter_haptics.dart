import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final counterPreferencesProvider = Provider<SharedPreferences?>((ref) => null);

class CounterHaptics extends Notifier<bool> {
  static const _key = 'counter_haptics_enabled';

  @override
  bool build() => ref.watch(counterPreferencesProvider)?.getBool(_key) ?? true;

  Future<void> set(bool enabled) async {
    state = enabled;
    await ref.read(counterPreferencesProvider)?.setBool(_key, enabled);
  }
}

final counterHapticsProvider = NotifierProvider<CounterHaptics, bool>(
  CounterHaptics.new,
);
