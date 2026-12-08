import 'dart:convert';
import 'dart:io';

import 'package:al_matn_hub_flutter/features/hasanat/domain/deed.dart';
import 'package:al_matn_hub_flutter/features/hasanat/domain/deed_pricing.dart';
import 'package:al_matn_hub_flutter/features/hasanat/domain/hasanat_rules.dart';
import 'package:flutter_test/flutter_test.dart';

final rules = RuleBook.fromJson(
  jsonDecode(File('assets/hasanat/rules.json').readAsStringSync())
      as Map<String, dynamic>,
);
final t = DateTime(2026, 12, 8, 23, 59);

Deed price(
  DeedKind kind,
  String ref, {
  int units = 0,
  int reps = 1,
  int quranLetters = 0,
}) => priceDeed(
  rules: rules,
  kind: kind,
  ref: ref,
  units: units,
  reps: reps,
  quranLetters: quranLetters,
  t: t,
);

void main() {
  test('rules.json loads every rule the pricing names', () {
    expect(rules.version, 1);
    expect(rules.updated, '2026-12-08');
    expect(rules.rules.map((r) => r.id), [
      'quran.letter',
      'dhikr.tasbih100',
      'dhikr.tahlil100',
      'dhikr.tahlil.morningEvening',
      'general.deed',
    ]);
    for (final r in rules.rules) {
      expect(r.reference, isNotEmpty, reason: r.id);
      expect(r.grade, isNotEmpty, reason: r.id);
      expect(r.url, startsWith('https://sunnah.com/'), reason: r.id);
    }
    expect(
      rules.byId('general.deed').title,
      'general rule: we count one dua / one hadith as one good deed',
    );
    expect(rules.byId('dhikr.tasbih100').duaIds, ['258']);
  });

  test('a Quran page prices 10 per letter and 1 noor', () {
    final d = price(DeedKind.quranPage, 'p1', units: 139);
    expect((d.rule, d.h, d.n, d.day), ('quran.letter', 1390, 1, '2026-12-08'));
  });

  test('#258 completion prices 1000 via dhikr.tasbih100', () {
    final d = price(DeedKind.dua, 'd258', units: 800, reps: 100);
    expect((d.rule, d.h, d.n), ('dhikr.tasbih100', 1000, 1));
  });

  test('#93 prices 100 and #92 prices 10', () {
    expect(price(DeedKind.dua, 'd93', units: 1, reps: 100).h, 100);
    expect(price(DeedKind.dua, 'd92', units: 1, reps: 10).h, 10);
  });

  test('general dua with repeat 3 prices 30', () {
    final d = price(DeedKind.dua, 'd86', units: 150, reps: 3);
    expect((d.rule, d.h, d.n), ('general.deed', 30, 1));
  });

  test('a Quranic dua prices quranLetters x reps x 10', () {
    final d = price(DeedKind.dua, 'd76', units: 600, reps: 3, quranLetters: 50);
    expect((d.rule, d.units, d.h), ('quran.letter', 150, 1500));
  });

  test('hadith prices 10 under general.deed', () {
    final d = price(DeedKind.hadith, 'bukhari:1', units: 900, reps: 4);
    expect((d.rule, d.reps, d.h, d.n), ('general.deed', 1, 10, 1));
  });

  test('adhkar set prices 0 hasanat and 5 noor', () {
    final d = price(DeedKind.adhkarSet, 'morning');
    expect((d.rule, d.h, d.n), ('none', 0, 5));
  });

  test('deed round-trips through json', () {
    final d = price(DeedKind.dua, 'd86', units: 150, reps: 3);
    final back = Deed.fromJson(d.toJson());
    expect(
      (back.t, back.day, back.kind, back.ref, back.rule),
      (d.t, d.day, d.kind, d.ref, d.rule),
    );
    expect((back.units, back.reps, back.h, back.n), (150, 3, 30, 1));
  });

  test('dayKey is the local yyyy-mm-dd', () {
    expect(dayKey(DateTime(2026, 1, 5, 0, 0, 1)), '2026-01-05');
  });
}
