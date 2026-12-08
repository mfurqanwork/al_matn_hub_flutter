import 'dart:convert';
import 'dart:io';

import 'package:al_matn_hub_flutter/features/duas/domain/dua_models.dart';
import 'package:al_matn_hub_flutter/features/hasanat/data/deed_recorder.dart';
import 'package:al_matn_hub_flutter/features/hasanat/data/deed_store.dart';
import 'package:al_matn_hub_flutter/features/hasanat/data/hasanat_providers.dart';
import 'package:al_matn_hub_flutter/features/hasanat/domain/hasanat_format.dart';
import 'package:al_matn_hub_flutter/features/hasanat/domain/hasanat_rules.dart';
import 'package:al_matn_hub_flutter/features/hasanat/presentation/hasanat_note_listener.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

final rules = RuleBook.fromJson(
  jsonDecode(File('assets/hasanat/rules.json').readAsStringSync())
      as Map<String, dynamic>,
);
final pages =
    ((jsonDecode(File('assets/quran/page_letters.json').readAsStringSync())
                as Map)['pages']
            as List)
        .cast<int>();

ProviderContainer container(MemoryDeedStore store) =>
    ProviderContainer(overrides: overrides(store));

List<Override> overrides(MemoryDeedStore store) => [
  deedStoreProvider.overrideWithValue(store),
  ruleBookProvider.overrideWith((ref) async => rules),
  pageLettersProvider.overrideWith((ref) async => pages),
  deedClockProvider.overrideWithValue(() => DateTime(2026, 12, 8, 7)),
];

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('groupThousands puts commas every three digits', () {
    expect(groupThousands(0), '0');
    expect(groupThousands(999), '999');
    expect(groupThousands(1390), '1,390');
    expect(groupThousands(1284900), '1,284,900');
  });

  test('recordQuranPage(1) stores 1390 hasanat and 1 noor', () async {
    final store = MemoryDeedStore();
    final c = container(store);
    addTearDown(c.dispose);
    final award = await c
        .read(deedRecorderProvider.notifier)
        .recordQuranPage(1);
    expect((award.hasanat, award.noor), (1390, 1));
    expect(store.all().single.ref, 'p1');
    expect(c.read(deedRecorderProvider), award);
  });

  test('recordDua for #258 stores 1000', () async {
    final store = MemoryDeedStore();
    final c = container(store);
    addTearDown(c.dispose);
    const dua = Dua(
      id: '258',
      chapterId: 130,
      arabic: 'x',
      english: 'x',
      repeat: 100,
      letters: 8,
    );
    final award = await c.read(deedRecorderProvider.notifier).recordDua(dua);
    expect(award.hasanat, 1000);
    final deed = store.all().single;
    expect((deed.ref, deed.units, deed.reps), ('d258', 800, 100));
  });

  test('recordHadith and recordAdhkarSet', () async {
    final store = MemoryDeedStore();
    final c = container(store);
    addTearDown(c.dispose);
    final recorder = c.read(deedRecorderProvider.notifier);
    final h = await recorder.recordHadith(ref: 'bukhari:1', englishChars: 400);
    final s = await recorder.recordAdhkarSet(AdhkarKind.morning);
    expect((h.hasanat, h.noor, s.hasanat, s.noor), (10, 1, 0, 5));
    expect(store.all().map((d) => d.ref), ['bukhari:1', 'morning']);
  });

  Future<WidgetRef> pumpListener(
    WidgetTester tester,
    MemoryDeedStore store,
  ) async {
    late WidgetRef widgetRef;
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides(store),
        child: MaterialApp(
          home: Scaffold(
            body: HasanatNoteListener(
              child: Consumer(
                builder: (context, ref, _) {
                  widgetRef = ref;
                  return const SizedBox();
                },
              ),
            ),
          ),
        ),
      ),
    );
    return widgetRef;
  }

  testWidgets('note is an emerald pill with the hasanat icon', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340); // 360 dp wide
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final widgetRef = await pumpListener(tester, MemoryDeedStore());
    final recorder = widgetRef.read(deedRecorderProvider.notifier);
    await tester.runAsync(() => recorder.recordQuranPage(1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final note = find.byType(SnackBar);
    expect(
      find.descendant(of: note, matching: find.byType(SvgPicture)),
      findsOneWidget,
    );
    expect(find.text('+1,390'), findsOneWidget);
    expect(find.text('hasanat'), findsOneWidget);
    final pill = find.byKey(const ValueKey('hasanat-pill'));
    final box = tester.widget<DecoratedBox>(pill).decoration as BoxDecoration;
    expect(box.gradient, isA<LinearGradient>());
    expect(box.border?.top.color, const Color(0xFFD4AF37));
    final width = tester.getSize(pill).width;
    expect(width, lessThanOrEqualTo(260));
    expect(width, lessThan(360 * 0.6));
    expect(tester.getCenter(pill).dx, closeTo(180, 1));
    await tester.pumpAndSettle(const Duration(seconds: 3));
  });

  testWidgets(
    'note shows +1,390 hasanat after a page and hides when the switch is off',
    (tester) async {
      final store = MemoryDeedStore();
      late WidgetRef widgetRef;
      await tester.pumpWidget(
        ProviderScope(
          overrides: overrides(store),
          child: MaterialApp(
            home: Scaffold(
              body: HasanatNoteListener(
                child: Consumer(
                  builder: (context, ref, _) {
                    widgetRef = ref;
                    return const SizedBox();
                  },
                ),
              ),
            ),
          ),
        ),
      );
      final recorder = widgetRef.read(deedRecorderProvider.notifier);
      await tester.runAsync(() => recorder.recordQuranPage(1));
      await tester.pump();
      expect(find.text('+1,390'), findsOneWidget);
      // The note's 1.5 s starts once its entrance animation ends.
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('+1,390'), findsNothing);

      await widgetRef.read(showHasanatNoteProvider.notifier).set(false);
      await tester.runAsync(() => recorder.recordQuranPage(1));
      await tester.pump();
      expect(find.textContaining('hasanat'), findsNothing);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('hasanat_show_while_reading'), isFalse);
    },
  );
}
