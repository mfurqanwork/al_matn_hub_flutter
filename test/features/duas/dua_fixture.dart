import 'package:al_matn_hub_flutter/features/duas/domain/dua_models.dart';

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
  ],
  'duas': [
    {
      'id': '77',
      'chapterId': 27,
      'arabic': 'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ',
      'english': 'We have reached the morning.',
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
      'repeat': 1,
      'reference': null,
    },
  ],
  'adhkar': {
    'morning': ['77', '78'],
    'evening': ['77', '78e', '97'],
  },
});
