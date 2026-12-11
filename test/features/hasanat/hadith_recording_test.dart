import 'dart:convert';
import 'dart:io';

import 'package:al_matn_hub_flutter/features/hadith/data/models/hadith_model.dart';
import 'package:al_matn_hub_flutter/features/hadith/data/repositories/hadith_repository.dart';
import 'package:al_matn_hub_flutter/features/hadith/domain/providers/hadith_providers.dart';
import 'package:al_matn_hub_flutter/features/hadith/presentation/screens/hadith_reader_screen.dart';
import 'package:al_matn_hub_flutter/features/hasanat/data/deed_store.dart';
import 'package:al_matn_hub_flutter/features/hasanat/data/hasanat_providers.dart';
import 'package:al_matn_hub_flutter/features/hasanat/domain/hasanat_rules.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// No Hive: nothing saved, no chapters.
class _FakeRepository extends HadithRepository {
  @override
  Future<Map<String, dynamic>?> getLastRead() async => null;
  @override
  Future<List<Hadith>> getBookmarks() async => const [];
  @override
  Future<bool> getAutoTracing() async => false;
  @override
  Future<List<Map<String, dynamic>>> getChaptersByBook(String bookKey) async =>
      const [];
}

final _rules = RuleBook.fromJson(
  jsonDecode(File('assets/hasanat/rules.json').readAsStringSync())
      as Map<String, dynamic>,
);

const _english = 'Actions are judged by their intentions.';

final _hadiths = [
  const Hadith(
    Book: 'bukhari',
    Chapter_Number: 1,
    Arabic_Text: 'إنما الأعمال بالنيات',
    English_Text: _english,
    Reference: 'Sahih al-Bukhari 1',
  ),
  const Hadith(
    Book: 'bukhari',
    Chapter_Number: 1,
    Arabic_Text: 'نص',
    English_Text: 'The second hadith.',
  ),
];

void main() {
  late DateTime clock;
  late MemoryDeedStore store;
  setUp(() {
    clock = DateTime(2026, 12, 8, 9);
    store = MemoryDeedStore();
  });

  late ProviderContainer container;

  /// The app's root scope outlives the reader, as it does in the app.
  Future<void> pumpScreen(WidgetTester tester, Widget screen) =>
      tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(home: screen),
        ),
      );

  Future<void> pumpReader(WidgetTester tester, {String? reference}) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    container = ProviderContainer(
      overrides: [
        hadithRepositoryProvider.overrideWithValue(_FakeRepository()),
        loadHadithsByBookProvider.overrideWith(
          (ref, args) async =>
              reference == null ? _hadiths : _hadiths.reversed.toList(),
        ),
        deedClockProvider.overrideWithValue(() => clock),
        deedStoreProvider.overrideWithValue(store),
        ruleBookProvider.overrideWith((ref) async => _rules),
      ],
    );
    addTearDown(container.dispose);
    await pumpScreen(
      tester,
      HadithReaderScreen(
        bookKey: 'bukhari',
        chapterNumber: 1,
        initialReference: reference,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('bookmark opens the requested hadith', (tester) async {
    await pumpReader(tester, reference: _hadiths.first.Reference);
    expect(find.text(_english).hitTestable(), findsOneWidget);
  });

  testWidgets('hadith counts on leaving the reader', (tester) async {
    await pumpReader(tester);
    expect(find.text(_english), findsOneWidget);
    clock = clock.add(const Duration(seconds: 5));
    // Closed: the reader leaves the screen.
    await pumpScreen(tester, const SizedBox());
    await tester.pumpAndSettle();
    final deed = store.all().single;
    expect(
      (deed.ref, deed.units, deed.h),
      ('bukhari:Sahih al-Bukhari 1', _english.length, 10),
    );
  });

  testWidgets('hadith swiped past early records nothing', (tester) async {
    await pumpReader(tester);
    clock = clock.add(const Duration(milliseconds: 2499));
    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(store.all(), isEmpty);
    // The second hadith has no reference: chapter/index stands in.
    clock = clock.add(const Duration(seconds: 5));
    await tester.fling(find.byType(PageView), const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    expect([for (final d in store.all()) d.ref], ['bukhari:1/1']);
  });
}
