/// Letter counting for the hasanat rules (Tirmidhi 2910: each letter of the
/// Quran is a good deed). Pure Dart: the build tools use it too.
library;

/// The written letters in [text]: hamza to ghayn (U+0621–U+063A), fa to ya
/// (U+0641–U+064A) and alef wasla (U+0671). Harakat, shadda, sukun, the
/// dagger alef, small high signs, tatweel, digits and spaces don't count.
int countArabicLetters(String text) {
  var n = 0;
  for (final c in text.runes) {
    if ((c >= 0x0621 && c <= 0x063A) ||
        (c >= 0x0641 && c <= 0x064A) ||
        c == 0x0671) {
      n++;
    }
  }
  return n;
}
