import 'dart:convert';

import 'package:al_matn_hub_flutter/core/constants/app_constants.dart';
import 'package:al_matn_hub_flutter/features/duas/domain/dua_models.dart';
import 'package:al_matn_hub_flutter/features/duas/domain/dua_providers.dart';
import 'package:al_matn_hub_flutter/features/duas/presentation/duas_routes.dart';
import 'package:al_matn_hub_flutter/features/duas/presentation/screens/dua_reader_screen.dart';
import 'package:al_matn_hub_flutter/features/duas/presentation/widgets/adhkar_home_card.dart';
import 'package:al_matn_hub_flutter/features/notifications/domain/notification_sync.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_providers.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_schedule.dart';
import 'package:al_matn_hub_flutter/features/settings/presentation/screens/settings_screen.dart';
import 'package:al_matn_hub_flutter/core/widgets/app_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../notifications/prayer_fixture.dart';
import '../prayer_times/settings_screens_test.dart' as settings_test;
import 'dua_fixture.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  void usePhone(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  Future<GoRouter> pumpRoutes(WidgetTester tester, String start) async {
    usePhone(tester);
    final router = GoRouter(
      initialLocation: start,
      routes: [
        GoRoute(path: '/home', builder: (_, _) => const Text('Home')),
        duasRoute,
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          duaBookProvider.overrideWith((ref) async => smallBook()),
          nowProvider.overrideWithValue(DateTime(2026, 12, 7, 10)),
          alertDaysProvider.overrideWithValue(null),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('search shows results for english and arabic queries', (
    tester,
  ) async {
    final router = await pumpRoutes(tester, '/duas/search');
    expect(find.text('Search duas...'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'perfect');
    await tester.pumpAndSettle();
    expect(find.textContaining('perfect words'), findsOneWidget);
    expect(find.textContaining('placed this at our service'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'اصبحنا');
    await tester.pumpAndSettle();
    expect(find.textContaining('reached the morning'), findsNWidgets(2));
    expect(find.textContaining('perfect words'), findsNothing);

    await tester.tap(find.textContaining('We have reached the morning'));
    await tester.pumpAndSettle();
    expect(router.state.uri.toString(), '/duas/chapter/27?dua=77');
    final reader = tester.widget<DuaReaderScreen>(find.byType(DuaReaderScreen));
    expect(reader.source, const ChapterSource(27));
    expect(reader.initialDuaId, '77');
  });

  testWidgets("empty search shows 'No duas found'", (tester) async {
    await pumpRoutes(tester, '/duas/search');
    await tester.enterText(find.byType(TextField), 'zzzz');
    await tester.pumpAndSettle();
    expect(find.text('No duas found'), findsOneWidget);
  });

  testWidgets('favourites with none shows the empty note', (tester) async {
    await pumpRoutes(tester, '/duas/favourites');
    expect(find.text('No favourites yet. Tap ★ on any dua.'), findsOneWidget);
  });

  group('home adhkar card', () {
    final days = fixtureDays();
    final fajr = days[0].times[PrayerSlot.fajr]!;
    final asr = days[0].times[PrayerSlot.asr]!;

    Future<void> pumpCard(WidgetTester tester, DateTime now) async {
      final router = GoRouter(
        initialLocation: '/home',
        routes: [
          GoRoute(
            path: '/home',
            builder: (_, _) => const Scaffold(body: AdhkarHomeCard()),
          ),
          duasRoute,
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            duaBookProvider.overrideWith((ref) async => smallBook()),
            nowProvider.overrideWithValue(now),
            alertDaysProvider.overrideWithValue(days),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('home adhkar card says Morning Adhkar 1 of 2 after fajr', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        '${AppConstants.prefAdhkarProgressPrefix}morning': jsonEncode({
          'key': 'morning:2026-12-07',
          'readIds': ['77'],
        }),
      });
      await pumpCard(tester, fajr.add(const Duration(hours: 1)));
      expect(find.text('Morning Adhkar'), findsOneWidget);
      expect(find.text('1 of 2'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => w is AppIcon && w.icon == AppIcons.sunrise,
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Morning Adhkar'));
      await tester.pumpAndSettle();
      expect(find.byType(DuaReaderScreen), findsOneWidget);
    });

    testWidgets('home adhkar card says Evening after asr', (tester) async {
      await pumpCard(tester, asr.add(const Duration(minutes: 5)));
      expect(find.text('Evening Adhkar'), findsOneWidget);
      expect(find.text('0 of 3'), findsOneWidget);
      expect(
        find.byWidgetPredicate((w) => w is AppIcon && w.icon == AppIcons.isha),
        findsOneWidget,
      );
    });

    testWidgets('home adhkar card says Done for today when all read', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        '${AppConstants.prefAdhkarProgressPrefix}morning': jsonEncode({
          'key': 'morning:2026-12-07',
          'readIds': ['77', '78'],
        }),
      });
      await pumpCard(tester, fajr.add(const Duration(hours: 1)));
      expect(find.text('Done for today'), findsOneWidget);
    });
  });

  testWidgets('about lists the Hisnul Muslim credit', (tester) async {
    ensureTimeZones();
    await settings_test.pump(tester, const SettingsScreen());
    const credit = 'Duas: Hisnul Muslim, al-Qahtani · text via hisnmuslim.com';
    await tester.scrollUntilVisible(find.text(credit), 200);
    expect(find.text(credit), findsOneWidget);
  });
}
