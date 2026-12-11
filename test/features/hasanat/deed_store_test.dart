import 'dart:convert';
import 'dart:io';

import 'package:al_matn_hub_flutter/features/duas/domain/dua_providers.dart';
import 'package:al_matn_hub_flutter/features/hasanat/data/deed_store.dart';
import 'package:al_matn_hub_flutter/features/hasanat/data/hasanat_providers.dart';
import 'package:al_matn_hub_flutter/features/hasanat/domain/day_totals.dart';
import 'package:al_matn_hub_flutter/features/hasanat/domain/deed.dart';
import 'package:al_matn_hub_flutter/features/hasanat/domain/deed_pricing.dart';
import 'package:al_matn_hub_flutter/features/hasanat/domain/hasanat_rules.dart';
import 'package:al_matn_hub_flutter/features/hasanat/presentation/hasanat_note_listener.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

import '../duas/dua_fixture.dart';

Map<String, dynamic> rulesJson() =>
    jsonDecode(File('assets/hasanat/rules.json').readAsStringSync())
        as Map<String, dynamic>;
final rules = RuleBook.fromJson(rulesJson());

Deed price(
  DeedKind kind,
  String ref,
  DateTime t, {
  int units = 0,
  int reps = 1,
  int quranLetters = 0,
  RuleBook? book,
}) => priceDeed(
  rules: book ?? rules,
  kind: kind,
  ref: ref,
  units: units,
  reps: reps,
  quranLetters: quranLetters,
  t: t,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final day = DateTime(2026, 12, 8, 9);

  test('memory store keeps deeds in order', () async {
    final store = MemoryDeedStore();
    final a = price(DeedKind.quranPage, 'p1', day, units: 139);
    final b = price(DeedKind.hadith, 'bukhari:1', day, units: 300);
    await store.add(a);
    await store.add(b);
    expect(store.all().map((d) => d.ref), ['p1', 'bukhari:1']);
    await store.setRulesVersion(3);
    expect(store.rulesVersion, 3);
  });

  test('totals split stated and general by source', () {
    final totals = totalsByDay([
      price(DeedKind.quranPage, 'p1', day, units: 139), // 1390 stated
      price(DeedKind.dua, 'd258', day, units: 800, reps: 100), // 1000 stated
      price(DeedKind.dua, 'd86', day, units: 150, reps: 3), // 30 general
      price(DeedKind.hadith, 'bukhari:1', day, units: 300), // 10 general
      price(DeedKind.adhkarSet, 'morning', day), // 0, 5 noor
    ], rules);
    final t = totals['2026-12-08']!;
    expect((t.hasanat, t.stated, t.general, t.noor), (2430, 2390, 40, 10));
    expect(t.bySource, {
      DeedSource.quran: 1390,
      DeedSource.duas: 1030,
      DeedSource.hadith: 10,
    });
    expect(t.countBySource, {
      DeedSource.quran: 1,
      DeedSource.duas: 3,
      DeedSource.hadith: 1,
    });
  });

  test('deed day is the local date it was recorded', () {
    final late = DateTime(2026, 12, 8, 23, 59, 30);
    final deed = price(DeedKind.quranPage, 'p2', late, units: 300);
    // Read after midnight: the deed stays on the day it was recorded.
    final totals = totalsByDay([deed], rules);
    expect(totals.keys, ['2026-12-08']);
    expect(totals['2026-12-09'], isNull);
    expect(Deed.fromJson(deed.toJson()).day, '2026-12-08');
  });

  test('recalculates past deeds when rules version changes', () {
    final old = price(DeedKind.dua, 'd86', day, units: 150, reps: 3);
    expect((old.rule, old.h), ('general.deed', 30));
    final json = rulesJson();
    json['version'] = 2;
    (json['rules'] as List).add({
      'id': 'test.stated',
      'kind': 'stated',
      'unit': 'completion',
      'amount': 500,
      'title': 't',
      'text': 't',
      'reference': 'r',
      'grade': 'g',
      'duaIds': ['86'],
    });
    final v2 = RuleBook.fromJson(json);
    final quranic = price(
      DeedKind.dua,
      'd76',
      day,
      units: 600,
      reps: 3,
      quranLetters: 198,
    );
    final again = recalculate(
      [old, quranic],
      v2,
      duaQuranLetters: (ref) {
        return ref == 'd76' ? 198 : 0;
      },
    );
    expect((again[0].rule, again[0].h, again[0].t), ('test.stated', 500, day));
    expect((again[1].rule, again[1].h), ('quran.letter', 5940));
  });

  test('hive store round-trips a deed', () async {
    final dir = await Directory.systemTemp.createTemp('deeds');
    addTearDown(() async {
      await Hive.close();
      await dir.delete(recursive: true);
    });
    Hive.init(dir.path);
    final store = await HiveDeedStore.open();
    final deed = price(DeedKind.dua, 'd86', day, units: 150, reps: 3);
    await store.add(deed);
    await store.setRulesVersion(1);
    await Hive.close();

    final reopened = await HiveDeedStore.open();
    final back = reopened.all().single;
    expect((back.t, back.ref, back.h, back.reps), (day, 'd86', 30, 3));
    expect(reopened.rulesVersion, 1);
    expect(reopened.rulesVersion, 1);
  });

  test('hive store skips an unreadable entry and re-prices in place', () async {
    final dir = await Directory.systemTemp.createTemp('deeds');
    addTearDown(() async {
      await Hive.close();
      await dir.delete(recursive: true);
    });
    Hive.init(dir.path);
    final store = await HiveDeedStore.open();
    await store.add(price(DeedKind.dua, 'd86', day, units: 150));
    // An entry this version can't read, as after a downgrade.
    await Hive.box<Map>('deeds').add({'kind': 'fasting', 't': 'x'});
    await store.add(price(DeedKind.quranPage, 'p1', day, units: 139));

    final deeds = store.all();
    expect(deeds.map((d) => d.ref), ['d86', 'p1']);

    await store.rewrite([
      for (final d in deeds) Deed.fromJson({...d.toJson(), 'h': 7}),
    ]);
    expect(store.all().map((d) => d.h), [7, 7]);
    // The unreadable entry is kept, and nothing was cleared and re-added.
    expect(Hive.box<Map>('deeds').length, 3);
    expect(Hive.box<Map>('deeds').values.elementAt(1)['kind'], 'fasting');
  });

  test(
    'providers re-price a stale store and total today and the week',
    () async {
      final store = MemoryDeedStore();
      // Priced by hand under a made-up older book: #258 as a plain dua.
      await store.add(
        Deed(
          t: day,
          day: '2026-12-08',
          kind: DeedKind.dua,
          ref: 'd258',
          rule: 'general.deed',
          units: 800,
          reps: 100,
          h: 1,
          n: 1,
        ),
      );
      await store.setRulesVersion(0);
      final c = ProviderContainer(
        overrides: [
          deedStoreProvider.overrideWithValue(store),
          deedClockProvider.overrideWithValue(() => DateTime(2026, 12, 8, 12)),
        ],
      );
      addTearDown(c.dispose);
      final deeds = await c.read(deedsProvider.future);
      expect((deeds.single.rule, deeds.single.h), ('dhikr.tasbih100', 1000));
      expect(store.rulesVersion, 1);

      await c
          .read(deedsProvider.notifier)
          .add(price(DeedKind.quranPage, 'p1', day, units: 139));
      await c.read(ruleBookProvider.future);
      expect(c.read(todayTotalsProvider).hasanat, 2390);
      expect(c.read(allTimeHasanatProvider), 2390);
      final week = c.read(weekTotalsProvider);
      expect(week.map((w) => w.day), [
        for (var d = 2; d <= 8; d++) '2026-12-0$d',
      ]);
      expect(week.last.totals.hasanat, 2390);
      expect(week.first.totals.hasanat, 0);
    },
  );

  test("former id re-prices with parts' quran letters", () async {
    final store = MemoryDeedStore();
    // A deed recorded before #79 was split, priced under an older rule set.
    await store.add(
      Deed(
        t: day,
        day: '2026-12-08',
        kind: DeedKind.dua,
        ref: 'd79',
        rule: 'general.deed',
        units: 40,
        reps: 2,
        h: 1,
        n: 1,
      ),
    );
    await store.setRulesVersion(0);
    final c = ProviderContainer(
      overrides: [
        deedStoreProvider.overrideWithValue(store),
        duaBookProvider.overrideWith((ref) async => smallBook()),
        deedClockProvider.overrideWithValue(() => DateTime(2026, 12, 8, 12)),
      ],
    );
    addTearDown(c.dispose);
    final deed = (await c.read(deedsProvider.future)).single;
    expect(deed.units, 15 * 2);
    expect(deed.rule, isNot('general.deed'));
  });

  group('today after midnight', () {
    late DateTime now;
    late MemoryDeedStore store;
    final overrides = <Override>[];
    setUp(() async {
      now = DateTime(2026, 12, 8, 23, 50);
      store = MemoryDeedStore();
      await store.add(price(DeedKind.quranPage, 'p1', now, units: 139));
      await store.setRulesVersion(rules.version);
      overrides
        ..clear()
        ..addAll([
          deedStoreProvider.overrideWithValue(store),
          deedClockProvider.overrideWithValue(() => now),
          ruleBookProvider.overrideWith((ref) async => rules),
        ]);
    });

    Future<ProviderContainer> pumpListener(WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: overrides,
          child: const MaterialApp(
            home: Scaffold(body: HasanatNoteListener(child: SizedBox())),
          ),
        ),
      );
      final c = ProviderScope.containerOf(
        tester.element(find.byType(SizedBox)),
      );
      // Keep today's views alive, as Home and the Hasanat page do.
      c.listen(todayTotalsProvider, (_, _) {});
      c.listen(todayDeedsProvider, (_, _) {});
      c.listen(weekTotalsProvider, (_, _) {});
      await tester.pump();
      await tester.pump();
      expect(c.read(todayTotalsProvider).hasanat, 1390);
      return c;
    }

    void expectNewDay(ProviderContainer c) {
      expect(c.read(todayTotalsProvider).hasanat, 0);
      expect(c.read(todayDeedsProvider), isEmpty);
      final week = c.read(weekTotalsProvider);
      expect(week.last.day, '2026-12-09');
      expect(week[5].totals.hasanat, 1390);
    }

    testWidgets('moves on at local midnight while the app stays open', (
      tester,
    ) async {
      final c = await pumpListener(tester);
      now = DateTime(2026, 12, 9, 0, 0, 2);
      await tester.pump(const Duration(minutes: 11));
      expectNewDay(c);
    });

    testWidgets('moves on when the app comes back the next morning', (
      tester,
    ) async {
      final c = await pumpListener(tester);
      void go(List<AppLifecycleState> states) {
        for (final s in states) {
          tester.binding.handleAppLifecycleStateChanged(s);
        }
      }

      go(const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]);
      now = DateTime(2026, 12, 9, 7, 30);
      go(const [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]);
      await tester.pump();
      expectNewDay(c);
    });
  });
}
