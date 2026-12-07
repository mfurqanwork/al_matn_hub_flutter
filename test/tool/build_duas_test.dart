import 'package:al_matn_hub_flutter/features/duas/domain/arabic_normalize.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/duas/convert.dart';

// A trimmed copy of the real source's shapes: chapter 1 (waking up) and
// chapter 27 (morning and evening), with the book's own evening notes.
final enIndex = {
  'English': [
    {'ID': 27, 'TITLE': 'Words of remembrance for morning and evening'},
    {'ID': 1, 'TITLE': 'supplications for when you wake up'},
  ],
};

Map<String, dynamic> chapter(String title, List<Map<String, dynamic>> duas) => {
  title: duas,
};

final en = {
  1: chapter('supplications for when you wake up', [
    {
      'ID': 1,
      'ARABIC_TEXT': 'الحَمْـدُ لِلّهِ الّذي أَحْـيانا',
      'LANGUAGE_ARABIC_TRANSLATED_TEXT': 'Alhamdu lillah',
      'TRANSLATED_TEXT': '  Praise is to Allah Who gives us life. ',
      'REPEAT': 0,
    },
    {
      'ID': 2,
      'ARABIC_TEXT': 'لا إلهَ إلاّ اللّهُ',
      'LANGUAGE_ARABIC_TRANSLATED_TEXT': '',
      'TRANSLATED_TEXT': 'None has the right to be worshipped except Allah.',
    },
  ]),
  27: chapter('Words of remembrance for morning and evening', [
    {
      'ID': 77,
      'ARABIC_TEXT':
          '((أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ)). [ وإذا أمسى قال: أمسينا وأمسى الملك للَّه]',
      'TRANSLATED_TEXT': 'We have reached the morning.',
      'REPEAT': 1,
    },
    {
      'ID': 78,
      'ARABIC_TEXT':
          '((اللَّهُمَّ بِكَ أَصْبَحْنَا)). [وإذا أمسى قال: اللَّهم بك أمسينا، وإليك المصير.]',
      'TRANSLATED_TEXT':
          '(O Allah, by your leave we have reached the morning.)[In the evening:](O Allah, by Your leave we have reached the evening.)',
      'REPEAT': 1,
    },
    {
      'ID': 93,
      'ARABIC_TEXT': '((لاَ إِلَهَ إِلاَّ اللَّهُ)) (مائةَ مرَّةٍ إذا أصبحَ).',
      'TRANSLATED_TEXT': 'None has the right to be worshipped except Allah.',
      'REPEAT': 100,
    },
    {
      'ID': 97,
      'ARABIC_TEXT':
          '((أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ)) (ثلاثَ مرَّاتٍ إذا أمسى).',
      'TRANSLATED_TEXT': 'I take refuge in Allah’s perfect words.',
      'REPEAT': 3,
    },
  ]),
};

// The Arabic files carry the same Arabic; the converter takes Arabic from them.
final ar = {
  for (final e in en.entries)
    e.key: {
      'ar title ${e.key}': [
        for (final d in (e.value.values.first as List))
          {'ID': d['ID'], 'ARABIC_TEXT': d['ARABIC_TEXT']},
      ],
    },
};

final references = [
  {
    'reference': 'Reference : Hisn al-Muslim 1',
    'arabic': '\nالحَمْـدُ لِلّهِ الّذي أَحْـيانا',
    'english': 'Alhamdu...\n\nReference:\nAl-Bukhari 11/113; Muslim 4/2083\n',
  },
  {
    'reference': 'Reference : Hisn al-Muslim 77',
    'arabic': 'أصبحنا وأصبح الملك لله',
    'english': 'We have...\nReference:\nMuslim 4/2088\n',
  },
  {
    'reference': 'Reference : Hisn al-Muslim 78',
    'arabic': 'شيء مختلف تماما',
    'english': 'O Allah...\nReference:\nAt-Tirmidhi 5/466\n',
  },
];

final config = {
  'chapterTitles': {'1': 'When waking up'},
  'categories': [
    {
      'id': 'morning',
      'title': 'Morning Adhkar',
      'style': 'teal',
      'icon': 'sun',
      'adhkar': 'morning',
      'chapterIds': [27],
    },
    {
      'id': 'evening',
      'title': 'Evening Adhkar',
      'style': 'plum',
      'icon': 'moon',
      'adhkar': 'evening',
      'chapterIds': [27],
    },
    {
      'id': 'waking',
      'title': 'Waking Up',
      'style': 'ochre',
      'icon': 'sunrise',
      'chapterIds': [1],
    },
  ],
};

final overrides = {
  '77': {'mode': 'note'},
  '78': {'mode': 'replace', 'englishMarker': '[In the evening:]'},
  '93': {'only': 'morning', 'sourceNote': 'إذا أصبح'},
  '97': {'only': 'evening', 'sourceNote': 'إذا أمسى'},
};

DuaBookResult build({Map<String, dynamic>? cfg, Map<String, dynamic>? ovr}) =>
    convertDuaBook(
      enIndex: enIndex,
      en: en,
      ar: ar,
      references: references,
      config: cfg ?? config,
      eveningOverrides: ovr ?? overrides,
    );

Map<String, dynamic> dua(DuaBookResult r, String id) => (r.json['duas'] as List)
    .cast<Map<String, dynamic>>()
    .firstWhere((d) => d['id'] == id);

void main() {
  test('normalizeArabic strips harakat and unifies alef', () {
    expect(normalizeArabic('أَصْبَحْنَا'), 'اصبحنا');
    expect(normalizeArabic('الحَمْـدُ لِلّهِ'), 'الحمد لله');
    expect(normalizeArabic('((إِلَى   رَحْمَةٍ))'), 'الي رحمه');
  });

  test('repeat missing or zero becomes 1', () {
    final r = build();
    expect(dua(r, '1')['repeat'], 1);
    expect(dua(r, '2')['repeat'], 1);
    expect(dua(r, '93')['repeat'], 100);
  });

  test('english comes from TRANSLATED_TEXT; arabic from the ar file', () {
    final r = build();
    expect(dua(r, '1')['english'], 'Praise is to Allah Who gives us life.');
    expect(
      dua(r, '93')['arabic'],
      'لاَ إِلَهَ إِلاَّ اللَّهُ (مائةَ مرَّةٍ إذا أصبحَ).',
    );
    expect(dua(r, '1').containsKey('note'), isFalse);
  });

  test('references match by book number and report gaps and mismatches', () {
    final r = build();
    expect(dua(r, '1')['reference'], 'Al-Bukhari 11/113; Muslim 4/2083');
    expect(dua(r, '77')['reference'], 'Muslim 4/2088');
    expect(dua(r, '2')['reference'], isNull);
    expect(r.unmatchedReferences, containsAll(['2', '93', '97']));
    expect(r.mismatchedReferences, ['78']);
  });

  test('evening list substitutes overrides and drops morning-only duas', () {
    final r = build();
    final adhkar = r.json['adhkar'] as Map<String, dynamic>;
    expect(adhkar['morning'], ['77', '78', '93']);
    expect(adhkar['evening'], ['77', '78e', '97']);

    final evening78 = dua(r, '78e');
    expect(evening78['arabic'], 'اللَّهم بك أمسينا، وإليك المصير.');
    expect(
      evening78['english'],
      '(O Allah, by Your leave we have reached the evening.)',
    );
    expect(
      dua(r, '78')['english'],
      '(O Allah, by your leave we have reached the morning.)',
    );
    expect(dua(r, '78')['arabic'], 'اللَّهُمَّ بِكَ أَصْبَحْنَا.');

    final morning77 = dua(r, '77');
    expect(morning77['arabic'], 'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ.');
    expect(morning77['eveningNote'], 'أمسينا وأمسى الملك للَّه');
  });

  test('a book-only note that is not in the source fails the build', () {
    expect(
      () => build(
        ovr: {
          ...overrides,
          '93': {'only': 'morning', 'sourceNote': 'نص غير موجود'},
        },
      ),
      throwsA(isA<StateError>()),
    );
  });

  test('evening review lists every override with both texts', () {
    final review = build().eveningReview;
    expect(review, contains('78'));
    expect(review, contains('اللَّهُمَّ بِكَ أَصْبَحْنَا.'));
    expect(review, contains('اللَّهم بك أمسينا، وإليك المصير.'));
    expect(review, contains('Morning only: 93'));
    expect(review, contains('Evening only: 97'));
  });

  test('every chapter belongs to exactly one category', () {
    final orphan = {
      ...config,
      'categories': (config['categories'] as List).take(2).toList(),
    };
    expect(() => build(cfg: orphan), throwsA(isA<StateError>()));

    final twice = {
      ...config,
      'categories': [
        ...(config['categories'] as List),
        {
          'id': 'again',
          'title': 'Again',
          'style': 'navy',
          'icon': 'sun',
          'chapterIds': [1],
        },
      ],
    };
    expect(() => build(cfg: twice), throwsA(isA<StateError>()));
  });

  test('chapter titles use overrides, else the cleaned source title', () {
    final r = build();
    final chapters = (r.json['chapters'] as List).cast<Map<String, dynamic>>();
    expect(chapters.map((c) => c['id']), [1, 27]);
    expect(chapters.first['title'], 'When waking up');
    expect(
      chapters.last['title'],
      'Words of remembrance for morning and evening',
    );
    expect(chapters.first['duaIds'], ['1', '2']);
  });

  test('decodeLenient repairs a chapter title missing its closing quote', () {
    // en/126.json in the source: {"What to say when you feel frightened:  [
    final decoded = decodeLenient('{\n\t"Frightened:\n\t[\n\t{"ID": 245}]}');
    expect((decoded.values.first as List).single, {'ID': 245});
  });

  test('decodeLenient survives a BOM and raw control characters', () {
    final decoded = decodeLenient('﻿{"a": "x\ty"}');
    expect(decoded['a'], 'x y');
  });
}
