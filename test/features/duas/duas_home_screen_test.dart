import 'package:al_matn_hub_flutter/features/duas/domain/dua_providers.dart';
import 'package:al_matn_hub_flutter/features/duas/domain/duas_prefs_notifier.dart';
import 'package:al_matn_hub_flutter/features/duas/presentation/duas_routes.dart';
import 'package:al_matn_hub_flutter/features/duas/presentation/widgets/dua_category_card.dart';
import 'package:al_matn_hub_flutter/features/quran/presentation/screens/main_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dua_fixture.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<GoRouter> pumpDuas(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final router = GoRouter(initialLocation: '/duas', routes: [duasRoute]);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [duaBookProvider.overrideWith((ref) async => smallBook())],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  String location(GoRouter r) =>
      r.state.uri.toString();

  testWidgets('grid shows Morning then Evening first', (tester) async {
    await pumpDuas(tester);
    final titles = tester
        .widgetList<DuaCategoryCard>(find.byType(DuaCategoryCard))
        .map((c) => c.category.title)
        .toList();
    expect(titles.take(2), ['Morning Adhkar', 'Evening Adhkar']);
    expect(find.text('Duas'), findsOneWidget);
  });

  testWidgets('tapping Morning opens /duas/adhkar/morning', (tester) async {
    final router = await pumpDuas(tester);
    await tester.tap(find.text('Morning Adhkar'));
    await tester.pumpAndSettle();
    expect(location(router), '/duas/adhkar/morning');
  });

  testWidgets('single-chapter category opens its chapter', (tester) async {
    final router = await pumpDuas(tester);
    await tester.tap(find.text('Travel'));
    await tester.pumpAndSettle();
    expect(location(router), '/duas/chapter/96');
  });

  testWidgets('multi-chapter category opens its chapter list', (tester) async {
    final router = await pumpDuas(tester);
    await tester.tap(find.text('Daily Life'));
    await tester.pumpAndSettle();
    expect(location(router), '/duas/category/daily');
    expect(find.text('Invocation for traveling'), findsOneWidget);
    expect(
      find.text('Words of remembrance for morning and evening'),
      findsOneWidget,
    );
    await tester.tap(find.text('Invocation for traveling'));
    await tester.pumpAndSettle();
    expect(location(router), '/duas/chapter/96');
  });

  testWidgets('-A and +A step the text size', (tester) async {
    await pumpDuas(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DuaCategoryCard).first),
    );
    await tester.tap(find.byTooltip('Larger text'));
    await tester.pumpAndSettle();
    expect(container.read(duaFontScaleProvider).value, closeTo(1.1, 1e-9));
    await tester.tap(find.byTooltip('Smaller text'));
    await tester.tap(find.byTooltip('Smaller text'));
    await tester.pumpAndSettle();
    expect(container.read(duaFontScaleProvider).value, closeTo(0.9, 1e-9));
  });

  test(
    'Duas tab is selected on /duas routes and Bookmarks moved to index 4',
    () {
      expect(tabIndexFor('/home'), 0);
      expect(tabIndexFor('/quran/reader?page=3'), 1);
      expect(tabIndexFor('/hadith/bukhari'), 2);
      expect(tabIndexFor('/duas'), 3);
      expect(tabIndexFor('/duas/adhkar/morning?dua=77'), 3);
      expect(tabIndexFor('/bookmarks'), 4);
      expect(tabIndexFor('/settings'), 0);
      expect(tabRoutes, ['/home', '/quran', '/hadith', '/duas', '/bookmarks']);
    },
  );
}
