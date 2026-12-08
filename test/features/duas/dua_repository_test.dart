import 'package:al_matn_hub_flutter/features/duas/domain/arabic_text.dart';
import 'package:al_matn_hub_flutter/features/duas/domain/dua_models.dart';
import 'package:al_matn_hub_flutter/features/duas/domain/dua_providers.dart';
import 'package:al_matn_hub_flutter/features/duas/domain/dua_search.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:al_matn_hub_flutter/features/duas/domain/duas_prefs_notifier.dart';
import 'package:al_matn_hub_flutter/features/hasanat/domain/letter_count.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dua_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('real asset loads', () async {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final book = await c.read(duaBookProvider.future);
    expect(book.categories.length, greaterThanOrEqualTo(25));
    expect(book.categories.take(2).map((c) => c.id), ['morning', 'evening']);
    expect(book.adhkar[AdhkarKind.morning], hasLength(23));
    expect(book.adhkar[AdhkarKind.evening], contains('78e'));
    expect(book.chapters, hasLength(132));
    for (final ids in book.adhkar.values) {
      for (final id in ids) {
        expect(book.duas.containsKey(id), isTrue, reason: id);
      }
    }
    expect(book.source, contains('Hisnul Muslim'));
    expect(searchDuas(book, 'اصبحنا'), isNotEmpty);
  });

  group('hasanat data in the real asset', () {
    late DuaBook book;
    setUpAll(() async {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      book = await c.read(duaBookProvider.future);
    });

    List<int> repeats(List<String> ids) => [
      for (final id in ids) book.duas[id]!.repeat,
    ];

    test('splits 69 into four counters', () {
      expect(
        book.chapters[25]!.duaIds,
        containsAllInOrder(['69a', '69b', '69c', '69d']),
      );
      expect(book.duas.containsKey('69'), isFalse);
      expect(repeats(['69a', '69b', '69c', '69d']), [33, 33, 33, 1]);
      expect(book.duas['69c']!.reference, contains('Muslim'));
    });

    test('splits 106 into three counters', () {
      expect(repeats(['106a', '106b', '106c']), [33, 33, 34]);
    });

    test('recited letters override the arabic field', () {
      expect(book.duas['258']!.letters, countArabicLetters('سبحان الله'));
      expect(
        book.duas['93']!.letters,
        countArabicLetters(
          'لا إله إلا الله وحده لا شريك له له الملك وله الحمد وهو على كل شيء قدير',
        ),
      );
    });

    test('detects the Quran in Ayat al-Kursi and the three Quls', () {
      expect(book.duas['75']!.quranLetters, 184);
      expect(book.duas['76']!.quranLetters, 198);
      expect(book.duas['77']!.quranLetters, 0);
    });

    test("every dua's arabic carries harakat", () {
      final bare = [
        for (final d in book.duas.values)
          if (hasBareWord(d.arabic)) d.id,
      ];
      expect(bare, isEmpty);
    });

    test('evening set uses its own words', () {
      final evening = book.adhkar[AdhkarKind.evening]!;
      for (final id in ['77', '78', '80', '81', '89', '90']) {
        expect(evening, contains('${id}e'), reason: id);
        expect(evening, isNot(contains(id)), reason: id);
        final dua = book.duas['${id}e']!;
        expect(dua.arabic, contains('أَمْسَ'), reason: id);
        expect(dua.eveningNote, isNull, reason: id);
        expect(dua.transliteration, isNotNull, reason: id);
        expect(book.duas[id]!.eveningNote, isNull, reason: id);
        final morningWord = dua.arabic.replaceAll('وَبِكَ أَصْبَحْنَا', '');
        expect(morningWord, isNot(contains('أَصْبَح')), reason: id);
      }
      expect(book.duas['81e']!.note, contains('evening'));
      expect(book.duas['81']!.note, isNot(contains('evening')));
    });

    test('255 says the words, and its note the ten-times reward', () {
      final dua = book.duas['255']!;
      expect(dua.english, startsWith('None has the right to be worshipped'));
      expect(dua.english, isNot(contains('Whoever says')));
      expect(dua.note, contains('Ten times'));
    });

    test('duas without a cut keep no instruction in the english', () {
      for (final id in ['38', '40', '81', '111', '155', '197', '205']) {
        final english = book.duas[id]!.english;
        expect(english, isNot(contains(')(')), reason: id);
        expect(english, isNot(contains('supplication')), reason: id);
        expect(english, isNot(contains('-here')), reason: id);
      }
    });
  });

  test('favourite 69 migrates to 69a', () async {
    SharedPreferences.setMockInitialValues({
      'dua_favourites': ['69', '106', '77'],
    });
    final c = ProviderContainer();
    addTearDown(c.dispose);
    expect(await c.read(duaFavouritesProvider.future), {'69a', '106a', '77'});
  });

  test('favourite 66 moves to 66a', () async {
    SharedPreferences.setMockInitialValues({
      'dua_favourites': ['66', '67', '243'],
    });
    final c = ProviderContainer();
    addTearDown(c.dispose);
    expect(await c.read(duaFavouritesProvider.future), {'66a', '67a', '243a'});
  });

  test('quranLettersFor sums a former id over its parts', () {
    final book = smallBook();
    expect(book.formerIds['79'], ['79a', '79b']);
    expect(book.quranLettersFor('79'), 15);
    expect(book.quranLettersFor('79a'), 10);
    expect(book.quranLettersFor('nope'), 0);
  });

  test('notes and action entries load', () {
    final book = smallBook();
    expect(book.duas['79b']!.note, 'After the salam, say:');
    expect(book.duas['300']!.isAction, isTrue);
    expect(book.duas['79b']!.isAction, isFalse);
  });

  group('hasBareWord', () {
    test('finds a word without harakat', () {
      expect(hasBareWord('صلى الله عليه وسلم'), isTrue);
      expect(hasBareWord('صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ'), isFalse);
    });

    test('ignores the disjoined letters and short words', () {
      expect(hasBareWord('﴿الم﴾'), isFalse);
      expect(hasBareWord('أَعُوذُ ﴿الم﴾ يا'), isFalse);
    });
  });
}
