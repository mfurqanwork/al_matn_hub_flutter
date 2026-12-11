import 'dart:math';
import 'deed.dart';
import 'habit_goals.dart';
import 'habit_streak.dart';

class Achievement {
  const Achievement(
    this.id,
    this.name,
    this.description,
    this.target,
    this.progress,
    this.earned,
    this.tier,
  );
  final String id, name, description, tier;
  final int target, progress;
  final String? earned;
  String get asset => 'assets/rewards/$id.svg';
}

/// Evaluate at day boundaries so a collection is dated to the day the last
/// distinct item was read, even when a reader goes back and forth.
List<Achievement> achievements(
  List<Deed> deeds,
  HabitGoals goals,
  String today,
  Set<String> paidDays,
  Set<String> eligible,
  Map<String, List<String>> formerIds,
) {
  final byDay = groupDeeds(deeds);
  final history = dayHistory(byDay, goals, today, paidDays);
  final pages = <int>{};
  final duas = <String>{};
  final hadith = <String>{};
  final counts = <String, int>{};
  final reached = <String, String>{};
  final targets = {
    'streak': [7, 30, 100, 365],
    'pages': [30, 200, 604],
    'hadith': [25, 100, 500],
    'duas': [10, 50, 150],
    'morning': [7, 30, 100],
    'evening': [7, 30, 100],
    'after': [25, 100, 500],
    'both': [30],
    'five': [5],
    'hisnul': [eligible.length],
  };
  var streak = 0;
  final days = history.marks.keys.toList()..add(today);
  for (final day in days) {
    final daily = byDay[day] ?? const <Deed>[];
    final sets = <String>{};
    for (final d in daily) {
      switch (d.kind) {
        case DeedKind.quranPage:
          final number = int.tryParse(d.ref.substring(1));
          if (number != null && number >= 1 && number <= 604) pages.add(number);
        case DeedKind.dua:
          final id = d.ref.substring(1);
          duas.addAll((formerIds[id] ?? [id]).where(eligible.contains));
        case DeedKind.hadith:
          hadith.add(d.ref);
        case DeedKind.adhkarSet:
          sets.add(d.ref);
      }
    }
    final mark = history.marks[day];
    if (mark == DayMark.met ||
        (day == today && minimumMet(minimumProgress(daily, goals)))) {
      streak++;
    } else if (mark != DayMark.frozen) {
      streak = 0;
    }
    counts['streak'] = max(streak, counts['streak'] ?? 0);
    counts['pages'] = pages.length;
    counts['duas'] = counts['hisnul'] = duas.length;
    counts['hadith'] = hadith.length;
    for (final kind in ['morning', 'evening']) {
      if (sets.contains(kind)) counts[kind] = (counts[kind] ?? 0) + 1;
    }
    if (sets.containsAll(['morning', 'evening'])) {
      counts['both'] = (counts['both'] ?? 0) + 1;
    }
    final prayers = sets.where((s) => s.startsWith('after-')).length;
    counts['after'] = (counts['after'] ?? 0) + prayers;
    counts['five'] = max(prayers, counts['five'] ?? 0);
    for (final entry in targets.entries) {
      for (final target in entry.value) {
        if (target > 0 && (counts[entry.key] ?? 0) >= target) {
          reached.putIfAbsent('${entry.key}$target', () => day);
        }
      }
    }
  }
  final result = <Achievement>[];
  void series(String key, String name, String unit) {
    for (final (i, n) in targets[key]!.take(3).indexed) {
      final id = '$key$n';
      final tier = ['Bronze', 'Silver', 'Gold'][i];
      result.add(
        Achievement(
          id,
          name,
          '$n $unit',
          n,
          counts[key] ?? 0,
          reached[id],
          tier,
        ),
      );
    }
  }

  series('streak', 'Consistency', 'days meeting your goal in one streak');
  series('pages', 'Quran reader', 'different Quran pages');
  series('hadith', 'Hadith reader', 'different hadith');
  series('duas', 'Dua collection', 'different duas');
  series('morning', 'Morning adhkar', 'days of morning adhkar');
  series('evening', 'Evening adhkar', 'days of evening adhkar');
  series('after', 'After prayer', 'completed after-prayer sets');
  void special(
    String id,
    String name,
    String description,
    String key,
    int target,
  ) {
    result.add(
      Achievement(
        id,
        name,
        description,
        target,
        counts[key] ?? 0,
        reached['$key$target'],
        'Special',
      ),
    );
  }

  special(
    'khatm',
    'First khatm',
    'Record all 604 Quran pages at least once.',
    'pages',
    604,
  );
  special(
    'hisnul',
    'Hisnul Muslim',
    'Read every recitable dua, including evening variants.',
    'hisnul',
    eligible.length,
  );
  special('year', 'A full year', 'Reach a 365-day streak.', 'streak', 365);
  special(
    'both',
    'Morning and evening',
    'Complete both sets on 30 different days.',
    'both',
    30,
  );
  special(
    'five',
    'Five prayers',
    'Complete all five after-prayer sets in one day.',
    'five',
    5,
  );
  return result;
}
