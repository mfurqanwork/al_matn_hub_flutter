import 'package:al_matn_hub_flutter/features/hasanat/domain/deed.dart';
import 'package:al_matn_hub_flutter/features/hasanat/domain/habit_goals.dart';
import 'package:al_matn_hub_flutter/features/hasanat/domain/habit_streak.dart';
import 'package:flutter_test/flutter_test.dart';

/// Wednesday 9 December 2026; its week runs Monday 7 to Sunday 13.
const today = '2026-12-09';

Deed _deed(String day, DeedKind kind, String ref) => Deed(
  t: DateTime.parse('${day}T10:00:00'),
  day: day,
  kind: kind,
  ref: ref,
  rule: 'none',
  units: 0,
  reps: 1,
  h: 10,
  n: 0,
);

Deed page(String day, [int p = 1]) => _deed(day, DeedKind.quranPage, 'p$p');
Deed morning(String day) => _deed(day, DeedKind.adhkarSet, 'morning');
Deed evening(String day) => _deed(day, DeedKind.adhkarSet, 'evening');
Deed after(String day, String prayer) =>
    _deed(day, DeedKind.adhkarSet, 'after-$prayer');
Deed hadith(String day) => _deed(day, DeedKind.hadith, 'bukhari:1');

/// A day that meets the default minimum.
List<Deed> met(String day) => [page(day), morning(day)];

Map<String, List<Deed>> byDay(Iterable<Deed> deeds) {
  final map = <String, List<Deed>>{};
  for (final d in deeds) {
    (map[d.day] ??= []).add(d);
  }
  return map;
}

HabitStatus status(
  Iterable<Deed> deeds, {
  HabitGoals goals = const HabitGoals(),
  String on = today,
}) =>
    habitStatus(byDay: byDay(deeds), goals: goals, today: on, todayHasanat: 0);

void main() {
  test('default minimum is one page and morning or evening adhkar', () {
    const goals = HabitGoals();
    expect(goals.quranPages, 1);
    expect(goals.dailyAdhkar, isTrue);
    expect(goals.afterPrayers, 0);
    expect(goals.hadith, 0);
    expect(goals.ringGoal, 10000);
    expect(goals.reminderMinutes, 20 * 60);

    final progress = minimumProgress([page(today), evening(today)], goals);
    expect(progress.map((p) => p.item), [
      HabitItem.quranPages,
      HabitItem.dailyAdhkar,
    ]);
    expect(minimumMet(progress), isTrue);
    expect(minimumMet(minimumProgress([page(today)], goals)), isFalse);
  });

  test('three met days give a streak of 3, 4 once today is met', () {
    final past = [
      ...met('2026-12-06'),
      ...met('2026-12-07'),
      ...met('2026-12-08'),
    ];
    expect(status(past).streak, 3);
    expect(status([...past, ...met(today)]).streak, 4);
    expect(status([...past, ...met(today)]).week[2], DayMark.met);
  });

  test('one missed day is frozen and the streak survives', () {
    final s = status([...met('2026-12-06'), ...met('2026-12-08')]);
    expect(s.streak, 2);
    expect(s.week[0], DayMark.frozen); // Monday 7
    expect(s.freezeReady, isFalse);
    expect(s.broke, isFalse);
  });

  test('a second miss in the week ends the streak and broke is true', () {
    final s = status([...met('2026-12-04'), page('2026-12-08')]);
    // Saturday 5 used last week's freeze and Sunday 6 broke the streak, so
    // Monday 7 has nothing to protect: missed, and Tuesday 8 partial.
    expect(s.streak, 0);
    expect(s.broke, isTrue);
    expect(s.week[0], DayMark.missed);
    expect(s.week[1], DayMark.partial);
  });

  test("a miss on sunday and monday each use their own week's freeze", () {
    final s = status([...met('2026-12-05'), ...met('2026-12-08')]);
    // Sunday 6 is last week's freeze, Monday 7 this week's.
    expect(s.streak, 2);
    expect(s.week[0], DayMark.frozen);
    expect(s.freezeReady, isFalse);
  });

  test('days before the first deed are neutral and the freeze stays ready', () {
    final s = status(met('2026-12-08'));
    expect(s.streak, 1);
    expect(s.week[0], DayMark.neutral);
    expect(s.freezeReady, isTrue);
    expect(s.broke, isFalse);

    final fresh = status(const []);
    expect(fresh.streak, 0);
    expect(fresh.broke, isFalse);
    expect(fresh.week, [
      DayMark.neutral,
      DayMark.neutral,
      DayMark.today,
      DayMark.future,
      DayMark.future,
      DayMark.future,
      DayMark.future,
    ]);
  });

  test("a new user's first short day doesn't spend the freeze", () {
    // Monday 7 is the first day with a deed, and only a page: there is no
    // streak yet to protect, so it shows partial and the freeze stays ready.
    final s = status([page('2026-12-07'), ...met('2026-12-08')]);
    expect(s.week[0], DayMark.partial);
    expect(s.freezeReady, isTrue);
    expect(s.streak, 1);
  });

  test('a frozen day does not add to the count', () {
    final s = status([
      ...met('2026-12-05'),
      ...met('2026-12-06'),
      ...met('2026-12-08'),
    ]);
    expect(s.week[0], DayMark.frozen);
    expect(s.streak, 3);
  });

  test('partial day shows partial', () {
    final s = status([
      ...met('2026-12-06'),
      ...met('2026-12-07'),
      page('2026-12-08'),
    ]);
    // Tuesday is the week's first miss, so it is frozen, not partial.
    expect(s.week[1], DayMark.frozen);
    final twice = status([
      ...met('2026-12-06'),
      page('2026-12-07'),
      page('2026-12-08'),
    ]);
    expect(twice.week[0], DayMark.frozen);
    expect(twice.week[1], DayMark.partial);
  });

  test('after-prayer sets count per distinct prayer', () {
    const goals = HabitGoals(
      quranPages: 0,
      dailyAdhkar: false,
      afterPrayers: 2,
    );
    final twiceDhuhr = [after(today, 'dhuhr'), after(today, 'dhuhr')];
    expect(minimumMet(minimumProgress(twiceDhuhr, goals)), isFalse);
    final two = [after(today, 'dhuhr'), after(today, 'asr')];
    final progress = minimumProgress(two, goals);
    expect(progress.single.done, 2);
    expect(minimumMet(progress), isTrue);
  });

  test('changing the minimum re-judges past days', () {
    final deeds = [
      ...met('2026-12-07'),
      ...met('2026-12-08'),
      hadith('2026-12-08'),
    ];
    expect(status(deeds).streak, 2);
    final strict = status(deeds, goals: const HabitGoals(hadith: 1));
    // Monday lacks a hadith and starts the record, so it is partial, not
    // frozen. Tuesday is met.
    expect(strict.streak, 1);
    expect(strict.week[0], DayMark.partial);
    expect(strict.streak, greaterThanOrEqualTo(0));
  });

  test('HabitGoals json round-trips and clamps out-of-range values', () {
    const goals = HabitGoals(
      quranPages: 3,
      dailyAdhkar: false,
      afterPrayers: 2,
      hadith: 5,
      ringGoal: 25000,
      reminderMinutes: 21 * 60 + 30,
    );
    expect(HabitGoals.fromJson(goals.toJson()), goals);
    final wild = HabitGoals.fromJson({
      'quranPages': 99,
      'afterPrayers': -1,
      'hadith': 40,
      'ringGoal': 12345,
      'reminderMinutes': 5000,
    });
    expect(wild.quranPages, 20);
    expect(wild.afterPrayers, 0);
    expect(wild.hadith, 20);
    expect(wild.ringGoal, 10000);
    expect(wild.reminderMinutes, 20 * 60);
    expect(HabitGoals.fromJson({'garbage': true}), const HabitGoals());
  });
}
