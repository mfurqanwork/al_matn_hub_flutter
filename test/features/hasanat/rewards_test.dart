import 'dart:convert';
import 'dart:io';

import 'package:al_matn_hub_flutter/features/hasanat/domain/day_totals.dart';
import 'package:al_matn_hub_flutter/features/hasanat/domain/deed.dart';
import 'package:al_matn_hub_flutter/features/hasanat/domain/deed_pricing.dart';
import 'package:al_matn_hub_flutter/features/hasanat/domain/habit_goals.dart';
import 'package:al_matn_hub_flutter/features/hasanat/domain/habit_streak.dart';
import 'package:al_matn_hub_flutter/features/hasanat/domain/rewards.dart';
import 'package:al_matn_hub_flutter/features/hasanat/domain/achievements.dart';
import 'package:al_matn_hub_flutter/features/hasanat/data/reward_store.dart';
import 'package:al_matn_hub_flutter/features/hasanat/data/reward_backup.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:al_matn_hub_flutter/features/hasanat/data/deed_store.dart';
import 'package:al_matn_hub_flutter/core/constants/app_constants.dart';

import 'deed_store_test.dart' show price, rules;

final monday = DateTime(2026, 12, 7);
const goals = HabitGoals(dailyAdhkar: false);
Deed page(int day, [int number = 1]) => price(
  DeedKind.quranPage,
  'p$number',
  DateTime(2026, 12, 7 + day),
  units: 540,
);

void main() {
  test('new length bands never reprice earned Noor', () {
    expect(
      [
        for (final n in [139, 540, 680]) noorFor(DeedKind.quranPage, n),
      ],
      [2, 3, 4],
    );
    expect(
      [
        for (final n in [200, 600, 1250]) noorFor(DeedKind.hadith, n),
      ],
      [1, 2, 3],
    );
    final old = Deed.fromJson({...page(0).toJson(), 'n': 1});
    expect(recalculate([old], rules, duaQuranLetters: (_) => 0).single.n, 1);
  });

  test(
    'daily award and spending survive reopening and rapid purchases',
    () async {
      final deeds = List.generate(20, (i) => page(0, i + 1));
      String? saved;
      final store = RewardStore(null, (data) async {
        saved = data;
      });
      await store.update((r) => r.settle(deeds, goals, '2026-12-07'));
      await store.update((r) => r.settle(deeds, goals, '2026-12-07'));
      expect(store.current.balance(deeds), 65);
      final item = catalog.firstWhere((i) => i.price == 50);
      await Future.wait([
        for (int i = 0; i < 2; i++)
          store.update((r) => r.buy(item, deeds, '2026-12-07')),
      ]);
      final again = RewardStore(saved, (_) async {}).current;
      expect(again.balance(deeds), 15);
      expect(again.owns(item), isTrue);
      expect(again.buy(freeze, deeds, '2026-12-07').held, 0);
      expect(deeds.first.h, 5400);
    },
  );

  test('failed writes roll back and can be retried', () async {
    var fail = true;
    final store = RewardStore(null, (s) async {
      if (fail) throw StateError('full');
    });
    await expectLater(
      store.update((r) => r.copy(celebrate: false)),
      throwsStateError,
    );
    expect(store.current.celebrate, isTrue);
    fail = false;
    await store.update((r) => r.copy(celebrate: false));
    expect(store.current.celebrate, isFalse);
  });

  test(
    'free first, no retroactive spend, no double spend after goal edits',
    () {
      final deeds = List.filled(80, page(0));
      var r = Rewards();
      for (int i = 0; i < 4; i++) {
        r = r.buy(freeze, deeds, '2026-12-07');
      }
      expect(r.held, 3);
      r = r.settle(deeds, goals, '2026-12-10');
      expect(r.used, {'2026-12-09'});
      expect(r.held, 2);
      expect(
        habitStatus(
          byDay: {'2026-12-07': deeds},
          goals: goals,
          today: '2026-12-10',
          todayHasanat: 0,
          paidDays: r.used,
        ).streak,
        1,
      );
      expect(r.settle(deeds, const HabitGoals(), '2026-12-10').held, 2);
      final late = Rewards()
          .buy(freeze, deeds, '2026-12-10')
          .settle(deeds, goals, '2026-12-12');
      expect(late.held, 1);
    },
  );

  test('history counts unique pages, eligible duas, and best streak', () {
    final deeds = [
      for (int i = 1; i <= 604; i++) page(i % 7, i),
      page(0),
      price(DeedKind.dua, 'd66', monday),
    ];
    final result = achievements(
      deeds,
      goals,
      '2026-12-20',
      {},
      {'66a', '66b'},
      {
        '66': ['66a', '66b'],
      },
    );
    expect(result.length, 26);
    expect(result.firstWhere((a) => a.id == 'khatm').earned, '2026-12-13');
    expect(result.firstWhere((a) => a.id == 'hisnul').earned, '2026-12-07');
    expect(result.firstWhere((a) => a.id == 'streak7').earned, '2026-12-13');
    expect(result.firstWhere((a) => a.id == 'pages604').progress, 604);
  });

  test('backup round trips ownership and rejects invalid files', () {
    final deeds = List.filled(20, page(0));
    final r = Rewards().buy(freeze, deeds, '2026-12-07');
    final backup = RewardBackup(deeds, r, goals);
    final copy = RewardBackup.decode(backup.encode());
    expect(copy.goals, goals);
    expect(copy.rewards.balance(copy.deeds), 10);
    expect(() => RewardBackup.decode('{}'), throwsFormatException);
    final invalid = jsonDecode(backup.encode()) as Map;
    invalid['deeds'] = [];
    expect(
      () => RewardBackup.decode(jsonEncode(invalid)),
      throwsFormatException,
    );
  });

  test(
    'resume interrupted import without duplicates and preserve purchases',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final folder = await Directory.systemTemp.createTemp('matn-restore-');
      final box = await Hive.openBox<String>('restore_test', path: folder.path);
      addTearDown(() async {
        await box.close();
        await folder.delete(recursive: true);
      });
      final deeds = List.generate(20, (i) => page(0, i + 1));
      final wallet = Rewards().buy(freeze, deeds, '2026-12-07');
      await box.put('restore', RewardBackup(deeds, wallet, goals).encode());
      final store = MemoryDeedStore();
      await store.add(deeds.first);
      await finishRestore(box, store, prefs);
      await finishRestore(box, store, prefs);
      expect(store.all().map((d) => d.ref), deeds.map((d) => d.ref));
      expect(RewardStore(box.get('wallet'), (_) async {}).current.held, 1);
      expect(box.containsKey('restore'), isFalse);
      expect(
        prefs.getString(AppConstants.prefHabitGoals),
        jsonEncode(goals.toJson()),
      );
    },
  );

  test('all artwork has local SVGs', () {
    expect(catalog.where((i) => i.kind == ArtKind.avatar).length, 12);
    expect(catalog.where((i) => i.kind == ArtKind.banner).length, 8);
    for (final item in catalog) {
      expect(File(item.asset).existsSync(), isTrue, reason: item.id);
    }
  });
}
