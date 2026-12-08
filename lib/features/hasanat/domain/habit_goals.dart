/// The daily goal: the minimum that keeps the streak, and the hasanat ring.
library;

/// The parts of the minimum.
enum HabitItem { quranPages, dailyAdhkar, afterPrayers, hadith }

class HabitGoals {
  const HabitGoals({
    this.quranPages = 1,
    this.dailyAdhkar = true,
    this.afterPrayers = 0,
    this.hadith = 0,
    this.ringGoal = 10000,
    this.reminderMinutes = 20 * 60,
  });

  /// Read leniently: values out of range fall back or are clamped.
  factory HabitGoals.fromJson(Map<String, dynamic> j) {
    const d = HabitGoals();
    int count(String key, int max, int fallback) => switch (j[key]) {
      final int v => v.clamp(0, max),
      _ => fallback,
    };
    final ring = j['ringGoal'];
    final minutes = j['reminderMinutes'];
    return HabitGoals(
      quranPages: count('quranPages', maxCount, d.quranPages),
      dailyAdhkar: j['dailyAdhkar'] is bool
          ? j['dailyAdhkar'] as bool
          : d.dailyAdhkar,
      afterPrayers: count('afterPrayers', 5, d.afterPrayers),
      hadith: count('hadith', maxCount, d.hadith),
      ringGoal: ringChoices.contains(ring) ? ring as int : d.ringGoal,
      reminderMinutes: minutes is int && minutes >= 0 && minutes < 24 * 60
          ? minutes
          : d.reminderMinutes,
    );
  }

  static const ringChoices = [5000, 10000, 25000, 50000];

  /// The most pages or hadith the minimum can ask for.
  static const maxCount = 20;

  final int quranPages;

  /// The morning or the evening adhkar.
  final bool dailyAdhkar;

  /// After-prayer sets, each for a different prayer.
  final int afterPrayers;
  final int hadith;
  final int ringGoal;

  /// When the evening reminder fires, in minutes after local midnight.
  final int reminderMinutes;

  /// No item is on: nothing to keep a streak with.
  bool get isEmpty =>
      quranPages == 0 && !dailyAdhkar && afterPrayers == 0 && hadith == 0;

  HabitGoals copyWith({
    int? quranPages,
    bool? dailyAdhkar,
    int? afterPrayers,
    int? hadith,
    int? ringGoal,
    int? reminderMinutes,
  }) => HabitGoals(
    quranPages: quranPages ?? this.quranPages,
    dailyAdhkar: dailyAdhkar ?? this.dailyAdhkar,
    afterPrayers: afterPrayers ?? this.afterPrayers,
    hadith: hadith ?? this.hadith,
    ringGoal: ringGoal ?? this.ringGoal,
    reminderMinutes: reminderMinutes ?? this.reminderMinutes,
  );

  Map<String, dynamic> toJson() => {
    'quranPages': quranPages,
    'dailyAdhkar': dailyAdhkar,
    'afterPrayers': afterPrayers,
    'hadith': hadith,
    'ringGoal': ringGoal,
    'reminderMinutes': reminderMinutes,
  };

  @override
  bool operator ==(Object other) =>
      other is HabitGoals &&
      other.quranPages == quranPages &&
      other.dailyAdhkar == dailyAdhkar &&
      other.afterPrayers == afterPrayers &&
      other.hadith == hadith &&
      other.ringGoal == ringGoal &&
      other.reminderMinutes == reminderMinutes;

  @override
  int get hashCode => Object.hash(
    quranPages,
    dailyAdhkar,
    afterPrayers,
    hadith,
    ringGoal,
    reminderMinutes,
  );
}
