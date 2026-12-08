import 'package:al_matn_hub_flutter/features/duas/domain/dua_models.dart';

/// A small book in the asset's shape.
DuaBook smallBook() => DuaBook.fromJson(smallBookJson());

/// [smallBook] as JSON, for tests that change a list.
Map<String, dynamic> smallBookJson() => {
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
    {
      'id': 'daily',
      'title': 'Daily Life',
      'style': 'clay',
      'icon': 'home_rounded',
      'chapterIds': [96, 27],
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
    {
      'id': 25,
      'title': 'After prayer',
      'duaIds': ['79a', '79b', '300'],
    },
  ],
  'duas': [
    {
      'id': '77',
      'chapterId': 27,
      'arabic': 'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ',
      'english': 'We have reached the morning.',
      'transliteration': 'Asbahna wa asbahal-mulku lillah.',
      'repeat': 3,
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
      'transliteration': 'Subhan-Allah, alladhi sakhkhara lana hadha.',
      'repeat': 1,
      'reference': null,
    },
    {
      'id': '79a',
      'chapterId': 25,
      'arabic': 'أَسْتَغْفِرُ اللَّهَ',
      'english': 'I ask Allah for forgiveness.',
      'repeat': 3,
      'quranLetters': 10,
    },
    {
      'id': '79b',
      'chapterId': 25,
      'arabic': 'اللَّهُمَّ أَنْتَ السَّلاَمُ',
      'english': 'O Allah, You are As-Salam.',
      'repeat': 1,
      'note': 'After the salam, say:',
      'quranLetters': 5,
    },
    {
      'id': '300',
      'chapterId': 25,
      'arabic': 'يَقُومُ يُصَلِّي',
      'english': 'Get up and pray, if you wish.',
      'repeat': 1,
      'kind': 'action',
      'note': 'Get up and pray, if you wish.',
    },
  ],
  'adhkar': {
    'morning': ['77', '78'],
    'evening': ['77', '78e', '97'],
    'afterPrayer': [
      {'id': '79a'},
      {
        'id': '79b',
        'prayers': ['fajr', 'maghrib'],
        'repeat': {'fajr': 3},
      },
      {'id': '300'},
    ],
  },
  'formerIds': {
    '79': ['79a', '79b'],
  },
};
