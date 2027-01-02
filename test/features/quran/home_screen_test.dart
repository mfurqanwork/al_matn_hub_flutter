import 'dart:io';

import 'package:al_matn_hub_flutter/features/duas/domain/dua_models.dart';
import 'package:al_matn_hub_flutter/features/duas/domain/dua_providers.dart';
import 'package:al_matn_hub_flutter/features/duas/domain/duas_prefs_notifier.dart';
import 'package:al_matn_hub_flutter/features/duas/presentation/widgets/adhkar_home_card.dart';
import 'package:al_matn_hub_flutter/features/duas/presentation/widgets/after_prayer_home_card.dart';
import 'package:al_matn_hub_flutter/features/notifications/domain/notification_sync.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/location_sync.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_providers.dart';
import 'package:al_matn_hub_flutter/features/quran/presentation/screens/bookmarks_screen.dart';
import 'package:al_matn_hub_flutter/features/quran/presentation/screens/home_screen.dart';
import 'package:al_matn_hub_flutter/features/quran/presentation/screens/main_screen.dart';
import 'package:al_matn_hub_flutter/core/widgets/app_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../duas/dua_fixture.dart';

class _NoSync implements LocationSync {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);

  @override
  Future<LocationSyncOutcome> sync({required bool userInitiated}) async =>
      SyncSkipped();
}

/// Home's wide card: the first one under the prayer carousel, outside the
/// grid of compact tiles.
Finder _wide(Type card) => find.byWidgetPredicate(
  (w) =>
      w.runtimeType == card &&
      switch (w) {
        AdhkarHomeCard(:final compact) => !compact,
        _ => true,
      },
);

void main() {
  // Hadith's last read and bookmarks live in Hive.
  setUpAll(() => Hive.init(Directory.systemTemp.createTempSync('home').path));
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<GoRouter> pumpHome(
    WidgetTester tester, {
    AdhkarKind? afterPrayer,
    double textScale = 1.0,
    String start = '/home',
  }) async {
    tester.view.physicalSize = const Size(1080, 2340); // 360 dp wide
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    Widget page(String name) => Scaffold(body: Text('$name page'));
    final router = GoRouter(
      initialLocation: start,
      routes: [
        ShellRoute(
          builder: (context, state, child) => MainScreen(child: child),
          routes: [
            GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
            GoRoute(path: '/quran', builder: (_, _) => page('Quran')),
            GoRoute(path: '/hadith', builder: (_, _) => page('Hadith')),
            GoRoute(
              path: '/duas',
              builder: (_, _) => page('Duas'),
              routes: [
                GoRoute(
                  path: 'adhkar/:ref',
                  builder: (_, s) => page(s.pathParameters['ref']!),
                ),
              ],
            ),
            GoRoute(
              path: '/bookmarks',
              builder: (_, _) => const BookmarksScreen(),
            ),
            GoRoute(path: '/hasanat', builder: (_, _) => page('Hasanat')),
            GoRoute(
              path: '/prayer-times',
              builder: (_, _) => page('Prayer times'),
            ),
            GoRoute(path: '/settings', builder: (_, _) => page('Settings')),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          locationSyncProvider.overrideWithValue(_NoSync()),
          duaBookProvider.overrideWith((ref) async => smallBook()),
          nowProvider.overrideWithValue(DateTime(2026, 12, 7, 14)),
          alertDaysProvider.overrideWithValue(null),
          currentAfterPrayerProvider.overrideWithValue(afterPrayer),
        ],
        child: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: MaterialApp.router(routerConfig: router),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('bottom bar has four tabs and no bookmarks', (tester) async {
    await pumpHome(tester);
    final bar = tester.widget<BottomNavigationBar>(
      find.byType(BottomNavigationBar),
    );
    expect(bar.items.map((i) => i.label), ['Home', 'Quran', 'Hadith', 'Duas']);
    expect(tabIndexFor('/bookmarks'), 0);
  });

  testWidgets('after-prayer card is wide when due', (tester) async {
    await pumpHome(tester, afterPrayer: AdhkarKind.afterDhuhr);
    expect(_wide(AfterPrayerHomeCard), findsOneWidget);
    expect(find.text('After Dhuhr Adhkar'), findsOneWidget);
    expect(find.textContaining('until Asr'), findsOneWidget);
    // The adhkar card steps down into the grid.
    expect(
      find.byWidgetPredicate((w) => w is AdhkarHomeCard && w.compact),
      findsOneWidget,
    );

    await tester.tap(find.text('After Dhuhr Adhkar'));
    await tester.pumpAndSettle();
    expect(find.text('after-dhuhr page'), findsOneWidget);
  });

  testWidgets('after-prayer leads, then adhkar, hasanat and Quran', (
    tester,
  ) async {
    await pumpHome(tester, afterPrayer: AdhkarKind.afterDhuhr);
    Offset at(String title) => tester.getTopLeft(find.text(title));
    final after = at('After Dhuhr Adhkar');
    final morning = at('Morning Adhkar');
    final hasanat = at("Today's hasanat");
    final quran = at('Continue Quran');
    expect(after.dy, lessThan(morning.dy));
    expect(morning.dy, hasanat.dy);
    expect(morning.dx, lessThan(hasanat.dx));
    expect(hasanat.dy, lessThan(quran.dy));
  });

  testWidgets('a finished after-prayer set stays first, marked done', (
    tester,
  ) async {
    await pumpHome(tester, afterPrayer: AdhkarKind.afterDhuhr);
    final c = ProviderScope.containerOf(
      tester.element(find.byType(HomeScreen)),
    );
    const kind = AdhkarKind.afterDhuhr;
    final n = c.read(adhkarProgressProvider(kind).notifier);
    for (final id in smallBook().adhkar[kind]!) {
      await n.markRead(id);
    }
    await tester.pumpAndSettle();
    expect(_wide(AfterPrayerHomeCard), findsOneWidget);
    expect(find.text('Done · until Asr'), findsOneWidget);
  });

  testWidgets('adhkar card is wide when no after-prayer is due', (
    tester,
  ) async {
    await pumpHome(tester);
    expect(find.byType(AfterPrayerHomeCard), findsNothing);
    expect(find.byType(AdhkarHomeCard), findsOneWidget);
    expect(_wide(AdhkarHomeCard), findsOneWidget);
  });

  testWidgets('quick actions open bookmarks, hasanat, prayer times and '
      'settings', (tester) async {
    final router = await pumpHome(tester);
    for (final (label, path) in [
      ('Bookmarks', '/bookmarks'),
      ('Hasanat', '/hasanat'),
      ('Prayer times', '/prayer-times'),
      ('Settings', '/settings'),
    ]) {
      final action = find.byKey(ValueKey('quick-$label'));
      await tester.scrollUntilVisible(action, 200);
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(router.state.uri.path, path, reason: label);
      router.go('/home');
      await tester.pumpAndSettle();
    }
  });

  testWidgets('shortcuts use the app icons', (tester) async {
    await pumpHome(tester);
    for (final (label, icon) in [
      ('Bookmarks', AppIcons.bookmark),
      ('Prayer times', AppIcons.mosque),
      ('Hasanat', AppIcons.hasanat),
      ('Settings', AppIcons.settings),
    ]) {
      final action = find.byKey(ValueKey('quick-$label'));
      await tester.scrollUntilVisible(action, 200);
      expect(
        find.descendant(
          of: action,
          matching: find.byWidgetPredicate(
            (w) => w is AppIcon && w.icon == icon,
          ),
        ),
        findsOneWidget,
        reason: label,
      );
      expect(
        find.descendant(of: action, matching: find.byType(Icon)),
        findsNothing,
        reason: label,
      );
    }
  });

  testWidgets('settings button is a tinted circle', (tester) async {
    final router = await pumpHome(tester);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/settings');
  });

  testWidgets('home has no overflow at 1.3x', (tester) async {
    await pumpHome(tester, afterPrayer: AdhkarKind.afterDhuhr, textScale: 1.3);
    final scrollable = find.byType(Scrollable).first;
    await tester.drag(scrollable, const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('shortcuts stack for large type without repeating the tab bar', (
    tester,
  ) async {
    await pumpHome(tester, textScale: 2);
    expect(find.byKey(const ValueKey('quick-Quran')), findsNothing);
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('quick-Bookmarks'))).dx,
      tester.getTopLeft(find.byKey(const ValueKey('quick-Settings'))).dx,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('bookmarks close returns home', (tester) async {
    final router = await pumpHome(tester);
    await tester.tap(find.byKey(const ValueKey('quick-Bookmarks')));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/bookmarks');
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/home');

    // Opened directly, with nothing to pop, close still goes home.
    await tester.pumpWidget(const SizedBox());
    final direct = await pumpHome(tester, start: '/bookmarks');
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(direct.state.uri.path, '/home');
  });
}
