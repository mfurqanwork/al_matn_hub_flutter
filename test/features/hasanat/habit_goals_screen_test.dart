import 'package:al_matn_hub_flutter/features/hasanat/data/habit_providers.dart';
import 'package:al_matn_hub_flutter/features/hasanat/domain/habit_goals.dart';
import 'package:al_matn_hub_flutter/features/hasanat/presentation/screens/habit_goals_screen.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_providers.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_settings.dart';
import 'package:al_matn_hub_flutter/features/settings/presentation/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../prayer_times/prayer_schedule_test.dart' show lahore;
import '../prayer_times/prayer_times_screen_test.dart' show FixedSettings;

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  String at = '/settings/habits',
  HabitGoals? goals,
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final c = ProviderContainer(
    overrides: [
      nowProvider.overrideWithValue(DateTime.utc(2026, 12, 6, 6)),
      prayerSettingsProvider.overrideWith(() => FixedSettings(lahore)),
    ],
  );
  addTearDown(c.dispose);
  if (goals != null) await c.read(habitGoalsProvider.notifier).set(goals);
  final router = GoRouter(
    initialLocation: at,
    routes: [
      GoRoute(
        path: '/settings',
        builder: (_, _) => const SettingsScreen(),
        routes: [
          GoRoute(path: 'habits', builder: (_, _) => const HabitGoalsScreen()),
        ],
      ),
    ],
  );
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
        ),
        child: MaterialApp.router(routerConfig: router),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return c;
}

HabitGoals _goals(ProviderContainer c) => c.read(habitGoalsProvider).value!;

Finder _button(HabitItem item, String tooltip) => find.descendant(
  of: find.byKey(ValueKey('goal-${item.name}')),
  matching: find.byTooltip(tooltip),
);

void main() {
  setUpAll(tzdata.initializeTimeZones);

  testWidgets('steppers change quran pages and hadith', (tester) async {
    final c = await _pump(tester);
    await tester.tap(_button(HabitItem.quranPages, 'More'));
    await tester.pumpAndSettle();
    await tester.tap(_button(HabitItem.quranPages, 'More'));
    await tester.pumpAndSettle();
    expect(_goals(c).quranPages, 3);
    await tester.tap(_button(HabitItem.hadith, 'More'));
    await tester.pumpAndSettle();
    expect(_goals(c).hadith, 1);
    await tester.tap(_button(HabitItem.hadith, 'Fewer'));
    await tester.pumpAndSettle();
    expect(_goals(c).hadith, 0);
    final fewer = tester.widget<IconButton>(
      find.ancestor(
        of: _button(HabitItem.hadith, 'Fewer'),
        matching: find.byType(IconButton),
      ),
    );
    expect(fewer.onPressed, isNull); // 0 is the floor
    await tester.tap(_button(HabitItem.afterPrayers, 'More'));
    await tester.pumpAndSettle();
    expect(_goals(c).afterPrayers, 1);
  });

  testWidgets('ring goal picks from the four choices', (tester) async {
    final c = await _pump(tester);
    await tester.tap(find.text('Ring goal'));
    await tester.pumpAndSettle();
    for (final choice in ['5,000', '25,000', '50,000']) {
      expect(find.text(choice), findsOneWidget);
    }
    await tester.tap(find.text('25,000'));
    await tester.pumpAndSettle();
    expect(_goals(c).ringGoal, 25000);
    expect(find.text('25,000'), findsOneWidget); // the row's value
  });

  testWidgets('the last item on cannot be turned off', (tester) async {
    final c = await _pump(
      tester,
      goals: const HabitGoals(quranPages: 1, dailyAdhkar: false),
    );
    expect(find.text('Keep at least one'), findsOneWidget);
    final fewer = tester.widget<IconButton>(
      find.ancestor(
        of: _button(HabitItem.quranPages, 'Fewer'),
        matching: find.byType(IconButton),
      ),
    );
    expect(fewer.onPressed, isNull);

    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('goal-dailyAdhkar')),
        matching: find.byType(Switch),
      ),
    );
    await tester.pumpAndSettle();
    expect(_goals(c).dailyAdhkar, isTrue);
    expect(find.text('Keep at least one'), findsNothing);
    await tester.tap(_button(HabitItem.quranPages, 'Fewer'));
    await tester.pumpAndSettle();
    expect(_goals(c).quranPages, 0);
    final adhkar = tester.widget<Switch>(
      find.descendant(
        of: find.byKey(const ValueKey('goal-dailyAdhkar')),
        matching: find.byType(Switch),
      ),
    );
    expect(adhkar.onChanged, isNull);
  });

  testWidgets('settings shows the daily goal row and opens the page', (
    tester,
  ) async {
    await _pump(tester, at: '/settings');
    final row = find.text('Daily goal');
    await tester.scrollUntilVisible(
      row,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('1 page · adhkar · 10,000'), findsOneWidget);
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.text('Quran pages'), findsOneWidget);
  });

  testWidgets('daily goal page has no overflow at 1.3x on a small phone', (
    tester,
  ) async {
    await _pump(
      tester,
      size: const Size(360, 740),
      textScale: 1.3,
      goals: const HabitGoals(afterPrayers: 5, hadith: 20, quranPages: 20),
    );
    expect(tester.takeException(), isNull);
  });
}
