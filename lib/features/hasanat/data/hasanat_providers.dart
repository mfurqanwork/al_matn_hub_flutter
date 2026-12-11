import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../duas/domain/dua_providers.dart';
import '../domain/day_totals.dart';
import '../domain/deed.dart';
import '../domain/hasanat_rules.dart';
import 'deed_store.dart';

/// Overridden in `main.dart` with the Hive store.
final deedStoreProvider = Provider<DeedStore>((ref) => MemoryDeedStore());

final ruleBookProvider = FutureProvider<RuleBook>((ref) async {
  final json = await rootBundle.loadString('assets/hasanat/rules.json');
  return RuleBook.fromJson(jsonDecode(json) as Map<String, dynamic>);
});

/// Letters on each Quran page; index 0 is page 1.
final pageLettersProvider = FutureProvider<List<int>>((ref) async {
  final json = await rootBundle.loadString('assets/quran/page_letters.json');
  return ((jsonDecode(json) as Map)['pages'] as List).cast<int>();
});

/// The time a deed is recorded at.
final deedClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Today's local day key. Moves on just after local midnight, and when
/// [CurrentDayNotifier.refresh] is called as the app comes back.
class CurrentDayNotifier extends Notifier<String> {
  @override
  String build() {
    final now = ref.watch(deedClockProvider)();
    final midnight = DateTime(now.year, now.month, now.day + 1);
    final timer = Timer(
      midnight.difference(now) + const Duration(seconds: 1),
      ref.invalidateSelf,
    );
    ref.onDispose(timer.cancel);
    return dayKey(now);
  }

  /// Reads the clock again: the phone may have slept past midnight.
  void refresh() => ref.invalidateSelf();
}

final currentDayProvider = NotifierProvider<CurrentDayNotifier, String>(
  CurrentDayNotifier.new,
);

/// Every deed, oldest first. On first read, deeds priced under an older
/// rules version are re-priced.
class DeedsNotifier extends AsyncNotifier<List<Deed>> {
  @override
  Future<List<Deed>> build() async {
    final store = ref.watch(deedStoreProvider);
    final rules = await ref.watch(ruleBookProvider.future);
    if (store.rulesVersion != rules.version) {
      final deeds = store.all();
      if (deeds.isNotEmpty) {
        final book = await ref.read(duaBookProvider.future);
        await store.rewrite(
          recalculate(
            deeds,
            rules,
            duaQuranLetters: (r) => book.quranLettersFor(r.substring(1)),
          ),
        );
      }
      await store.setRulesVersion(rules.version);
    }
    return store.all();
  }

  Future<void> add(Deed d) async {
    await future;
    if (!ref.mounted) return;
    await ref.read(deedStoreProvider).add(d);
    // Another reader may have finished writing while this one awaited Hive.
    if (ref.mounted) state = AsyncData([...state.requireValue, d]);
  }
}

final deedsProvider = AsyncNotifierProvider<DeedsNotifier, List<Deed>>(
  DeedsNotifier.new,
);

/// Totals per local day key; empty while loading.
final deedTotalsProvider = Provider<Map<String, DayTotals>>((ref) {
  final deeds = ref.watch(deedsProvider).value;
  final rules = ref.watch(ruleBookProvider).value;
  if (deeds == null || rules == null) return const {};
  return totalsByDay(deeds, rules);
});

final todayTotalsProvider = Provider<DayTotals>((ref) {
  final today = ref.watch(currentDayProvider);
  return ref.watch(deedTotalsProvider)[today] ?? DayTotals();
});

/// The last seven days, oldest first, today last.
final weekTotalsProvider = Provider<List<({String day, DayTotals totals})>>((
  ref,
) {
  final now = DateTime.parse(ref.watch(currentDayProvider));
  final totals = ref.watch(deedTotalsProvider);
  return [
    for (var i = 6; i >= 0; i--)
      if (dayKey(DateTime(now.year, now.month, now.day - i)) case final day)
        (day: day, totals: totals[day] ?? DayTotals()),
  ];
});

final allTimeHasanatProvider = Provider<int>(
  (ref) =>
      ref.watch(deedTotalsProvider).values.fold(0, (sum, t) => sum + t.hasanat),
);

/// Today's deeds, oldest first.
final todayDeedsProvider = Provider<List<Deed>>((ref) {
  final today = ref.watch(currentDayProvider);
  return [
    for (final d in ref.watch(deedsProvider).value ?? const <Deed>[])
      if (d.day == today) d,
  ];
});
