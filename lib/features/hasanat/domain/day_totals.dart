import 'deed.dart';
import 'deed_pricing.dart';
import 'hasanat_rules.dart';

/// Where a deed came from, as the Hasanat page groups them. Duas, adhkar
/// sets and Quranic duas are all `duas`.
enum DeedSource { quran, duas, hadith }

DeedSource sourceOf(DeedKind kind) => switch (kind) {
  DeedKind.quranPage => DeedSource.quran,
  DeedKind.dua || DeedKind.adhkarSet => DeedSource.duas,
  DeedKind.hadith => DeedSource.hadith,
};

class DayTotals {
  DayTotals();

  int hasanat = 0;

  /// Hasanat from rules that state an amount, and from the general rule.
  int stated = 0;
  int general = 0;
  int noor = 0;
  final Map<DeedSource, int> bySource = {};
  final Map<DeedSource, int> countBySource = {};

  void add(Deed d, RuleKind? kind) {
    hasanat += d.h;
    noor += d.n;
    if (kind == RuleKind.stated) stated += d.h;
    if (kind == RuleKind.general) general += d.h;
    final s = sourceOf(d.kind);
    bySource[s] = (bySource[s] ?? 0) + d.h;
    countBySource[s] = (countBySource[s] ?? 0) + 1;
  }
}

/// Totals per local day key, in the order days first appear.
Map<String, DayTotals> totalsByDay(List<Deed> deeds, RuleBook rules) {
  final kinds = {for (final r in rules.rules) r.id: r.kind};
  final out = <String, DayTotals>{};
  for (final d in deeds) {
    out.putIfAbsent(d.day, DayTotals.new).add(d, kinds[d.rule]);
  }
  return out;
}

/// Re-prices every deed under [rules], from its kind, ref, units and
/// repeats. Time and day stay as recorded.
List<Deed> recalculate(
  List<Deed> deeds,
  RuleBook rules, {
  required int Function(String ref) duaQuranLetters,
}) => [
  for (final d in deeds)
    if (priceDeed(
          rules: rules,
          kind: d.kind,
          ref: d.ref,
          units: d.units,
          reps: d.reps,
          quranLetters: d.kind == DeedKind.dua ? duaQuranLetters(d.ref) : 0,
          t: d.t,
        )
        case final p)
      Deed(
        t: d.t,
        day: d.day,
        kind: d.kind,
        ref: d.ref,
        rule: p.rule,
        units: p.units,
        reps: p.reps,
        h: p.h,
        n: p.n,
      ),
];
