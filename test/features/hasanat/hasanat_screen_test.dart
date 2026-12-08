import 'dart:convert';
import 'dart:io';

import 'package:al_matn_hub_flutter/features/hasanat/data/deed_recorder.dart';
import 'package:al_matn_hub_flutter/features/hasanat/data/deed_store.dart';
import 'package:al_matn_hub_flutter/features/hasanat/data/hasanat_providers.dart';
import 'package:al_matn_hub_flutter/features/hasanat/domain/deed.dart';
import 'package:al_matn_hub_flutter/features/hasanat/domain/deed_pricing.dart';
import 'package:al_matn_hub_flutter/features/hasanat/domain/hasanat_rules.dart';
import 'package:al_matn_hub_flutter/features/hasanat/presentation/hasanat_routes.dart';
import 'package:al_matn_hub_flutter/features/hasanat/presentation/widgets/hasanat_home_card.dart';
import 'package:al_matn_hub_flutter/features/hasanat/presentation/widgets/hasanat_note_switch_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _rules = RuleBook.fromJson(
  jsonDecode(File('assets/hasanat/rules.json').readAsStringSync())
      as Map<String, dynamic>,
);
final _now = DateTime(2026, 12, 8, 12);

Deed _price(DeedKind kind, String ref, {int units = 0, int reps = 1}) =>
    priceDeed(
      rules: _rules,
      kind: kind,
      ref: ref,
      units: units,
      reps: reps,
      t: _now.subtract(const Duration(hours: 1)),
    );

/// The scrollable of one tab's list (a SelectableText has its own).
Finder _listOf(String tab) => find
    .descendant(
      of: find.byKey(ValueKey('hasanat-$tab-list')),
      matching: find.byType(Scrollable),
    )
    .first;

void main() {
  late MemoryDeedStore store;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = MemoryDeedStore();
    await store.add(_price(DeedKind.quranPage, 'p1', units: 139)); // 1,390
    await store.add(_price(DeedKind.dua, 'd258', units: 800, reps: 100));
    await store.add(
      _price(DeedKind.hadith, 'bukhari:Sahih al-Bukhari 1', units: 300),
    );
    await store.setRulesVersion(_rules.version);
  });

  Future<void> pumpApp(
    WidgetTester tester, {
    String at = '/hasanat',
    double textScale = 1.0,
    DeedStore? deedStore,
  }) async {
    tester.view.physicalSize = const Size(1080, 2340); // 360 dp wide
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: at,
      routes: [
        GoRoute(
          path: '/home',
          builder: (_, _) => const Scaffold(body: HasanatHomeCard()),
        ),
        hasanatRoute,
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deedStoreProvider.overrideWithValue(deedStore ?? store),
          ruleBookProvider.overrideWith((ref) async => _rules),
          deedClockProvider.overrideWithValue(() => _now),
        ],
        child: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: MaterialApp.router(routerConfig: router),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets("home card shows today's hasanat 2,400 and opens /hasanat", (
    tester,
  ) async {
    await pumpApp(tester, at: '/home');
    expect(find.text("Today's hasanat"), findsOneWidget);
    expect(find.text('2,400'), findsOneWidget);
    await tester.tap(find.text("Today's hasanat"));
    await tester.pumpAndSettle();
    expect(find.text('Hasanat'), findsOneWidget);
    expect(
      find.text('at the least — Allah multiplies as He wills'),
      findsOneWidget,
    );
  });

  testWidgets('today tab splits stated 2,390 and general 10', (tester) async {
    await pumpApp(tester);
    expect(find.text('2,400'), findsOneWidget); // header
    expect(find.text('3'), findsOneWidget); // noor
    expect(find.text('From stated amounts'), findsOneWidget);
    expect(find.text('2,390'), findsOneWidget);
    expect(find.text('From the general rule'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('+1,390'),
      200,
      scrollable: _listOf('today'),
    );
    expect(find.text('+1,390'), findsOneWidget); // latest deeds
  });

  testWidgets("a source row opens that source's deeds with calculations", (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Quran · 1 page'));
    await tester.pumpAndSettle();
    expect(find.text('Quran today'), findsOneWidget);
    expect(find.textContaining('139 letters × 10'), findsOneWidget);
    expect(find.textContaining('at-Tirmidhi 2910'), findsOneWidget);
  });

  testWidgets('sources tab lists every rule with its reference', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.widgetWithText(Tab, 'Sources'));
    await tester.pumpAndSettle();
    for (final rule in _rules.rules) {
      await tester.scrollUntilVisible(
        find.text(rule.reference),
        200,
        scrollable: _listOf('sources'),
      );
      expect(find.text(rule.reference), findsOneWidget, reason: rule.id);
    }
  });

  testWidgets('week tab shows seven bars', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.widgetWithText(Tab, 'Week'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 7; i++) {
      expect(find.byKey(ValueKey('week-bar-$i')), findsOneWidget);
    }
    expect(find.text('All time'), findsOneWidget);
  });

  testWidgets('settings switch turns the reading note off', (tester) async {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: const MaterialApp(home: Scaffold(body: HasanatNoteSwitchTile())),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Show hasanat while reading'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    await tester.tap(find.text('Show hasanat while reading'));
    await tester.pumpAndSettle();
    expect(c.read(showHasanatNoteProvider), isFalse);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
  });

  testWidgets('hasanat page has no overflow at 1.3x text', (tester) async {
    await pumpApp(tester, textScale: 1.3);
    expect(tester.takeException(), isNull);
    for (final tab in ['Week', 'Sources', 'Today']) {
      await tester.tap(find.widgetWithText(Tab, tab));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: tab);
    }
    await tester.tap(find.text('Duas & adhkar · 1'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Duas & adhkar today'), findsOneWidget);
  });

  for (final at in ['/hasanat', '/hasanat/deeds?source=quran']) {
    testWidgets('$at shows an error, not a spinner, when deeds fail', (
      tester,
    ) async {
      await pumpApp(tester, at: at, deedStore: _BrokenStore());
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text("Couldn't load your hasanat."), findsOneWidget);
    });
  }
}

class _BrokenStore extends MemoryDeedStore {
  @override
  int? get rulesVersion => 1;

  @override
  List<Deed> all() => throw StateError('broken');
}
