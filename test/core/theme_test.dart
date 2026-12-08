import 'package:al_matn_hub_flutter/core/theme/app_palette.dart';
import 'package:al_matn_hub_flutter/core/theme/app_theme.dart';
import 'package:al_matn_hub_flutter/core/theme/theme_mode_provider.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_providers.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_settings.dart';
import 'package:al_matn_hub_flutter/features/settings/presentation/screens/settings_screen.dart';
import 'package:al_matn_hub_flutter/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../features/prayer_times/prayer_schedule_test.dart' show lahore;
import '../features/prayer_times/prayer_times_screen_test.dart'
    show FixedSettings;

void main() {
  setUpAll(tzdata.initializeTimeZones);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test("light theme keeps today's colours", () {
    final t = appTheme(Brightness.light);
    expect(t.brightness, Brightness.light);
    expect(t.scaffoldBackgroundColor, const Color(0xFFF6F5EF));
    expect(t.colorScheme.primary, const Color(0xFF176348));
    expect(t.colorScheme.primaryContainer, const Color(0xFFD9EDE2));
    expect(t.colorScheme.secondary, const Color(0xFF785D28));
    expect(t.colorScheme.surface, const Color(0xFFFFFEFA));
    expect(t.colorScheme.onSurface, const Color(0xFF202D27));
    expect(t.textTheme.bodyLarge?.fontSize, 17);
    expect(t.extension<AppPalette>(), AppPalette.light);
    expect(AppPalette.light.background, const Color(0xFFF6F5EF));
    expect(AppPalette.light.ink, const Color(0xFF1A1A1A));
    expect(AppPalette.light.emerald, const Color(0xFF007A33));
    expect(AppPalette.light.gold, const Color(0xFFD4AF37));
    expect(AppPalette.light.mushafPage, Colors.white);
  });

  test('dark theme uses the dark palette', () {
    final t = appTheme(Brightness.dark);
    expect(t.brightness, Brightness.dark);
    expect(t.extension<AppPalette>(), AppPalette.dark);
    expect(t.scaffoldBackgroundColor, AppPalette.dark.background);
    expect(t.colorScheme.surface, AppPalette.dark.card);
    expect(t.colorScheme.onSurface, AppPalette.dark.ink);
    expect(t.textTheme.bodyLarge?.fontSize, 17);
  });

  test('palette lerp and copyWith keep fields', () {
    const red = Color(0xFFFF0000);
    final changed = AppPalette.light.copyWith(ink: red);
    expect(changed.ink, red);
    expect(changed.copyWith(ink: AppPalette.light.ink), AppPalette.light);
    expect(AppPalette.light.lerp(AppPalette.dark, 0), AppPalette.light);
    expect(AppPalette.light.lerp(AppPalette.dark, 1), AppPalette.dark);
    expect(AppPalette.light.lerp(null, 0.5), AppPalette.light);
  });

  testWidgets('theme setting saves and applies dark', (tester) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: '/settings',
      routes: [
        GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          nowProvider.overrideWithValue(DateTime.utc(2026, 12, 6, 6)),
          prayerSettingsProvider.overrideWith(() => FixedSettings(lahore)),
        ],
        child: AlMatnApp(router: router),
      ),
    );
    await tester.pumpAndSettle();
    Brightness brightness() =>
        Theme.of(tester.element(find.byType(SettingsScreen))).brightness;
    expect(brightness(), Brightness.light); // the test platform is light

    final row = find.text('Theme');
    await tester.scrollUntilVisible(
      row,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('System'), findsOneWidget);
    await tester.tap(row);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(brightness(), Brightness.dark);
    expect(await loadThemeMode(), ThemeMode.dark);
  });
}
