import '../domain/day_totals.dart';
import '../domain/deed.dart';
import '../domain/hasanat_format.dart';
import '../domain/hasanat_rules.dart';

/// What a deed was, in a few words: "Page 23", "Dua 258".
String deedTitle(Deed d) => switch (d.kind) {
  DeedKind.quranPage => 'Quran, page ${d.ref.substring(1)}',
  DeedKind.dua => 'Dua ${d.ref.substring(1)}',
  DeedKind.hadith => _hadithName(d.ref),
  DeedKind.adhkarSet => '${_setName(d.ref)} adhkar complete',
};

/// `morning` → `Morning`, `after-dhuhr` → `After Dhuhr`.
String _setName(String ref) => ref
    .split('-')
    .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
    .join(' ');

/// `bukhari:Sahih al-Bukhari 1` → `Sahih al-Bukhari 1`; a ref with no
/// reference (`bukhari:3/4`) keeps the book.
String _hadithName(String ref) {
  final i = ref.indexOf(':');
  final rest = ref.substring(i + 1);
  return RegExp(r'^\d+/\d+$').hasMatch(rest)
      ? 'Hadith, ${ref.substring(0, i)} $rest'
      : rest;
}

/// How its hasanat were worked out: "532 letters × 10", "3 × 10",
/// "1,000 · Sahih Muslim 2698".
String deedCalculation(Deed d, RuleBook rules) {
  final rule = rules.rules.where((r) => r.id == d.rule).firstOrNull;
  if (rule == null) return '+${d.n} Noor';
  return switch (rule.unit) {
    RuleUnit.letter => '${groupThousands(d.units)} letters × ${rule.amount}',
    RuleUnit.repetition => '${d.reps} × ${rule.amount}',
    RuleUnit.completion =>
      '${groupThousands(rule.amount)} · ${shortReference(rule)}',
  };
}

/// A rule's reference without the narrator: "Sahih Muslim 2698".
String shortReference(HasanatRule r) =>
    r.reference.replaceFirst(RegExp(r'\s*\(.*\)$'), '');

String sourceTitle(DeedSource s, int count) => switch (s) {
  DeedSource.quran => 'Quran · $count ${count == 1 ? 'page' : 'pages'}',
  DeedSource.duas => 'Duas & adhkar · $count',
  DeedSource.hadith => 'Hadith · $count read',
};

/// Shown when the deeds or the rules can't be read.
const hasanatLoadError = "Couldn't load your hasanat.";
