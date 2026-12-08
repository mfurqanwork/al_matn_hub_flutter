import 'package:al_matn_hub_flutter/core/constants/app_constants.dart';
import 'package:al_matn_hub_flutter/features/hasanat/data/deed_store.dart';
import 'package:al_matn_hub_flutter/features/hasanat/data/habit_providers.dart';
import 'package:al_matn_hub_flutter/features/hasanat/data/hasanat_providers.dart';
import 'package:al_matn_hub_flutter/features/hasanat/domain/deed.dart';
import 'package:al_matn_hub_flutter/features/hasanat/domain/habit_goals.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('goals are saved and read back', () async {
    SharedPreferences.setMockInitialValues({});
    final c = ProviderContainer();
    addTearDown(c.dispose);
    expect(await c.read(habitGoalsProvider.future), const HabitGoals());
    await c
        .read(habitGoalsProvider.notifier)
        .set(const HabitGoals(quranPages: 3));
    final prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getString(AppConstants.prefHabitGoals),
      contains('"quranPages":3'),
    );

    final c2 = ProviderContainer();
    addTearDown(c2.dispose);
    expect((await c2.read(habitGoalsProvider.future)).quranPages, 3);
  });

  test('a page and the morning adhkar today meet the minimum', () async {
    SharedPreferences.setMockInitialValues({});
    final day = dayKey(DateTime.now());
    Deed deed(DeedKind kind, String ref) => Deed(
      t: DateTime.now(),
      day: day,
      kind: kind,
      ref: ref,
      rule: 'none',
      units: 0,
      reps: 1,
      h: 10,
      n: 0,
    );
    final store = MemoryDeedStore();
    final c = ProviderContainer(
      overrides: [deedStoreProvider.overrideWithValue(store)],
    );
    addTearDown(c.dispose);
    c.listen(habitStatusProvider, (_, _) {});
    await c.read(habitGoalsProvider.future);
    await c.read(deedsProvider.future);
    expect(c.read(habitMinimumMetTodayProvider), isFalse);
    await c.read(deedsProvider.notifier).add(deed(DeedKind.quranPage, 'p1'));
    await c
        .read(deedsProvider.notifier)
        .add(deed(DeedKind.adhkarSet, 'morning'));
    expect(c.read(habitMinimumMetTodayProvider), isTrue);
    expect(c.read(habitStatusProvider)!.streak, 1);
  });
}
