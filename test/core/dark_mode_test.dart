import 'dart:convert';
import 'dart:io';

import 'package:al_matn_hub_flutter/core/theme/app_palette.dart';
import 'package:al_matn_hub_flutter/core/theme/app_theme.dart';
import 'package:al_matn_hub_flutter/features/duas/domain/dua_providers.dart';
import 'package:al_matn_hub_flutter/features/duas/presentation/screens/duas_home_screen.dart';
import 'package:al_matn_hub_flutter/features/duas/presentation/widgets/tap_counter.dart';
import 'package:al_matn_hub_flutter/features/hasanat/data/deed_store.dart';
import 'package:al_matn_hub_flutter/features/hasanat/data/hasanat_providers.dart';
import 'package:al_matn_hub_flutter/features/hasanat/domain/hasanat_rules.dart';
import 'package:al_matn_hub_flutter/features/hasanat/presentation/screens/hasanat_screen.dart';
import 'package:al_matn_hub_flutter/features/notifications/domain/notification_sync.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/location_sync.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_providers.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_settings.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/presentation/screens/monthly_timetable_screen.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/presentation/screens/prayer_times_screen.dart';
import 'package:al_matn_hub_flutter/features/quran/presentation/screens/bookmarks_screen.dart';
import 'package:al_matn_hub_flutter/features/quran/presentation/screens/home_screen.dart';
import 'package:al_matn_hub_flutter/features/quran/presentation/screens/main_screen.dart';
import 'package:al_matn_hub_flutter/features/quran/presentation/screens/quran_reader_screen.dart';
import 'package:al_matn_hub_flutter/features/settings/presentation/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';
import 'package:qcf_quran_plus/qcf_quran_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../features/duas/dua_fixture.dart';
import '../features/prayer_times/prayer_schedule_test.dart' show lahore;
import '../features/prayer_times/prayer_times_screen_test.dart'
    show FixedSettings;

class _NoSync implements LocationSync {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);

  @override
  Future<LocationSyncOutcome> sync({required bool userInitiated}) async =>
      SyncSkipped();
}

final _rules = RuleBook.fromJson(
  jsonDecode(File('assets/hasanat/rules.json').readAsStringSync())
      as Map<String, dynamic>,
);

Future<void> _pumpDark(WidgetTester tester, Widget screen) async {
  tester.view.physicalSize = const Size(
    1170,
    2532,
  ); // 390 dp, as the screen tests
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    routes: [GoRoute(path: '/', builder: (_, _) => screen)],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        pageFontProvider.overrideWith((ref, page) async {}),
        locationSyncProvider.overrideWithValue(_NoSync()),
        duaBookProvider.overrideWith((ref) async => smallBook()),
        nowProvider.overrideWithValue(DateTime(2026, 12, 7, 14)),
        alertDaysProvider.overrideWithValue(null),
        prayerSettingsProvider.overrideWith(() => FixedSettings(lahore)),
        deedStoreProvider.overrideWithValue(MemoryDeedStore()),
        ruleBookProvider.overrideWith((ref) async => _rules),
        currentDayProvider.overrideWithBuild((ref, _) => '2026-12-07'),
      ],
      child: MaterialApp.router(
        theme: appTheme(Brightness.light),
        darkTheme: appTheme(Brightness.dark),
        themeMode: ThemeMode.dark,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Text drawn near-black: unreadable on the dark background.
List<String> _darkText(WidgetTester tester) => [
  for (final r in tester.renderObjectList<RenderParagraph>(
    find.byType(RichText),
  ))
    if (r.text.style?.color case final c?
        when c.a > 0.5 && c.computeLuminance() < 0.03)
      r.text.toPlainText(),
];

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (la > lb ? la + 0.05 : lb + 0.05) / (la > lb ? lb + 0.05 : la + 0.05);
}

/// White text whose nearest filled box gives it under 4.5:1 contrast.
List<String> _whiteOnPale(WidgetTester tester) {
  final hits = <String>[];
  for (final e in find.byType(RichText).evaluate()) {
    final r = e.renderObject! as RenderParagraph;
    final c = r.text.style?.color;
    if (c == null || c.computeLuminance() < 0.9) continue;
    Color? fill;
    e.visitAncestorElements((a) {
      final w = a.widget;
      if (w is Material && w.type != MaterialType.transparency) fill = w.color;
      if (w is Container && w.decoration is BoxDecoration) {
        fill = (w.decoration! as BoxDecoration).color;
      }
      if (w is DecoratedBox && w.decoration is BoxDecoration) {
        fill = (w.decoration as BoxDecoration).color;
      }
      return fill == null;
    });
    if (fill case final f? when _contrast(c, f) < 4.5) {
      hits.add(r.text.toPlainText());
    }
  }
  return hits;
}

void main() {
  setUpAll(() {
    tzdata.initializeTimeZones();
    Hive.init(Directory.systemTemp.createTempSync('dark').path);
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('no hard-coded ink or surface colours outside the palette', () {
    final banned = RegExp(
      r'Color\(0xFF1A1A1A\)|Color\(0xFFF6F5EF\)|Colors\.black\b(?![0-9])',
    );
    final hits = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final path = f.path.replaceAll(r'\', '/');
      if (path.contains('lib/core/theme/')) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (banned.hasMatch(lines[i])) hits.add('$path:${i + 1}');
      }
    }
    expect(hits, isEmpty);
  });

  final screens = <String, Widget>{
    'Home': const HomeScreen(),
    'Settings': const SettingsScreen(),
    'Duas home': const DuasHomeScreen(),
    'Hasanat': const HasanatScreen(),
    'Prayer times': const PrayerTimesScreen(),
    'Bookmarks': const BookmarksScreen(),
  };
  for (final MapEntry(key: name, value: screen) in screens.entries) {
    testWidgets('dark mode $name uses the dark background', (tester) async {
      await _pumpDark(tester, screen);
      expect(tester.takeException(), isNull);
      final scaffold = find.byType(Scaffold).first;
      final background =
          tester.widget<Scaffold>(scaffold).backgroundColor ??
          Theme.of(tester.element(scaffold)).scaffoldBackgroundColor;
      expect(background, AppPalette.dark.background);
      for (final bar in tester.widgetList<AppBar>(find.byType(AppBar))) {
        expect(bar.backgroundColor, isNot(Colors.white), reason: name);
      }
      expect(_darkText(tester), isEmpty, reason: name);
    });
  }

  testWidgets('quran page uses mushaf ink in dark mode', (tester) async {
    await _pumpDark(tester, const QuranReaderScreen(initialPage: 3));
    // The mushaf fonts don't load in tests, so its lines overflow in either
    // theme; the colours are what this checks.
    tester.takeException();
    final view = tester.widget<QuranPageView>(find.bySubtype<QuranPageView>());
    expect(view.isDarkMode, isTrue);
    expect(view.pageBackgroundColor, AppPalette.dark.mushafPage);
    expect(view.ayahStyle?.color, AppPalette.dark.mushafInk);
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, AppPalette.dark.mushafPage);
  });

  testWidgets('prayer card badges keep their colours on the green art', (
    tester,
  ) async {
    await _pumpDark(tester, const HomeScreen());
    Color badge(String text) =>
        (tester
                    .widget<Container>(
                      find
                          .ancestor(
                            of: find.text(text),
                            matching: find.byType(Container),
                          )
                          .first,
                    )
                    .decoration!
                as BoxDecoration)
            .color!;
    expect(badge('Now'), const Color(0xFF176348));
    expect(badge('Next'), const Color(0xFF785D28));
  });
  testWidgets('dark mode tap counter keeps its count readable', (tester) async {
    await _pumpDark(
      tester,
      Scaffold(
        body: Center(child: TapCounter(total: 3, left: 2, onTap: () {})),
      ),
    );
    expect(_whiteOnPale(tester), isEmpty);
  });

  testWidgets('dark mode timetable today row stays readable', (tester) async {
    await _pumpDark(tester, const MonthlyTimetableScreen());
    tester.takeException();
    expect(_whiteOnPale(tester), isEmpty);
  });

  testWidgets('dark mode tab bar is dark', (tester) async {
    await _pumpDark(tester, const MainScreen(child: SizedBox()));
    final bar = tester.widget<BottomNavigationBar>(
      find.byType(BottomNavigationBar),
    );
    final bg = bar.backgroundColor ?? AppPalette.dark.card;
    expect(bg.computeLuminance(), lessThan(0.2));
  });
}
