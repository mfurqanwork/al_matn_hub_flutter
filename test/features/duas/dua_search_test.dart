import 'package:al_matn_hub_flutter/features/duas/domain/dua_models.dart';
import 'package:al_matn_hub_flutter/features/duas/domain/dua_search.dart';
import 'package:flutter_test/flutter_test.dart';

import 'dua_fixture.dart';

void main() {
  final book = smallBook();

  test('search finds arabic without diacritics', () {
    expect(searchDuas(book, 'اصبحنا').map((d) => d.id), ['77', '78']);
  });

  test('search matches english case-insensitively', () {
    expect(searchDuas(book, 'PERFECT').map((d) => d.id), ['97', '200']);
  });

  test('search matches the chapter title', () {
    expect(searchDuas(book, 'traveling').map((d) => d.id), ['200']);
  });

  test('search matches transliteration ignoring marks', () {
    expect(searchDuas(book, 'subhanallah').map((d) => d.id), ['200']);
    expect(searchDuas(book, "asbahal mulku").map((d) => d.id), ['77']);
  });

  test('query shorter than 2 chars returns empty', () {
    expect(searchDuas(book, ' a '), isEmpty);
    expect(searchDuas(book, ''), isEmpty);
  });

  test('search leaves out evening variants', () {
    expect(
      searchDuas(book, 'evening').map((d) => d.id),
      isNot(contains('78e')),
    );
  });

  test('duasFor(AdhkarSource(evening)) uses evening ids in order', () {
    expect(
      book.duasFor(const AdhkarSource(AdhkarKind.evening)).map((d) => d.id),
      ['77', '78e', '97'],
    );
    expect(book.duasFor(const ChapterSource(27)).map((d) => d.id), [
      '77',
      '78',
      '97',
    ]);
    expect(
      book
          .duasFor(const FavouritesSource(), favourites: {'200', '77', 'x'})
          .map((d) => d.id),
      ['77', '200'],
    );
  });

  test('models carry the asset fields', () {
    final d = book.duas['77']!;
    expect(d.reference, 'Muslim 4/2088');
    expect(d.eveningNote, 'أمسينا وأمسى الملك لله');
    expect(book.duas['78']!.reference, isNull);
    expect(book.categories.first.adhkar, AdhkarKind.morning);
    expect(book.categories.last.adhkar, isNull);
    expect(book.chapters[96]!.title, 'Invocation for traveling');
  });
}
