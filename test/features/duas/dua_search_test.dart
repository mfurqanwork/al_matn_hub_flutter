import 'package:al_matn_hub_flutter/features/duas/domain/dua_models.dart';
import 'package:al_matn_hub_flutter/features/duas/domain/dua_search.dart';
import 'package:flutter_test/flutter_test.dart';

/// A small book in the asset's shape.
DuaBook smallBook() => DuaBook.fromJson({
  'source': 'test',
  'categories': [
    {
      'id': 'morning',
      'title': 'Morning Adhkar',
      'style': 'teal',
      'icon': 'wb_sunny_rounded',
      'adhkar': 'morning',
      'chapterIds': [27],
    },
    {
      'id': 'evening',
      'title': 'Evening Adhkar',
      'style': 'plum',
      'icon': 'nights_stay_rounded',
      'adhkar': 'evening',
      'chapterIds': [27],
    },
    {
      'id': 'travel',
      'title': 'Travel',
      'style': 'forest',
      'icon': 'flight_rounded',
      'chapterIds': [96],
    },
  ],
  'chapters': [
    {
      'id': 27,
      'title': 'Words of remembrance for morning and evening',
      'duaIds': ['77', '78', '97'],
    },
    {
      'id': 96,
      'title': 'Invocation for traveling',
      'duaIds': ['200'],
    },
  ],
  'duas': [
    {
      'id': '77',
      'chapterId': 27,
      'arabic': 'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ',
      'english': 'We have reached the morning.',
      'repeat': 1,
      'reference': 'Muslim 4/2088',
      'eveningNote': 'أمسينا وأمسى الملك لله',
    },
    {
      'id': '78',
      'chapterId': 27,
      'arabic': 'اللَّهُمَّ بِكَ أَصْبَحْنَا',
      'english': 'O Allah, by your leave we have reached the morning.',
      'repeat': 1,
      'reference': null,
    },
    {
      'id': '78e',
      'chapterId': 27,
      'arabic': 'اللَّهم بك أمسينا',
      'english': 'O Allah, by Your leave we have reached the evening.',
      'repeat': 1,
      'reference': null,
    },
    {
      'id': '97',
      'chapterId': 27,
      'arabic': 'أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ',
      'english': 'I take refuge in Allah’s perfect words.',
      'repeat': 3,
      'reference': 'Muslim 4/2080',
    },
    {
      'id': '200',
      'chapterId': 96,
      'arabic': 'سُبْحَانَ الَّذِي سَخَّرَ لَنَا هَذَا',
      'english':
          'How perfect He is, the One Who has placed this at our service.',
      'repeat': 1,
      'reference': null,
    },
  ],
  'adhkar': {
    'morning': ['77', '78'],
    'evening': ['77', '78e', '97'],
  },
});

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
