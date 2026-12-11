import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../domain/habit_goals.dart';
import '../domain/habit_streak.dart';
import 'hasanat_providers.dart';
import 'reward_providers.dart';

/// Settings › Daily goal.
class HabitGoalsNotifier extends AsyncNotifier<HabitGoals> {
  @override
  Future<HabitGoals> build() async {
    final saved = (await _prefs())?.getString(AppConstants.prefHabitGoals);
    if (saved == null) return const HabitGoals();
    try {
      return HabitGoals.fromJson(jsonDecode(saved) as Map<String, dynamic>);
    } on Object {
      return const HabitGoals();
    }
  }

  Future<void> set(HabitGoals goals) async {
    state = AsyncData(goals);
    await (await _prefs())?.setString(
      AppConstants.prefHabitGoals,
      jsonEncode(goals.toJson()),
    );
  }
}

final habitGoalsProvider =
    AsyncNotifierProvider<HabitGoalsNotifier, HabitGoals>(
      HabitGoalsNotifier.new,
    );

/// The streak and today's progress; null while deeds or goals load.
final habitStatusProvider = Provider<HabitStatus?>((ref) {
  final deeds = ref.watch(deedsProvider).value;
  final goals = ref.watch(habitGoalsProvider).value;
  if (deeds == null || goals == null) return null;
  return habitStatus(
    byDay: groupDeeds(deeds),
    paidDays: ref.watch(rewardsProvider.select((r) => r.used)),
    goals: goals,
    today: ref.watch(currentDayProvider),
    todayHasanat: ref.watch(todayTotalsProvider).hasanat,
  );
});

final habitMinimumMetTodayProvider = Provider<bool>((ref) {
  final today = ref.watch(habitStatusProvider)?.today;
  return today != null && minimumMet(today);
});

Future<SharedPreferences?> _prefs() async {
  try {
    return await SharedPreferences.getInstance();
  } on MissingPluginException {
    return null;
  }
}
