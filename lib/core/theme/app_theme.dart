import 'package:flutter/material.dart';

import 'app_palette.dart';

/// The reading theme: the emerald and cream of the light app, or its dark
/// counterpart from [AppPalette.dark].
ThemeData appTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final palette = dark ? AppPalette.dark : AppPalette.light;
  final colors = dark
      ? ColorScheme.fromSeed(
          seedColor: const Color(0xFF176348),
          brightness: Brightness.dark,
          surface: palette.card,
          onSurface: palette.ink,
        )
      : ColorScheme.fromSeed(
          seedColor: const Color(0xFF176348),
          primary: const Color(0xFF176348),
          primaryContainer: const Color(0xFFD9EDE2),
          secondary: const Color(0xFF785D28),
          surface: const Color(0xFFFFFEFA),
          onSurface: const Color(0xFF202D27),
        );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: colors,
    extensions: [palette],
  );
  return base.copyWith(
    scaffoldBackgroundColor: palette.background,
    appBarTheme: AppBarTheme(
      backgroundColor: colors.surface,
      foregroundColor: colors.onSurface,
      scrolledUnderElevation: 0,
      elevation: 0,
    ),
    textTheme: base.textTheme.copyWith(
      titleLarge: base.textTheme.titleLarge?.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w700,
      ),
      titleMedium: base.textTheme.titleMedium?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: base.textTheme.bodyLarge?.copyWith(fontSize: 17, height: 1.6),
      bodySmall: base.textTheme.bodySmall?.copyWith(fontSize: 13, height: 1.4),
    ),
  );
}
