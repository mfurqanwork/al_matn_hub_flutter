import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import '../../duas/domain/dua_providers.dart';
import '../domain/achievements.dart';
import '../domain/rewards.dart';
import 'habit_providers.dart';
import 'hasanat_providers.dart';
import 'reward_store.dart';

final rewardBoxProvider = Provider<Box<String>?>((ref) => null);
final rewardStoreProvider = Provider<RewardStore>((ref) {
  final box = ref.watch(rewardBoxProvider);
  return RewardStore(box?.get('wallet'), (json) async {
    await box?.put('wallet', json);
  });
});

final rewardsProvider = Provider<Rewards>((ref) {
  final store = ref.watch(rewardStoreProvider);
  store.addListener(ref.invalidateSelf);
  ref.onDispose(() => store.removeListener(ref.invalidateSelf));
  return store.current;
});

final balanceProvider = Provider<int>((ref) {
  final deeds = ref.watch(deedsProvider).value;
  return deeds == null ? 0 : ref.watch(rewardsProvider).balance(deeds);
});

final milestonesProvider = Provider<List<Achievement>>((ref) {
  final book = ref.watch(duaBookProvider).value;
  final deeds = ref.watch(deedsProvider).value;
  final goals = ref.watch(habitGoalsProvider).value;
  if (book == null || deeds == null || goals == null) return [];
  final used = ref.watch(rewardsProvider.select((r) => r.used));
  return achievements(deeds, goals, ref.watch(currentDayProvider), used, {
    for (final dua in book.duas.values)
      if (!dua.isAction) dua.id,
  }, book.formerIds);
});

/// Kept alive by the shell, including when no reward screen is open.
final settleRewardsProvider = FutureProvider<void>((ref) async {
  final deeds = ref.watch(deedsProvider).value;
  final goals = ref.watch(habitGoalsProvider).value;
  final today = ref.watch(currentDayProvider);
  final badges = ref.watch(milestonesProvider);
  if (deeds == null || goals == null) return;
  final store = ref.watch(rewardStoreProvider);
  await store.update((current) {
    if (!ref.mounted) return current;
    final settled = current.settle(deeds, goals, today);
    final unlocked = {
      for (final b in badges)
        if (b.earned != null && !current.earned.containsKey(b.id))
          b.id: b.earned!,
    };
    if (unlocked.isEmpty) return settled;
    return settled.copy(earned: {...current.earned, ...unlocked});
  });
});
