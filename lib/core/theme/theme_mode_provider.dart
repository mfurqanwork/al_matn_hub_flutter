import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_constants.dart';

/// The saved choice, read before the first frame so a dark choice never
/// flashes light at launch. System when nothing is saved.
Future<ThemeMode> loadThemeMode() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(AppConstants.prefThemeMode);
    return ThemeMode.values.where((m) => m.name == saved).firstOrNull ??
        ThemeMode.system;
  } on MissingPluginException {
    return ThemeMode.system;
  }
}

/// Overridden in `main.dart` with [loadThemeMode]'s answer.
final initialThemeModeProvider = Provider<ThemeMode>((ref) => ThemeMode.system);

/// Settings › Appearance › Theme.
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ref.watch(initialThemeModeProvider);

  Future<void> set(ThemeMode mode) async {
    state = mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(AppConstants.prefThemeMode, mode.name);
    } on MissingPluginException {
      // Not saved where there is no storage; the choice still applies.
    }
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);
