import 'dart:convert';
import 'dart:io';

import 'package:al_matn_hub_flutter/features/duas/domain/arabic_normalize.dart';
import 'package:al_matn_hub_flutter/features/hasanat/domain/letter_count.dart';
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

DuaBookResult build({
  Map<String, dynamic>? cfg,
  Map<String, dynamic>? ovr,
  Map<String, dynamic> splits = const {},
  Map<String, dynamic> recited = const {},
  Map<String, dynamic> englishFixes = const {},
  Map<String, dynamic> notes = const {},
  Map<String, dynamic> transliterations = const {},
  Map<String, dynamic> harakat = const {},
  List<QuranVerse> verses = const [],
}) => convertDuaBook(
  enIndex: enIndex,
  en: en,
  ar: ar,
  references: references,
  config: cfg ?? config,
  eveningOverrides: ovr ?? overrides,
  splits: splits,
  recited: recited,
  englishFixes: englishFixes,
  notes: notes,
  transliterations: transliterations,
  harakat: harakat,
  verses: verses,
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

  group('hasanat fields', () {
    test('splits a dua into ordered counters in its chapter', () {
      final r = build(
        splits: {
          '2': [
            {
              'id': '2a',
              'arabic': 'لا إلهَ',
              'english': '(None)',
              'repeat': 33,
            },
            {'id': '2b', 'arabic': 'اللّهُ', 'english': '(Allah)', 'repeat': 1},
          ],
        },
      );
      final chapter = (r.json['chapters'] as List).cast<Map>().firstWhere(
        (c) => c['id'] == 1,
      );
      expect(chapter['duaIds'], ['1', '2a', '2b']);
      expect(dua(r, '2a')['repeat'], 33);
      expect(dua(r, '2b')['chapterId'], 1);
      expect(
        (r.json['duas'] as List).cast<Map>().where((d) => d['id'] == '2'),
        isEmpty,
      );
    });

    test('a split part must come from the dua text', () {
      expect(
        () => build(
          splits: {
            '2': [
              {'id': '2a', 'arabic': 'سبحان', 'english': '', 'repeat': 1},
            ],
          },
        ),
        throwsStateError,
      );
    });

    test('recited text sets letters and must be in the dua', () {
      final r = build(
        recited: {'97': 'أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ'},
      );
      expect(
        dua(r, '97')['letters'],
        countArabicLetters('أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ'),
      );
      expect(r.missingRecited, ['93']);
      expect(() => build(recited: {'97': 'سبحان'}), throwsStateError);
    });

    test('an unchecked recited entry is taken as given', () {
      final r = build(
        recited: {
          '93': {'text': 'سُبْحَانَ اللَّهِ', 'unchecked': true},
          '97': 'أَعُوذُ',
        },
      );
      expect(dua(r, '93')['letters'], 9);
      expect(r.missingRecited, isEmpty);
    });

    test('bracketed count instructions are not counted', () {
      final r = build();
      expect(
        dua(r, '93')['letters'],
        countArabicLetters('لاَ إِلَهَ إِلاَّ اللَّهُ'),
      );
    });

    test('quran brackets use whole-verse letters, else the quoted text', () {
      final quoted = {
        1: chapter('supplications for when you wake up', [
          {
            'ID': 1,
            'ARABIC_TEXT':
                'يقرأ ﴿قُلْ هُوَ اللَّهُ أَحَدٌ* اللَّهُ الصَّمَدُ﴾ ثم ﴿الم﴾',
            'TRANSLATED_TEXT': 'Recites.',
          },
          {
            'ID': 2,
            'ARABIC_TEXT': 'لا إلهَ إلاّ اللّهُ',
            'TRANSLATED_TEXT': 'x',
          },
        ]),
        27: en[27]!,
      };
      final r = convertDuaBook(
        enIndex: enIndex,
        en: quoted,
        ar: {
          for (final e in quoted.entries)
            e.key: {
              't': [
                for (final d in (e.value.values.first as List))
                  {'ID': d['ID'], 'ARABIC_TEXT': d['ARABIC_TEXT']},
              ],
            },
        },
        references: references,
        config: config,
        eveningOverrides: overrides,
        verses: const [
          QuranVerse(sora: 112, aya: 1, plain: 'قل هو الله أحد', letters: 11),
          QuranVerse(sora: 112, aya: 2, plain: 'الله الصمد', letters: 9),
        ],
      );
      // 11 + 9 from the two verses, 3 for Alif-Lam-Mim as quoted.
      expect(dua(r, '1')['quranLetters'], 23);
      expect(dua(r, '2').containsKey('quranLetters'), isFalse);
      expect(r.quranicReview, contains('112:1'));
    });

    test('english fix replaces the english', () {
      final r = build(englishFixes: {'2': 'Fixed.'});
      expect(dua(r, '2')['english'], 'Fixed.');
    });
  });

  group('evening written by hand', () {
    const written77 = {
      'mode': 'written',
      'arabic': 'أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ',
      'english': 'We have reached the evening.',
    };

    test('written override makes an e-dua for the evening set', () {
      final r = build(ovr: {...overrides, '77': written77});
      expect(dua(r, '77e')['arabic'], written77['arabic']);
      expect(dua(r, '77e')['english'], 'We have reached the evening.');
      expect(dua(r, '77')['eveningNote'], isNull);
      final adhkar = r.json['adhkar'] as Map<String, dynamic>;
      expect(adhkar['morning'], ['77', '78', '93']);
      expect(adhkar['evening'], ['77e', '78e', '97']);
      expect(r.harakatReview, contains('### 77e'));
    });

    test('written arabic must open like the evening note in the book', () {
      expect(
        () => build(
          ovr: {
            ...overrides,
            '77': {...written77, 'arabic': 'سُبْحَانَ اللَّهِ'},
          },
        ),
        throwsStateError,
      );
    });

    test('replace may give the evening arabic vowelled', () {
      final r = build(
        ovr: {
          ...overrides,
          '78': {
            ...overrides['78'] as Map<String, dynamic>,
            'arabic': 'اللَّهُمَّ بِكَ أَمْسَيْنَا، وَإِلَيْكَ الْمَصِيرُ.',
          },
        },
      );
      expect(
        dua(r, '78e')['arabic'],
        'اللَّهُمَّ بِكَ أَمْسَيْنَا، وَإِلَيْكَ الْمَصِيرُ.',
      );
    });
  });

  group('harakat', () {
    test('a phrase is vowelled in every dua and listed for review', () {
      final r = build(harakat: {'إلاّ اللّهُ': 'إِلَّا اللَّهُ'});
      expect(dua(r, '2')['arabic'], 'لا إلهَ إِلَّا اللَّهُ');
      expect(r.harakatReview, contains('إلاّ اللّهُ → إِلَّا اللَّهُ (2)'));
    });

    test('a phrase in no dua throws', () {
      expect(
        () => build(harakat: {'سبحان ربي': 'سُبْحَانَ رَبِّي'}),
        throwsStateError,
      );
    });

    test('hand-written arabic is listed for review', () {
      final r = build(
        notes: {
          '2': {'arabic': 'لَا إِلَهَ إِلَّا اللَّهُ', 'unchecked': true},
        },
      );
      expect(r.harakatReview, contains('### 2'));
    });
  });

  group('notes', () {
    test('note cuts instructions from the arabic', () {
      final r = build(
        notes: {
          '93': {
            'arabic': 'لاَ إِلَهَ إِلاَّ اللَّهُ',
            'note': 'In the morning.',
            'repeat': 100,
            'english': 'None has the right to be worshipped except Allah.',
          },
        },
      );
      expect(dua(r, '93')['arabic'], 'لاَ إِلَهَ إِلاَّ اللَّهُ');
      expect(dua(r, '93')['note'], 'In the morning.');
      expect(dua(r, '93')['repeat'], 100);
      expect(r.missingRecited, isNot(contains('93')));
      expect(r.notesReview, contains('## 93'));
    });

    test('note arabic may be several pieces of the source', () {
      final r = build(
        notes: {
          '2': {
            'arabic': ['لا إلهَ', 'اللّهُ'],
          },
        },
      );
      expect(dua(r, '2')['arabic'], 'لا إلهَ اللّهُ');
    });

    test('note arabic not in source throws', () {
      expect(
        () => build(
          notes: {
            '2': {'arabic': 'سبحان الله'},
          },
        ),
        throwsA(
          isA<StateError>().having((e) => e.message, 'message', contains('2')),
        ),
      );
    });

    test('unchecked note arabic is taken as given', () {
      final r = build(
        notes: {
          '2': {'arabic': 'سُبْحَانَ اللَّهِ', 'unchecked': true},
        },
      );
      expect(dua(r, '2')['arabic'], 'سُبْحَانَ اللَّهِ');
      expect(r.notesReview, contains('unchecked'));
    });

    test('a note for a dua that no longer exists throws', () {
      expect(
        () => build(
          notes: {
            '999': {'note': 'x'},
          },
        ),
        throwsStateError,
      );
    });

    test('action entry has kind action and no counter', () {
      final r = build(
        notes: {
          '2': {'kind': 'action', 'note': 'Something to do.'},
        },
      );
      expect(dua(r, '2')['kind'], 'action');
      expect(dua(r, '2')['repeat'], 1);
      expect(dua(r, '2')['letters'], 0);
      expect(dua(r, '1').containsKey('kind'), isFalse);
    });

    test('formerIds lists every split', () {
      final r = build(
        splits: {
          '2': [
            {'id': '2a', 'arabic': 'لا إلهَ', 'english': '', 'repeat': 3},
            {
              'id': '2b',
              'arabic': 'اللّهُ',
              'english': '',
              'repeat': 1,
              'note': 'Then say:',
            },
          ],
        },
      );
      expect(r.json['formerIds'], {
        '2': ['2a', '2b'],
      });
      expect(dua(r, '2b')['note'], 'Then say:');
    });

    test('a split of a dua in an adhkar list throws', () {
      expect(
        () => build(
          splits: {
            '77': [
              {
                'id': '77a',
                'arabic': 'أَصْبَحْنَا',
                'english': '',
                'repeat': 1,
              },
            ],
          },
        ),
        throwsStateError,
      );
    });
  });

  group('transliteration', () {
    test('simplify strips scholarly marks', () {
      expect(
        simplifyTransliteration("Alḥamdu lillāhil-ladhī 'aḥyānā \nba`da"),
        "Alhamdu lillahil-ladhi 'ahyana ba'da",
      );
      expect(simplifyTransliteration('ş ţ ž ĥ á đ î â û'), 's t z h a d i a u');
      expect(
        simplifyTransliteration('ṣ ḍ ṭ ẓ Ā Ī Ū ʿ ʾ ‘ ’'),
        "s d t z A I U ' ' ' '",
      );
    });

    test('reference rows give the first block without instruction lines', () {
      expect(
        transliterationFromReference(
          "Subḥānallāh,\nwalḥamdu lillāh,\n(each said thirty-three times)\n"
          'Lā ilāha illallāh.\n\nGlory is to Allah.\n\nReference:\nMuslim',
        ),
        'Subhanallah, walhamdu lillah, La ilaha illallah.',
      );
      expect(transliterationFromReference('--\n\nAllah said...'), isNull);
    });

    test('the build adds it from the reference row', () {
      final r = build();
      expect(dua(r, '1')['transliteration'], 'Alhamdu...');
      expect(r.missingTransliteration, containsAll(['2', '93', '97']));
    });

    test('an entry replaces it and hand-written ones are listed', () {
      final r = build(
        transliterations: {
          '1': 'Alhamdu lillah.',
          '2': {'text': "La ilaha illallah.", 'hand': true},
        },
      );
      expect(dua(r, '1')['transliteration'], 'Alhamdu lillah.');
      expect(dua(r, '2')['transliteration'], 'La ilaha illallah.');
      expect(r.missingTransliteration, isNot(contains('2')));
      expect(r.transliterationReview, contains('## 2 (written by hand)'));
      expect(r.transliterationReview, contains('## 1'));
    });

    test('split parts use their own transliteration', () {
      final r = build(
        splits: {
          '1': [
            {'id': '1a', 'arabic': 'الحَمْـدُ', 'english': '', 'repeat': 1},
          ],
        },
        transliterations: {'1a': 'Alhamdu'},
      );
      expect(dua(r, '1a')['transliteration'], 'Alhamdu');
    });

    test('a split part without its own is missing, not the whole', () {
      final r = build(
        splits: {
          '1': [
            {'id': '1a', 'arabic': 'الحَمْـدُ', 'english': '', 'repeat': 1},
          ],
        },
      );
      expect(dua(r, '1a').containsKey('transliteration'), isFalse);
      expect(r.missingTransliteration, contains('1a'));
    });

    test('action entries have none', () {
      final r = build(
        notes: {
          '1': {'kind': 'action', 'note': 'Do it.'},
        },
      );
      expect(dua(r, '1').containsKey('transliteration'), isFalse);
      expect(r.missingTransliteration, isNot(contains('1')));
    });

    test('an entry for a dua that no longer exists throws', () {
      expect(() => build(transliterations: {'999': 'x'}), throwsStateError);
    });
  });

  group('shipped book', () {
    final asset =
        jsonDecode(File('assets/duas/hisnul_muslim.json').readAsStringSync())
            as Map<String, dynamic>;
    final duas = {
      for (final d in (asset['duas'] as List).cast<Map<String, dynamic>>())
        d['id'] as String: d,
    };

    test('shipped book has no instruction words left', () {
      const words = [
        'يبدا',
        'ويقول',
        'يقرا',
        'يصلي',
        'يدعو',
        'ينفث',
        'يمسح',
        'يضع',
        'يكبر',
        'ثلاث مرات',
        'سبع مرات',
        'عشر مرات',
        'مايه مره',
        'مائه مره',
        'مره واحده',
        'ثلاثا',
        'عقب كل صلاه',
        'بعد السلام',
        'قال النبي',
        'فليقل',
        'من قال',
        'فتعوذوا',
        'افضل الدعاء',
        'الباقيات الصالحات',
        'وقال صلي الله',
      ];
      final left = [
        for (final d in duas.values)
          if (d['kind'] != 'action')
            for (final w in words)
              if (normalizeArabic(d['arabic'] as String).contains(w))
                '${d['id']}: $w',
      ];
      expect(left, isEmpty);
    });

    test('every non-action dua has a transliteration', () {
      final missing = [
        for (final d in duas.values)
          if (d['kind'] != 'action' &&
              ((d['transliteration'] as String?) ?? '').trim().isEmpty)
            d['id'],
      ];
      expect(missing, isEmpty);
      expect(duas['69a']!['transliteration'], 'Subhanallah.');
      expect(
        duas['66b']!['transliteration'],
        startsWith('Allahumma antas-salam'),
      );
      final marked = [
        for (final d in duas.values)
          if (RegExp(
            r"[^A-Za-z' ,.;:!?\-\[\]()]",
          ).hasMatch((d['transliteration'] as String?) ?? ''))
            d['id'],
      ];
      expect(marked, isEmpty);
    });

    test('shipped repeats match their notes', () {
      expect(duas['114']!['kind'], 'action');
      expect(duas['148']!['repeat'], 7);
      expect(duas['83']!['repeat'], 7);
      expect(duas['66a']!['repeat'], 3);
      expect(duas['66b']!['repeat'], 1);
      expect(duas.containsKey('66'), isFalse);
      expect((asset['formerIds'] as Map)['66'], ['66a', '66b']);
      expect(
        normalizeArabic(duas['74']!['arabic'] as String),
        startsWith('اللهم اني استخيرك'),
      );
    });
  });

  test('versesFromQcfSource reads sura, aya, plain text and letters', () {
    const source = '''
  {
    "id": 2,
    "sora": 1,
    "page": 1,
    "aya_no": 2,
    "aya_text": "ٱلۡحَمۡدُ لِلَّهِ رَبِّ ٱلۡعَٰلَمِينَ ٢\n",
    "aya_text_emlaey": "الحمد لله رب العالمين",
  },
  {
    "id": 3,
    "sora": 1,
    "page": 1,
    "aya_no": 3,
    "aya_text": "ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ ٣",
    "aya_text_emlaey": "الرحمن الرحيم",
  },
''';
    final verses = versesFromQcfSource(source);
    expect(verses.map((v) => (v.sora, v.aya, v.plain)), [
      (1, 2, 'الحمد لله رب العالمين'),
      (1, 3, 'الرحمن الرحيم'),
    ]);
    expect(
      verses.first.letters,
      countArabicLetters('ٱلۡحَمۡدُ لِلَّهِ رَبِّ ٱلۡعَٰلَمِينَ'),
    );
  });

  group('after prayer', () {
    Map<String, dynamic> withAfter(Map<String, dynamic> rules) => {
      ...config,
      'afterPrayer': {'chapterId': 27, 'rules': rules},
    };

    test('after-prayer list carries per-prayer rules', () {
      final r = build(
        cfg: withAfter({
          '93': {
            'prayers': ['fajr'],
          },
          '97': {
            'repeat': {'fajr': 3, 'maghrib': 3},
          },
        }),
      );
      final adhkar = r.json['adhkar'] as Map<String, dynamic>;
      final chapter = (r.json['chapters'] as List)
          .cast<Map<String, dynamic>>()
          .firstWhere((c) => c['id'] == 27);
      final list = (adhkar['afterPrayer'] as List).cast<Map<String, dynamic>>();
      expect(list.map((e) => e['id']), chapter['duaIds']);
      expect(list.firstWhere((e) => e['id'] == '93'), {
        'id': '93',
        'prayers': ['fajr'],
      });
      expect(list.firstWhere((e) => e['id'] == '97'), {
        'id': '97',
        'repeat': {'fajr': 3, 'maghrib': 3},
      });
      expect(list.firstWhere((e) => e['id'] == '77'), {'id': '77'});
    });

    test('a rule for a dua not in the chapter throws', () {
      expect(
        () => build(
          cfg: withAfter({
            '1': {
              'prayers': ['fajr'],
            },
          }),
        ),
        throwsStateError,
      );
    });

    test('an unknown prayer name throws', () {
      expect(
        () => build(
          cfg: withAfter({
            '93': {
              'prayers': ['sunrise'],
            },
          }),
        ),
        throwsStateError,
      );
      expect(
        () => build(
          cfg: withAfter({
            '93': {
              'repeat': {'jumuah': 2},
            },
          }),
        ),
        throwsStateError,
      );
    });

    test('no after-prayer config leaves the list out', () {
      expect(
        (build().json['adhkar'] as Map).containsKey('afterPrayer'),
        isFalse,
      );
    });

    test('shipped after-prayer list is chapter 25 with its rules', () {
      final book =
          jsonDecode(File('assets/duas/hisnul_muslim.json').readAsStringSync())
              as Map<String, dynamic>;
      final list = ((book['adhkar'] as Map)['afterPrayer'] as List)
          .cast<Map<String, dynamic>>();
      final chapter = (book['chapters'] as List)
          .cast<Map<String, dynamic>>()
          .firstWhere((c) => c['id'] == 25);
      expect(list.map((e) => e['id']), chapter['duaIds']);
      Map<String, dynamic> rule(String id) =>
          list.firstWhere((e) => e['id'] == id);
      expect(rule('70')['repeat'], {'fajr': 3, 'maghrib': 3});
      expect(rule('72')['prayers'], ['fajr', 'maghrib']);
      expect(rule('73')['prayers'], ['fajr']);
      expect(rule('66a'), {'id': '66a'});
    });
  });
}
