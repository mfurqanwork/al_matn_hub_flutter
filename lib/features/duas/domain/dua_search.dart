import 'arabic_normalize.dart';
import 'dua_models.dart';

/// Duas whose chapter title or English contains [query] (any case), whose
/// transliteration contains it with case, apostrophes, hyphens and spaces
/// ignored, or whose Arabic contains it with diacritics ignored. Book order;
/// the book's evening variants are left out (they live only in Evening
/// Adhkar). Needs at least 2 characters.
List<Dua> searchDuas(DuaBook book, String query) {
  final q = query.trim();
  if (q.length < 2) return const [];
  final lower = q.toLowerCase();
  final latin = _plainLatin(q);
  final arabic = normalizeArabic(q);
  return [
    for (final dua in book.duas.values)
      if (!dua.isEveningVariant &&
          (dua.english.toLowerCase().contains(lower) ||
              (latin.isNotEmpty &&
                  _plainLatin(dua.transliteration ?? '').contains(latin)) ||
              (book.chapters[dua.chapterId]?.title.toLowerCase().contains(
                    lower,
                  ) ??
                  false) ||
              (arabic.isNotEmpty &&
                  normalizeArabic(dua.arabic).contains(arabic))))
        dua,
  ];
}

final _latinMarks = RegExp(r"['`\-\s]");

/// [text] lowercased, without apostrophes, backticks, hyphens or spaces:
/// "Subhan-Allah" and "subhanallah" match.
String _plainLatin(String text) =>
    text.toLowerCase().replaceAll(_latinMarks, '');
