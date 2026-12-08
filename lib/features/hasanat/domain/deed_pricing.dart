import 'deed.dart';
import 'hasanat_rules.dart';

/// Noor per deed kind (starting values; tuned in part 3).
const noorFor = {
  DeedKind.quranPage: 1,
  DeedKind.dua: 1,
  DeedKind.hadith: 1,
  DeedKind.adhkarSet: 5,
};

/// Prices one deed under the rule that applies to it now.
///
/// A dua's [ref] is `d<book number>`; a stated rule lists the book number.
/// A dua with [quranLetters] earns per letter of its Quran, so its units
/// become `quranLetters × reps`.
Deed priceDeed({
  required RuleBook rules,
  required DeedKind kind,
  required String ref,
  required int units,
  required int reps,
  int quranLetters = 0,
  required DateTime t,
}) {
  HasanatRule? rule;
  switch (kind) {
    case DeedKind.quranPage:
      rule = rules.byId(RuleIds.quranLetter);
    case DeedKind.dua:
      final id = ref.startsWith('d') ? ref.substring(1) : ref;
      rule = rules.rules
          .where((r) => r.kind == RuleKind.stated && r.duaIds.contains(id))
          .firstOrNull;
      if (rule == null && quranLetters > 0) {
        rule = rules.byId(RuleIds.quranLetter);
        units = quranLetters * reps;
      }
      rule ??= rules.byId(RuleIds.generalDeed);
    case DeedKind.hadith:
      rule = rules.byId(RuleIds.generalDeed);
      reps = 1;
    case DeedKind.adhkarSet:
      rule = null;
  }
  final h = switch (rule?.unit) {
    null => 0,
    RuleUnit.letter => units * rule!.amount,
    RuleUnit.completion => rule!.amount,
    RuleUnit.repetition => reps * rule!.amount,
  };
  return Deed(
    t: t,
    day: dayKey(t),
    kind: kind,
    ref: ref,
    rule: rule?.id ?? RuleIds.none,
    units: units,
    reps: reps,
    h: h,
    n: noorFor[kind]!,
  );
}
