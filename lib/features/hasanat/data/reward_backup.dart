import 'dart:convert';

import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../domain/deed.dart';
import '../domain/habit_goals.dart';
import '../domain/rewards.dart';
import 'deed_store.dart';

class RewardBackup {
  const RewardBackup(this.deeds, this.rewards, this.goals);
  final List<Deed> deeds;
  final Rewards rewards;
  final HabitGoals goals;

  String encode() => jsonEncode({
    'format': 'al-matn-hasanat-1',
    'deeds': deeds.map((d) => d.toJson()).toList(),
    'wallet': rewards.toJson(),
    'goals': goals.toJson(),
  });

  factory RewardBackup.decode(String text) {
    try {
      final data = jsonDecode(text) as Map;
      if (data['format'] != 'al-matn-hasanat-1') throw const FormatException();
      final deeds = [for (final d in data['deeds'] as List) Deed.fromJson(d)];
      final r = Rewards.fromJson(data['wallet']);
      final goals = HabitGoals.fromJson(data['goals']);
      bool validDate(String day) {
        final parsed = DateTime.tryParse(day);
        return parsed != null &&
            parsed.year >= 1900 &&
            parsed.year <= 2200 &&
            dayKey(parsed) == day;
      }

      final items = {
        for (final item in [...catalog, freeze]) item.id: item,
      };
      final seen = <String>{};
      for (final p in r.orders) {
        final item = items[p.id];
        if (item == null ||
            item.price == 0 ||
            p.cost <= 0 ||
            !validDate(p.day) ||
            (item != freeze && !seen.add(item.id))) {
          throw const FormatException();
        }
      }
      if (deeds.any(
            (d) =>
                !validDate(d.day) ||
                d.n < 0 ||
                d.h < 0 ||
                d.units < 0 ||
                d.reps < 1 ||
                d.ref.length < 2,
          ) ||
          r.held < 0 ||
          r.held > 3 ||
          r.balance(deeds) < 0 ||
          ![
            ...r.used,
            ...r.bonuses,
            ...r.earned.values,
            if (r.checkedBefore.isNotEmpty) r.checkedBefore,
          ].every(validDate) ||
          items[r.avatar]?.kind != ArtKind.avatar ||
          items[r.banner]?.kind != ArtKind.banner ||
          !r.owns(items[r.avatar]!) ||
          !r.owns(items[r.banner]!)) {
        throw const FormatException();
      }
      return RewardBackup(deeds, r, goals);
    } catch (_) {
      throw const FormatException('Invalid Hasanat backup');
    }
  }
}

/// A pending snapshot is kept until every store has been written. An interrupted
/// restore resumes from its saved prefix before the app starts recording deeds.
Future<void> finishRestore(
  Box<String> box,
  DeedStore store,
  SharedPreferences prefs,
) async {
  final pending = box.get('restore');
  if (pending == null) return;
  final backup = RewardBackup.decode(pending);
  final existing = store.all();
  if (existing.length > backup.deeds.length) {
    throw StateError('Unexpected newer deeds');
  }
  for (var i = 0; i < existing.length; i++) {
    if (jsonEncode(existing[i].toJson()) !=
        jsonEncode(backup.deeds[i].toJson())) {
      throw StateError('Different reading history');
    }
  }
  if (existing.length < backup.deeds.length) {
    await store.appendRestored(backup.deeds.skip(existing.length));
  }
  await store.setRulesVersion(-1);
  await box.put('wallet', jsonEncode(backup.rewards.toJson()));
  if (!await prefs.setString(
    AppConstants.prefHabitGoals,
    jsonEncode(backup.goals.toJson()),
  )) {
    throw StateError('Could not save goals');
  }
  await box.delete('restore');
}
