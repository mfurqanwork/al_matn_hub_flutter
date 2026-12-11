import 'dart:convert';
import 'dart:io';

import 'package:al_matn_hub_flutter/core/constants/app_constants.dart';
import 'package:al_matn_hub_flutter/features/duas/domain/dua_models.dart';
import 'package:al_matn_hub_flutter/features/duas/domain/dua_providers.dart';
import 'package:al_matn_hub_flutter/features/duas/domain/duas_prefs_notifier.dart';
import 'package:al_matn_hub_flutter/features/duas/presentation/screens/dua_reader_screen.dart';
import 'package:al_matn_hub_flutter/features/hasanat/data/deed_store.dart';
import 'package:al_matn_hub_flutter/features/hasanat/data/hasanat_providers.dart';
import 'package:al_matn_hub_flutter/features/hasanat/domain/hasanat_rules.dart';
import 'package:al_matn_hub_flutter/features/notifications/domain/notification_sync.dart';
import 'package:al_matn_hub_flutter/features/prayer_times/domain/prayer_providers.dart';
import 'package:al_matn_hub_flutter/features/settings/counter_haptics.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dua_fixture.dart';

/// 10:00 on 7 December 2026, phone time; no city, so the morning session
/// is `morning:2026-12-07`.
final _now = DateTime(2026, 12, 7, 10);

const _counter = ValueKey('dua-counter');

final _rules = RuleBook.fromJson(
  jsonDecode(File('assets/hasanat/rules.json').readAsStringSync())
      as Map<String, dynamic>,
);

void main() {
  // The deed clock: counter taps and reading times are measured on it.
  late DateTime clock;
  late MemoryDeedStore store;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    clock = _now;
    store = MemoryDeedStore();
  });

  void wait(int seconds) => clock = clock.add(Duration(seconds: seconds));

  /// Waits long enough for any dua's tap minimum, then taps the counter.
  Future<void> tapCounter(WidgetTester tester) async {
    wait(5);
    await tester.tap(find.byKey(_counter).hitTestable());
  }

  List<String> deedRefs() => [for (final d in store.all()) d.ref];

  Future<ProviderContainer> pumpReader(
    WidgetTester tester,
    DuaListSource source, {
    String? initialDuaId,
    DuaBook? book,
    DateTime? now,
  }) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          counterPreferencesProvider.overrideWithValue(prefs),
          duaBookProvider.overrideWith((ref) async => book ?? smallBook()),
          nowProvider.overrideWithValue(now ?? _now),
          alertDaysProvider.overrideWithValue(null),
          deedClockProvider.overrideWithValue(() => clock),
          deedStoreProvider.overrideWithValue(store),
          ruleBookProvider.overrideWith((ref) async => _rules),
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

    await tapCounter(tester);
    await tester.pumpAndSettle();
    await tapCounter(tester);
    await tester.pumpAndSettle();
    expect(showing(tester, 'We have reached the morning.'), isTrue);
    final mid = c.read(adhkarProgressProvider(AdhkarKind.morning)).value!;
    expect(mid.currentId, '77');
    expect(mid.repeatsLeft, 1);

    await tapCounter(tester);
    await tester.pumpAndSettle();
    expect(
      showing(tester, 'O Allah, by your leave we have reached the morning.'),
      isTrue,
    );
    expect(readIds(c), contains('77'));
  });

  testWidgets('haptics follow accepted taps and the saved setting', (
    tester,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final c = await pumpReader(tester, const AdhkarSource(AdhkarKind.morning));
    final calls = <MethodCall>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') calls.add(call);
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.tap(find.byKey(_counter).hitTestable());
    expect(calls, isEmpty);
    await tapCounter(tester);
    await tester.pumpAndSettle();
    expect(calls, hasLength(1));
    await c.read(counterHapticsProvider.notifier).set(false);
    await tapCounter(tester);
    await tester.pumpAndSettle();
    await tapCounter(tester);
    await tester.pumpAndSettle();
    expect(calls, hasLength(1));
    final fresh = ProviderContainer(
      overrides: [counterPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(fresh.dispose);
    expect(fresh.read(counterHapticsProvider), isFalse);
  });

  testWidgets('last dua at zero says adhkar is complete', (tester) async {
    SharedPreferences.setMockInitialValues({
      '${AppConstants.prefAdhkarProgressPrefix}morning': jsonEncode({
        'key': 'morning:2026-12-07',
        'readIds': ['77'],
      }),
    });
    final c = await pumpReader(tester, const AdhkarSource(AdhkarKind.morning));
    await tapCounter(tester);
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
      await tapCounter(tester);
      await tester.pump();
    }
    // The turn to the next dua has started; a 4th quick tap lands now.
    await tester.pump(const Duration(milliseconds: 200));
    await tapCounter(tester);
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

  testWidgets('note shows above the arabic', (tester) async {
    await pumpReader(tester, const ChapterSource(25), initialDuaId: '79b');
    final note = find.text('After the salam, say:');
    expect(note.hitTestable(), findsOneWidget);
    expect(
      tester.getTopLeft(note).dy,
      lessThan(tester.getTopLeft(find.text('اللَّهُمَّ أَنْتَ السَّلاَمُ')).dy),
    );
  });

  group('action duas', () {
    testWidgets('action dua has no counter and records no deed', (
      tester,
    ) async {
      await pumpReader(tester, const ChapterSource(25), initialDuaId: '300');
      expect(showing(tester, 'Get up and pray, if you wish.'), isTrue);
      expect(find.byKey(_counter), findsNothing);
      wait(60);
      await tester.fling(find.byType(PageView), const Offset(300, 0), 1000);
      await tester.pumpAndSettle();
      expect(store.all(), isEmpty);
    });

    testWidgets('an action dua in adhkar counts as read and the set finishes', (
      tester,
    ) async {
      final json = smallBookJson();
      (json['adhkar'] as Map)['morning'] = ['77', '300'];
      final c = await pumpReader(
        tester,
        const AdhkarSource(AdhkarKind.morning),
        book: DuaBook.fromJson(json),
      );
      for (var i = 0; i < 3; i++) {
        await tapCounter(tester);
        await tester.pumpAndSettle();
      }
      expect(find.byKey(_counter), findsNothing);
      wait(60);
      await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
      await tester.pumpAndSettle();
      expect(
        find.text('Adhkar complete. May Allah accept it.'),
        findsOneWidget,
      );
      expect(readIds(c), containsAll(['77', '300']));
      expect(deedRefs(), ['d77', 'morning']);
    });
  });

  group('hasanat', () {
    String counterText(WidgetTester tester) => tester
        .widget<Text>(
          find.descendant(
            of: find.byKey(_counter),
            matching: find.byType(Text),
          ),
        )
        .data!;

    testWidgets('taps faster than the minimum do not advance the counter', (
      tester,
    ) async {
      await pumpReader(tester, const AdhkarSource(AdhkarKind.morning));
      expect(counterText(tester), '3');
      wait(2);
      await tester.tap(find.byKey(_counter).hitTestable());
      await tester.pumpAndSettle();
      expect(counterText(tester), '2');
      // 0.5 s later: under 19 letters ÷ 30 a second.
      clock = clock.add(const Duration(milliseconds: 500));
      await tester.tap(find.byKey(_counter).hitTestable());
      await tester.pumpAndSettle();
      expect(counterText(tester), '2');
      wait(2);
      await tester.tap(find.byKey(_counter).hitTestable());
      await tester.pumpAndSettle();
      expect(counterText(tester), '1');
      expect(store.all(), isEmpty);
    });

    testWidgets('completed counter records once despite the auto page turn', (
      tester,
    ) async {
      await pumpReader(tester, const AdhkarSource(AdhkarKind.morning));
      for (var i = 0; i < 3; i++) {
        await tapCounter(tester);
        await tester.pumpAndSettle();
      }
      expect(
        showing(tester, 'O Allah, by your leave we have reached the morning.'),
        isTrue,
      );
      expect(deedRefs(), ['d77']);
      final deed = store.all().single;
      expect((deed.reps, deed.h, deed.rule), (3, 30, 'general.deed'));
    });

    testWidgets('swiping past a single dua after its time records it', (
      tester,
    ) async {
      await pumpReader(tester, const ChapterSource(27), initialDuaId: '78');
      // Too soon: 78 needs at least 1.5 s.
      await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
      await tester.pumpAndSettle();
      expect(store.all(), isEmpty);
      await tester.fling(find.byType(PageView), const Offset(300, 0), 1000);
      await tester.pumpAndSettle();
      wait(4);
      await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
      await tester.pumpAndSettle();
      expect(deedRefs(), ['d78']);
      expect(store.all().single.h, 10);
    });

    testWidgets('a single dua tapped after its time away does not count', (
      tester,
    ) async {
      await pumpReader(tester, const ChapterSource(27), initialDuaId: '78');
      void go(List<AppLifecycleState> states) {
        for (final s in states) {
          tester.binding.handleAppLifecycleStateChanged(s);
        }
      }

      // 78 needs 3 s, spent in another app.
      go(const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]);
      wait(10);
      go(const [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]);
      await tester.tap(find.byKey(_counter).hitTestable());
      await tester.pumpAndSettle();
      expect(store.all(), isEmpty);
      wait(4);
      await tester.tap(find.byKey(_counter).hitTestable());
      await tester.pumpAndSettle();
      expect(deedRefs(), ['d78']);
    });

    testWidgets('swiping past a repeat dua early records nothing', (
      tester,
    ) async {
      await pumpReader(tester, const AdhkarSource(AdhkarKind.morning));
      wait(60);
      await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
      await tester.pumpAndSettle();
      expect(store.all(), isEmpty);
    });

    testWidgets('finishing every morning dua records one adhkar set', (
      tester,
    ) async {
      final c = await pumpReader(
        tester,
        const AdhkarSource(AdhkarKind.morning),
      );
      for (var i = 0; i < 3; i++) {
        await tapCounter(tester);
        await tester.pumpAndSettle();
      }
      await tapCounter(tester);
      await tester.pumpAndSettle();
      expect(
        find.text('Adhkar complete. May Allah accept it.'),
        findsOneWidget,
      );
      expect(deedRefs(), ['d77', 'd78', 'morning']);
      expect(store.all().last.n, 5);
      final p = c.read(adhkarProgressProvider(AdhkarKind.morning)).value!;
      expect(p.earnedIds, {'77', '78'});
      expect(p.setRecorded, isTrue);

      // Going back and reading 78 again earns it again, but not the set.
      await tester.fling(find.byType(PageView), const Offset(300, 0), 1000);
      await tester.pumpAndSettle();
      await tapCounter(tester);
      await tester.pumpAndSettle();
      expect(deedRefs(), ['d77', 'd78', 'morning', 'd78']);
    });
  });

  testWidgets('transliteration shows under the arabic and hides with the '
      'switch', (tester) async {
    final c = await pumpReader(tester, const ChapterSource(27));
    const latin = 'Asbahna wa asbahal-mulku lillah.';
    expect(showing(tester, latin), isTrue);
    final arabicY = tester
        .getTopLeft(find.text('أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ'))
        .dy;
    expect(tester.getTopLeft(find.text(latin)).dy, greaterThan(arabicY));

    await tester.tap(find.byTooltip('Text'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Transliteration'));
    await tester.pumpAndSettle();

    expect(find.text(latin), findsNothing);
    expect(c.read(showTransliterationProvider).value, isFalse);
  });

  testWidgets('text sheet changes the shared font scale', (tester) async {
    final c = await pumpReader(tester, const ChapterSource(27));
    await tester.tap(find.byTooltip('Text'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Larger text'));
    await tester.pumpAndSettle();
    expect(c.read(duaFontScaleProvider).value, 1.1);
    await tester.tap(find.byTooltip('Smaller text'));
    await tester.tap(find.byTooltip('Smaller text'));
    await tester.pumpAndSettle();
    expect(c.read(duaFontScaleProvider).value, 0.9);
  });

  testWidgets("reader title says After Jumu'ah on friday", (tester) async {
    await pumpReader(
      tester,
      const AdhkarSource(AdhkarKind.afterDhuhr),
      now: DateTime(2026, 12, 11, 13),
    );
    expect(find.text("After Jumu'ah Adhkar"), findsOneWidget);
  });

  testWidgets('after-prayer set has its own repeats', (tester) async {
    await pumpReader(
      tester,
      const AdhkarSource(AdhkarKind.afterFajr),
      initialDuaId: '79b',
    );
    expect(find.text('After Fajr Adhkar'), findsOneWidget);
    expect(find.text('[3x]'), findsOneWidget);
  });

  testWidgets('finishing an after-prayer set records after-dhuhr with 5 '
      'noor', (tester) async {
    await pumpReader(tester, const AdhkarSource(AdhkarKind.afterDhuhr));
    for (var i = 0; i < 3; i++) {
      await tapCounter(tester);
      await tester.pumpAndSettle();
    }
    wait(60);
    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Adhkar complete. May Allah accept it.'), findsOneWidget);
    expect(deedRefs(), ['d79a', 'after-dhuhr']);
    expect(store.all().last.n, 5);
  });
}
