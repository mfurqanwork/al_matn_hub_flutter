/// One recorded good deed, as stored in the `deeds` box.
library;

enum DeedKind { quranPage, dua, hadith, adhkarSet }

/// The local calendar date of [t], `yyyy-mm-dd`.
String dayKey(DateTime t) {
  final l = t.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${l.year.toString().padLeft(4, '0')}-${two(l.month)}-${two(l.day)}';
}

class Deed {
  const Deed({
    required this.t,
    required this.day,
    required this.kind,
    required this.ref,
    required this.rule,
    required this.units,
    required this.reps,
    required this.h,
    required this.n,
  });

  factory Deed.fromJson(Map<String, dynamic> j) => Deed(
    t: DateTime.fromMillisecondsSinceEpoch(j['t'] as int),
    day: j['day'] as String,
    kind: DeedKind.values.byName(j['kind'] as String),
    ref: j['ref'] as String,
    rule: j['rule'] as String,
    units: j['units'] as int,
    reps: (j['reps'] as int?) ?? 1,
    h: j['h'] as int,
    n: j['n'] as int,
  );

  final DateTime t;

  /// The local date it was recorded on, `yyyy-mm-dd`.
  final String day;
  final DeedKind kind;

  /// `p23` (Quran page), `d258` (dua), `bukhari:1` (hadith) or `morning`.
  final String ref;

  /// The rule id it was priced under, or `none`.
  final String rule;

  /// Letters recited (a page's letters, a dua's letters × repeats), or a
  /// hadith's English characters.
  final int units;

  /// Repetitions: a dua's counter, otherwise 1.
  final int reps;

  /// Hasanat.
  final int h;

  /// Noor.
  final int n;

  Map<String, dynamic> toJson() => {
    't': t.millisecondsSinceEpoch,
    'day': day,
    'kind': kind.name,
    'ref': ref,
    'rule': rule,
    'units': units,
    'reps': reps,
    'h': h,
    'n': n,
  };
}
