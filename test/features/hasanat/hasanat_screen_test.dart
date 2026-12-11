import 'dart:convert';
import 'dart:io';

import 'package:al_matn_hub_flutter/features/hasanat/data/deed_recorder.dart';
import 'package:al_matn_hub_flutter/features/hasanat/data/deed_store.dart';
import 'package:al_matn_hub_flutter/features/hasanat/data/hasanat_providers.dart';
import 'package:al_matn_hub_flutter/features/hasanat/domain/deed.dart';
import 'package:al_matn_hub_flutter/features/hasanat/domain/deed_pricing.dart';
import 'package:al_matn_hub_flutter/features/hasanat/domain/hasanat_format.dart';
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

Deed _price(
  DeedKind kind,
  String ref, {
  int units = 0,
  int reps = 1,
  DateTime? t,
}) => priceDeed(
  rules: _rules,
  kind: kind,
  ref: ref,
  units: units,
  reps: reps,
  t: t ?? _now.subtract(const Duration(hours: 1)),
);

/// A store with only today's page and morning adhkar: the minimum met.
Future<MemoryDeedStore> _metToday() async {
  final s = MemoryDeedStore();
  await s.add(_price(DeedKind.quranPage, 'p1', units: 139)); // 1,390
  await s.add(_price(DeedKind.adhkarSet, 'morning'));
  await s.setRulesVersion(_rules.version);
  return s;
}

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
        GoRoute(
          path: '/tile',
          builder: (_, _) => const Scaffold(
            body: Center(
              child: SizedBox(
                width: 170,
                child: HasanatHomeCard(compact: true),
              ),
            ),
          ),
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

  testWidgets('habits card shows ring, streak and checklist', (tester) async {
    await pumpApp(tester, deedStore: await _metToday());
    final card = find.byKey(const ValueKey('habits-card'));
    expect(card, findsOneWidget);
    Finder inCard(String text) =>
        find.descendant(of: card, matching: find.text(text));
    expect(inCard('${_ringTotal()} / 10,000'), findsOneWidget);
    expect(inCard('1-day streak'), findsOneWidget);
    expect(inCard('Freeze ready'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('habit-item-quranPages')),
        matching: find.text('✓'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('habit-item-dailyAdhkar')),
        matching: find.text('✓'),
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'broken streak says Start again today; new user says Start your streak today',
    (tester) async {
      await pumpApp(tester); // deeds today, minimum not met, nothing before
      expect(find.text('Start your streak today'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('habit-item-dailyAdhkar')),
          matching: find.text('○'),
        ),
        findsOneWidget,
      );

      final broken = MemoryDeedStore();
      final monday = DateTime(2026, 11, 30, 9);
      await broken.add(_price(DeedKind.quranPage, 'p1', units: 139, t: monday));
      await broken.add(_price(DeedKind.adhkarSet, 'morning', t: monday));
      await broken.setRulesVersion(_rules.version);
      await tester.pumpWidget(const SizedBox());
      await pumpApp(tester, deedStore: broken);
      expect(find.text('Start again today'), findsOneWidget);
      // The streak broke last week, so this week's freeze is unspent.
      expect(find.text('Freeze ready'), findsOneWidget);
    },
  );

  testWidgets('week row shows seven marks starting Monday', (tester) async {
    await pumpApp(tester);
    String label(int i) => tester
        .widget<Text>(
          find
              .descendant(
                of: find.byKey(ValueKey('habit-day-$i')),
                matching: find.byType(Text),
              )
              .first,
        )
        .data!;
    expect(
      [for (var i = 0; i < 7; i++) label(i)],
      ['M', 'T', 'W', 'T', 'F', 'S', 'S'],
    );
    // Monday is before the first deed; Wednesday on is still to come.
    for (final i in [0, 2, 6]) {
      expect(
        find.descendant(
          of: find.byKey(ValueKey('habit-day-$i')),
          matching: find.text('·'),
        ),
        findsOneWidget,
        reason: 'day $i',
      );
    }
  });

  testWidgets('home tile shows the streak', (tester) async {
    await pumpApp(tester, at: '/tile', deedStore: await _metToday());
    expect(find.text('✦ 1-day streak'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await pumpApp(tester, at: '/tile');
    expect(find.textContaining('streak'), findsNothing);
  });

  testWidgets('habits card has no overflow at 1.3x', (tester) async {
    await pumpApp(tester, textScale: 1.3, deedStore: await _metToday());
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('habits-card')), findsOneWidget);
  });

  testWidgets('today tab splits stated 2,390 and general 10', (tester) async {
    await pumpApp(tester);
    expect(find.text('2,400'), findsOneWidget); // header
    expect(find.text('4'), findsOneWidget); // noor
    await tester.scrollUntilVisible(
      find.text('From the general rule'),
      200,
      scrollable: _listOf('today'),
    );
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
    await tester.scrollUntilVisible(
      find.text('Duas & adhkar · 1'),
      200,
      scrollable: _listOf('today'),
    );
    await tester.ensureVisible(find.text('Duas & adhkar · 1'));
    await tester.pumpAndSettle();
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

/// Today's hasanat in [_metToday], as the ring shows it.
String _ringTotal() {
  final h =
      _price(DeedKind.quranPage, 'p1', units: 139).h +
      _price(DeedKind.adhkarSet, 'morning').h;
  return groupThousands(h);
}
