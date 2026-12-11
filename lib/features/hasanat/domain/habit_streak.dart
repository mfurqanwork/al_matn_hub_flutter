/// The streak, worked out from the saved deeds and the current goals.
library;

import 'deed.dart';
import 'habit_goals.dart';

typedef ItemProgress = ({HabitItem item, int done, int target});

/// How one day of the week row looks.
enum DayMark { met, frozen, partial, missed, neutral, today, future }

typedef HabitStatus = ({
  int streak,
  bool freezeReady,

  /// A streak existed and has ended.
  bool broke,

  /// Monday to Sunday of this week.
  List<DayMark> week,
  List<ItemProgress> today,
  int hasanat,
  int ringGoal,
});

/// Progress on each item of the minimum that is on, from one day's deeds.
List<ItemProgress> minimumProgress(Iterable<Deed> dayDeeds, HabitGoals goals) {
  var pages = 0;
  var hadith = 0;
  var daily = false;
  final prayers = <String>{};
  for (final d in dayDeeds) {
    switch (d.kind) {
      case DeedKind.quranPage:
        pages++;
      case DeedKind.hadith:
        hadith++;
      case DeedKind.adhkarSet:
        if (d.ref == 'morning' || d.ref == 'evening') daily = true;
        if (d.ref.startsWith('after-')) prayers.add(d.ref);
      case DeedKind.dua:
        break;
    }
  }
  return [
    if (goals.quranPages > 0)
      (item: HabitItem.quranPages, done: pages, target: goals.quranPages),
    if (goals.dailyAdhkar)
      (item: HabitItem.dailyAdhkar, done: daily ? 1 : 0, target: 1),
    if (goals.afterPrayers > 0)
      (
        item: HabitItem.afterPrayers,
        done: prayers.length,
        target: goals.afterPrayers,
      ),
    if (goals.hadith > 0)
      (item: HabitItem.hadith, done: hadith, target: goals.hadith),
  ];
}

bool minimumMet(List<ItemProgress> progress) =>
    progress.isNotEmpty && progress.every((p) => p.done >= p.target);

DateTime _date(String day) => DateTime.parse(day);
DateTime _next(DateTime d, [int by = 1]) =>
    DateTime(d.year, d.month, d.day + by);
DateTime _monday(DateTime d) => _next(d, 1 - d.weekday);

Map<String, List<Deed>> groupDeeds(Iterable<Deed> deeds) {
  final byDay = <String, List<Deed>>{};
  for (final d in deeds) {
    (byDay[d.day] ??= []).add(d);
  }
  return byDay;
}

/// Reuse recorded paid days. Only the wallet may authorize new spending.
({Map<String, DayMark> marks, Set<String> frozenWeeks}) dayHistory(
  Map<String, List<Deed>> byDay,
  HabitGoals goals,
  String today,
  Set<String> paidDays, {
  bool Function(String day)? useExtra,
}) {
  final now = _date(today);
  final marks = <String, DayMark>{};
  final frozenWeeks = <String>{};
  final days = byDay.keys.where((d) => d.compareTo(today) < 0).toList()..sort();
  if (days.isNotEmpty) {
    for (var d = _date(days.first); d.isBefore(now); d = _next(d)) {
      final key = dayKey(d);
      final deeds = byDay[key] ?? const <Deed>[];
      if (minimumMet(minimumProgress(deeds, goals))) {
        marks[key] = DayMark.met;
        continue;
      }
      // A freeze only protects a streak: the day before must have been met
      // or frozen itself, so a first short day or a run of misses spends none.
      final before = marks[dayKey(_next(d, -1))];
      final week = dayKey(_monday(d));
      if ((before == DayMark.met || before == DayMark.frozen) &&
          (paidDays.contains(key) ||
              frozenWeeks.add(week) ||
              (useExtra?.call(key) ?? false))) {
        marks[key] = DayMark.frozen;
      } else {
        marks[key] = deeds.isEmpty ? DayMark.missed : DayMark.partial;
      }
    }
  }

  return (marks: marks, frozenWeeks: frozenWeeks);
}

/// The streak, this week's freeze and marks, and today's progress.
///
/// From the first day with a deed to yesterday, a day is met, or else the
/// first miss of its Monday-to-Sunday week is frozen and later ones are
/// partial (some deeds) or missed (none). The streak counts met days back
/// from yesterday, passing over frozen ones, plus today once it is met.
/// Days before the first deed are neutral.
HabitStatus habitStatus({
  required Map<String, List<Deed>> byDay,
  required HabitGoals goals,
  required String today,
  required int todayHasanat,
  Set<String> paidDays = const {},
}) {
  final now = _date(today);
  final (:marks, :frozenWeeks) = dayHistory(byDay, goals, today, paidDays);

  var streak = 0;
  for (var d = _next(now, -1); ; d = _next(d, -1)) {
    final mark = marks[dayKey(d)];
    if (mark == DayMark.met) {
      streak++;
    } else if (mark != DayMark.frozen) {
      break;
    }
  }
  final progress = minimumProgress(byDay[today] ?? const [], goals);
  final todayMet = minimumMet(progress);
  if (todayMet) streak++;

  final monday = _monday(now);
  final week = [
    for (var i = 0; i < 7; i++)
      switch (_next(monday, i)) {
        final d when d.isBefore(now) => marks[dayKey(d)] ?? DayMark.neutral,
        final d when d.isAfter(now) => DayMark.future,
        _ => todayMet ? DayMark.met : DayMark.today,
      },
  ];

  return (
    streak: streak,
    freezeReady: !frozenWeeks.contains(dayKey(monday)),
    broke: streak == 0 && marks.values.contains(DayMark.met),
    week: week,
    today: progress,
    hasanat: todayHasanat,
    ringGoal: goals.ringGoal,
  );
}
