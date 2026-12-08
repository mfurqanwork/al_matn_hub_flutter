import 'package:al_matn_hub_flutter/features/hasanat/domain/deed.dart';
import 'package:al_matn_hub_flutter/features/hasanat/presentation/hasanat_labels.dart';
import 'package:flutter_test/flutter_test.dart';

Deed _set(String ref) => Deed(
  t: DateTime(2026, 12, 7, 13),
  day: '2026-12-07',
  kind: DeedKind.adhkarSet,
  ref: ref,
  rule: 'none',
  units: 0,
  reps: 1,
  h: 0,
  n: 5,
);

void main() {
  test('deedTitle names morning and evening sets', () {
    expect(deedTitle(_set('morning')), 'Morning adhkar complete');
    expect(deedTitle(_set('evening')), 'Evening adhkar complete');
  });

  test('deedTitle names after-prayer sets', () {
    expect(deedTitle(_set('after-dhuhr')), 'After Dhuhr adhkar complete');
    expect(deedTitle(_set('after-fajr')), 'After Fajr adhkar complete');
  });
}
