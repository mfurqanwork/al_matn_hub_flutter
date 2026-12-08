import 'package:al_matn_hub_flutter/features/hasanat/domain/letter_count.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('counts base letters and alef wasla, skips marks and digits', () {
    // ٱ ل ح م د · ل ل ه · ر ب · ٱ ل ع ل م ي ن — the dagger alef is a mark.
    expect(countArabicLetters('ٱلۡحَمۡدُ لِلَّهِ رَبِّ ٱلۡعَٰلَمِينَ ٢'), 17);
    expect(countArabicLetters('الٓمٓ'), 3);
  });

  test('counts nothing in latin text, spaces and tatweel', () {
    expect(countArabicLetters('abc ـــ 123'), 0);
  });
}
