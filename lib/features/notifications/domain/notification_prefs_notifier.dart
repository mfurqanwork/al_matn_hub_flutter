import 'package:flutter/services.dart' show MissingPluginException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import 'notification_prefs.dart';
import 'notification_types.dart';

/// The notification switches, saved in SharedPreferences.
class NotificationPrefsNotifier extends AsyncNotifier<NotificationPrefs> {
  SharedPreferences? _prefs;

  @override
  Future<NotificationPrefs> build() async {
    try {
      _prefs = await SharedPreferences.getInstance();
    } on MissingPluginException {
      _prefs = null;
    }
    final p = _prefs;
    if (p == null) return NotificationPrefs.defaults;
    return NotificationPrefs(
      allowed: p.getBool(AppConstants.prefNotificationsAllowed) ?? false,
      exactTiming: p.getBool(AppConstants.prefNotificationsExact) ?? false,
      enabled: {
        for (final kind in NotificationKind.values)
          if (p.getBool(_kindKey(kind)) case final on?) kind: on,
      },
    );
  }

  NotificationPrefs get _current => state.value ?? NotificationPrefs.defaults;

  Future<void> setAllowed(bool value) async {
    state = AsyncData(_current.copyWith(allowed: value));
    await _prefs?.setBool(AppConstants.prefNotificationsAllowed, value);
  }

  Future<void> setExactTiming(bool value) async {
    state = AsyncData(_current.copyWith(exactTiming: value));
    await _prefs?.setBool(AppConstants.prefNotificationsExact, value);
  }

  Future<void> setEnabled(NotificationKind kind, bool value) async {
    state = AsyncData(
      _current.copyWith(enabled: {..._current.enabled, kind: value}),
    );
    await _prefs?.setBool(_kindKey(kind), value);
  }

  static String _kindKey(NotificationKind kind) =>
      '${AppConstants.prefNotificationKindPrefix}${kind.name}';
}

final notificationPrefsProvider =
    AsyncNotifierProvider<NotificationPrefsNotifier, NotificationPrefs>(
      NotificationPrefsNotifier.new,
    );
