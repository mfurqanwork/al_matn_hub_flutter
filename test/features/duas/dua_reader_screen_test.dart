import 'dart:convert';

import 'package:al_matn_hub_flutter/core/constants/app_constants.dart';
import 'package:al_matn_hub_flutter/features/duas/domain/dua_models.dart';
import 'package:al_matn_hub_flutter/features/duas/domain/dua_providers.dart';
import 'package:al_matn_hub_flutter/features/duas/domain/duas_prefs_notifier.dart';
import 'package:al_matn_hub_flutter/features/duas/presentation/screens/dua_reader_screen.dart';
import 'package:al_matn_hub_flutter/features/notifications/domain/notification_sync.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dua_fixture.dart';

/// 10:00 on 7 December 2026, phone time; no city, so the morning session
/// is `morning:2026-12-07`.
final _now = DateTime(2026, 12, 7, 10);

const _counter = ValueKey('dua-counter');

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<ProviderContainer> pumpReader(
    WidgetTester tester,
    DuaListSource source, {
    String? initialDuaId,
  }) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          duaBookProvider.overrideWith((ref) async => smallBook()),
          nowProvider.overrideWithValue(_now),
          alertDaysProvider.overrideWithValue(null),
        ],
        child: MaterialApp(
          home: DuaReaderScreen(source: source, initialDuaId: initialDuaId),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(
      tester.element(find.byType(DuaReaderScreen)),
    );
  }

  Set<String> readIds(ProviderContainer c) =>
      c.read(adhkarProgressProvider(AdhkarKind.morning)).value!.readIds;

  bool showing(WidgetTester tester, String english) =>
      find.text(english).hitTestable().evaluate().isNotEmpty;

  testWidgets('counter counts down and advances at zero', (tester) async {
    final c = await pumpReader(tester, const AdhkarSource(AdhkarKind.morning));
    expect(showing(tester, 'We have reached the morning.'), isTrue);
    expect(
      find.descendant(of: find.byKey(_counter), matching: find.text('3')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(_counter).hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(_counter).hitTestable());
    await tester.pumpAndSettle();
    expect(showing(tester, 'We have reached the morning.'), isTrue);
    final mid = c.read(adhkarProgressProvider(AdhkarKind.morning)).value!;
    expect(mid.currentId, '77');
    expect(mid.repeatsLeft, 1);

    await tester.tap(find.byKey(_counter).hitTestable());
    await tester.pumpAndSettle();
    expect(
      showing(tester, 'O Allah, by your leave we have reached the morning.'),
      isTrue,
    );
    expect(readIds(c), contains('77'));
  });

  testWidgets('last dua at zero says adhkar is complete', (tester) async {
    SharedPreferences.setMockInitialValues({
      '${AppConstants.prefAdhkarProgressPrefix}morning': jsonEncode({
        'key': 'morning:2026-12-07',
        'readIds': ['77'],
      }),
    });
    final c = await pumpReader(tester, const AdhkarSource(AdhkarKind.morning));
    await tester.tap(find.byKey(_counter).hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('Adhkar complete. May Allah accept it.'), findsOneWidget);
    expect(readIds(c), {'77', '78'});
  });

  testWidgets('swiping forward marks the dua read in adhkar', (tester) async {
    final c = await pumpReader(tester, const AdhkarSource(AdhkarKind.morning));
    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(
      showing(tester, 'O Allah, by your leave we have reached the morning.'),
      isTrue,
    );
    expect(readIds(c), {'77'});
  });

  testWidgets('swiping past the last dua finishes the adhkar', (tester) async {
    SharedPreferences.setMockInitialValues({
      '${AppConstants.prefAdhkarProgressPrefix}morning': jsonEncode({
        'key': 'morning:2026-12-07',
        'readIds': ['77'],
      }),
    });
    final c = await pumpReader(tester, const AdhkarSource(AdhkarKind.morning));
    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(readIds(c), {'77', '78'});
    expect(
      find.text('Adhkar complete. May Allah accept it.').hitTestable(),
      findsOneWidget,
    );
    expect(find.byKey(_counter), findsNothing);
  });

  testWidgets('a tap during the page turn is ignored', (tester) async {
    final c = await pumpReader(tester, const AdhkarSource(AdhkarKind.morning));
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byKey(_counter).hitTestable());
      await tester.pump();
    }
    // The turn to the next dua has started; a 4th quick tap lands now.
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(_counter).hitTestable());
    await tester.pumpAndSettle();
    final p = c.read(adhkarProgressProvider(AdhkarKind.morning)).value!;
    expect(p.readIds, {'77'});
    expect(p.currentId, isNull);
    expect(
      showing(tester, 'O Allah, by your leave we have reached the morning.'),
      isTrue,
    );
    expect(
      find.descendant(of: find.byKey(_counter), matching: find.text('1')),
      findsOneWidget,
    );
  });

  testWidgets('opens at first unread dua', (tester) async {
    SharedPreferences.setMockInitialValues({
      '${AppConstants.prefAdhkarProgressPrefix}morning': jsonEncode({
        'key': 'morning:2026-12-07',
        'readIds': ['77'],
      }),
    });
    await pumpReader(tester, const AdhkarSource(AdhkarKind.morning));
    expect(
      showing(tester, 'O Allah, by your leave we have reached the morning.'),
      isTrue,
    );
  });

  testWidgets('opens at ?dua= outside adhkar', (tester) async {
    await pumpReader(tester, const ChapterSource(27), initialDuaId: '97');
    expect(showing(tester, 'I take refuge in Allah’s perfect words.'), isTrue);
  });

  testWidgets('hides References when reference is null', (tester) async {
    await pumpReader(tester, const ChapterSource(96));
    expect(find.text('References'), findsNothing);
    await pumpReader(tester, const ChapterSource(27));
    expect(find.text('References').hitTestable(), findsOneWidget);
    expect(find.text('Muslim 4/2088'), findsOneWidget);
  });

  testWidgets('evening note shows only in evening adhkar', (tester) async {
    await pumpReader(tester, const AdhkarSource(AdhkarKind.evening));
    expect(find.text('أمسينا وأمسى الملك لله'), findsOneWidget);
    await pumpReader(tester, const AdhkarSource(AdhkarKind.morning));
    expect(find.text('أمسينا وأمسى الملك لله'), findsNothing);
  });

  testWidgets('star toggles favourite', (tester) async {
    final c = await pumpReader(tester, const ChapterSource(27));
    await tester.tap(find.byIcon(Icons.star_border));
    await tester.pumpAndSettle();
    expect(c.read(duaFavouritesProvider).value, {'77'});
    expect(find.byIcon(Icons.star), findsOneWidget);
  });

  testWidgets('arabic is right-to-left Amiri at the text size', (tester) async {
    SharedPreferences.setMockInitialValues({
      AppConstants.prefDuaFontScale: 1.5,
    });
    await pumpReader(tester, const ChapterSource(96));
    final arabic = tester.widget<Text>(
      find.text('سُبْحَانَ الَّذِي سَخَّرَ لَنَا هَذَا'),
    );
    expect(arabic.textDirection, TextDirection.rtl);
    expect(arabic.style?.fontFamily, 'Amiri');
    expect(arabic.style?.fontSize, 26 * 1.5);
  });

  testWidgets('repeat above 1 shows [Nx]', (tester) async {
    await pumpReader(tester, const ChapterSource(27), initialDuaId: '97');
    expect(find.text('[3x]'), findsOneWidget);
  });

  testWidgets('list sheet jumps to a dua', (tester) async {
    await pumpReader(tester, const ChapterSource(27));
    await tester.tap(find.byTooltip('All duas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('I take refuge in Allah’s perfect words.').last);
    await tester.pumpAndSettle();
    expect(showing(tester, 'I take refuge in Allah’s perfect words.'), isTrue);
  });

  testWidgets('favourites with none shows the empty text', (tester) async {
    await pumpReader(tester, const FavouritesSource());
    expect(find.text('No favourites yet. Tap ★ on any dua.'), findsOneWidget);
  });
}
