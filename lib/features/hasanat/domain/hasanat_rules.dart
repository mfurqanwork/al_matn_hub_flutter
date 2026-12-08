/// The reward rules, as bundled in `assets/hasanat/rules.json`.
library;

enum RuleKind { stated, general }

/// How a rule's amount applies: per letter, once per completion, or per
/// repetition of the dua.
enum RuleUnit { letter, completion, repetition }

class HasanatRule {
  const HasanatRule({
    required this.id,
    required this.kind,
    required this.unit,
    required this.amount,
    required this.title,
    required this.text,
    required this.reference,
    required this.grade,
    this.note,
    this.url,
    this.duaIds = const [],
  });

  factory HasanatRule.fromJson(Map<String, dynamic> j) => HasanatRule(
    id: j['id'] as String,
    kind: RuleKind.values.byName(j['kind'] as String),
    unit: RuleUnit.values.byName(j['unit'] as String),
    amount: j['amount'] as int,
    title: j['title'] as String,
    text: j['text'] as String,
    reference: j['reference'] as String,
    grade: j['grade'] as String,
    note: j['note'] as String?,
    url: j['url'] as String?,
    duaIds: [...?(j['duaIds'] as List?)?.cast<String>()],
  );

  final String id;
  final RuleKind kind;
  final RuleUnit unit;
  final int amount;
  final String title;

  /// The hadith's wording, in short English.
  final String text;
  final String reference;

  /// The grade, with who graded it.
  final String grade;

  /// Any disagreement over the amount or grading.
  final String? note;
  final String? url;

  /// Book numbers of the duas a stated rule prices.
  final List<String> duaIds;
}

class RuleBook {
  const RuleBook({
    required this.version,
    required this.updated,
    required this.rules,
  });

  factory RuleBook.fromJson(Map<String, dynamic> j) => RuleBook(
    version: j['version'] as int,
    updated: j['updated'] as String,
    rules: [
      for (final r in (j['rules'] as List).cast<Map<String, dynamic>>())
        HasanatRule.fromJson(r),
    ],
  );

  final int version;

  /// The date of this version, `yyyy-mm-dd`.
  final String updated;
  final List<HasanatRule> rules;

  HasanatRule byId(String id) => rules.firstWhere((r) => r.id == id);
}

abstract final class RuleIds {
  static const quranLetter = 'quran.letter';
  static const generalDeed = 'general.deed';
  static const none = 'none';
}
