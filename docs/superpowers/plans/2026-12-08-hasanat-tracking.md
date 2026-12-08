# Hasanat Tracking Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ship v1.5.0. Deeds done in the Quran, Duas and Hadith readers are counted as hasanat, using sourced rules and reading-time gates. Every deed goes into an on-device history. A Hasanat page (Today, Week and Sources tabs) and a Home card show it. New emerald-and-gold icons are added for Duas, Hadith, Hasanat and Noor.

**Architecture:**

- **Pure domain:** `lib/features/hasanat/domain/` holds no Flutter, no IO and no `DateTime.now()`. It has:
  - letter counting;
  - the rules book;
  - pricing a deed from its rule;
  - the reading-time gates;
  - day totals.
- **Storage:** an append-only `DeedStore` behind an interface, with a Hive implementation used by the app and an in-memory one used by tests.
- **Recording:** one `DeedRecorder` notifier is the only thing the three readers call.
- **Build-time data:** two tool scripts produce the Quran page-letter table and extend the dua asset with letter and Quran data. The app never counts the Quran at runtime.

**Tech Stack:** Flutter 3.41, Riverpod 3, go_router 17, Hive (`hive_flutter`, already used), `flutter_svg`, SharedPreferences, and `qcf_quran_plus` (its data source file is read by the tool only).

**Spec:** `docs/superpowers/specs/2026-12-08-hasanat-tracking-design.md`. Read it before any task; the plan argues from it.

## Global Constraints

- **Version:** `1.5.0+10500`. Release per `docs/RELEASING.md`, with a `## [1.5.0]` CHANGELOG section.
- **Branch:** work on `feature/hasanat-tracking`. Commit after every task, with no attribution lines. Keep CRLF files CRLF: `main_screen.dart` and `quran_menu_screen.dart` are CRLF.
- **Domain purity:** `lib/features/hasanat/domain/**` imports neither Flutter, Hive nor SharedPreferences. Time is always a parameter.
- **Letter rule:** count only code points in U+0621–U+063A, U+0641–U+064A and U+0671.
- **Quran text:** the Uthmani `aya_text` from `qcf_quran_plus`'s `lib/src/data/quran_data.dart`, using its `page` field.
- **Expected counts:** the whole-Quran total is exactly **325,387**. Page 1 is **139**, page 552 is **693** (the longest page) and page 604 is **198**. The average used for timing is **539**.
- **Gates:**
  - Quran page: max(8 s, 45 s × letters ÷ 539).
  - Dua read without a counter: max(3 s, letters ÷ 12 s).
  - Counter tap: max(0.3 s, recited letters ÷ 15 s).
  - Hadith: clamp(English chars ÷ 17 s, 5 s, 90 s).
- **Rules:** `quran.letter` = 10 per letter. `dhikr.tasbih100` = 1,000 for #258. `dhikr.tahlil100` = 100 for #93. `dhikr.tahlil.morningEvening` = 10 for #92. `general.deed` = 10 per repetition, and 10 per hadith.
- **Limits:** none. Every completed reading earns. The gates are the only limit.
- **Noor:** Quran page 1, dua 1 per completion, hadith 1, adhkar set 5.
- **Day key:** the local calendar date (`yyyy-mm-dd`) of the deed's time.
- **Asset IDs:** split dua ids are `69a`–`69d` and `106a`–`106c`. Favourites saved as `69` or `106` move to `69a` and `106a`.
- **Copy:** the header line reads exactly "at the least — Allah multiplies as He wills". The general rule's label reads exactly "general rule: we count one dua / one hadith as one good deed". The Settings switch reads exactly "Show hasanat while reading", and is on by default.
- **Colours and type:** follow the screens they sit beside. The tabs copy Bookmarks' `TabBar` (indicator and label `0xFF007A33`, unselected grey). The title row copies Bookmarks (logo, Amiri `titleLarge` bold, `titleSpacing: 20`). The Home card is a `ContinueReadingBanner`.
- **Checks:** `flutter test` passes, and `flutter analyze --no-fatal-infos` shows no new warnings or errors.

## Review Focus

1. **The app goes to the background mid-page.** Time away must not count toward a gate. Test `dwell timer excludes time while paused` (Task 3), plus the reader wiring in Tasks 6–8.
2. **Leaving the reader with the back or close button, not by swiping.** The current page or hadith must still count if its gate was met. Tests `quran page counts when the reader closes after the minimum` (Task 6) and `hadith counts on leaving the reader` (Task 8).
3. **The dua counter's auto-turn after completion.** It must not record the dua a second time through the swipe-past path. Test `completed counter records once despite the auto page turn` (Task 7).
4. **Rules change between versions.** Past entries are re-priced from `kind` and `ref`, including a dua that gains a stated rule. Test `recalculates past deeds when rules version changes` (Task 4).
5. **A deed recorded just before midnight, and the page viewed after midnight.** The deed belongs to the day it was recorded. Test `deed day is the local date it was recorded` (Task 4).

---

### Task 1: Letter counting and the Quran page table

**Files:**
- Create: `lib/features/hasanat/domain/letter_count.dart`
- Create: `tool/build_quran_letters.dart`
- Create: `assets/quran/page_letters.json` (generated, committed)
- Modify: `pubspec.yaml` (add `assets/quran/` and `assets/hasanat/`)
- Test: `test/features/hasanat/letter_count_test.dart`, `test/tool/build_quran_letters_test.dart`

**Interfaces:**
- Produces: `int countArabicLetters(String text)`.
- Produces: `tool/build_quran_letters.dart` exposes `List<int> pageLettersFromQcfSource(String dartSource)`. It returns 604 counts, where index 0 is page 1.
- Produces: an asset JSON shaped `{"source": "...", "total": 325387, "pages": [139, 160, ...]}`.

- [ ] **Step 1: Write the failing tests**

```dart
test('counts base letters and alef wasla, skips marks and digits', () {
  expect(countArabicLetters('ٱلۡحَمۡدُ لِلَّهِ رَبِّ ٱلۡعَٰلَمِينَ ٢'), 17);
  expect(countArabicLetters('الٓمٓ'), 3);
});
test('qcf source gives 604 pages totalling 325387', () {
  final pages = pageLettersFromQcfSource(File(qcfDataPath()).readAsStringSync());
  expect(pages.length, 604);
  expect(pages.reduce((a, b) => a + b), 325387);
  expect(pages[0], 139);
  expect(pages[551], 693);
  expect(pages[603], 198);
});
test('committed asset matches the generator', () { /* decode asset, compare to pageLettersFromQcfSource */ });
```

`qcfDataPath()` resolves `package:qcf_quran_plus/src/data/quran_data.dart` with `Isolate.resolvePackageUri`. Count the expected letters in the first test by hand from the rule before you rely on them. If the hand count of the first string differs from 17, correct the expectation, not the rule.

- [ ] **Step 2: Run** `flutter test test/features/hasanat/letter_count_test.dart test/tool/build_quran_letters_test.dart`. Expected: FAIL, because the functions are not defined.
- [ ] **Step 3: Implement.**
  - `countArabicLetters` follows the Global Constraints letter rule.
  - `pageLettersFromQcfSource` reads each record's `"page"` and `"aya_text"` with a regex across lines. A text can start on the line after its key. Then it sums `countArabicLetters` per page.
  - `main()` writes the asset.
  - Run `dart run tool/build_quran_letters.dart`.
- [ ] **Step 4: Run the tests.** Expected: PASS.
- [ ] **Step 5: Commit:** `feat(hasanat): Quran page letter table from the Uthmani text`.

### Task 2: Dua data: recited letters, Quranic letters, split tasbih

**Files:**
- Modify: `tool/duas/convert.dart`. Check its line endings first and keep them.
- Modify: `tool/build_duas.dart`.
- Create: `tool/duas/recited.json`.
- Regenerate: `assets/duas/hisnul_muslim.json`.
- Modify: `lib/features/duas/domain/dua_models.dart`.
- Modify: `lib/features/duas/domain/duas_prefs_notifier.dart` (favourites migration).
- Test: `test/tool/build_duas_test.dart`, `test/features/duas/dua_repository_test.dart`.

**Interfaces:**
- Consumes: `countArabicLetters`.
- Produces: `Dua` gains three fields:
  - `final int letters`: the recited letters of one repetition;
  - `final int quranLetters`: the letters of the whole Quranic verses it contains, 0 if none;
  - `final String? rewardNote`: unused for now, `null`.
  
  The JSON keys are `letters` and `quranLetters`. When missing, `letters` falls back to `countArabicLetters(arabic)` and `quranLetters` to 0.
- Produces: the chapter `duaIds` list `69a, 69b, 69c, 69d` in place of `69`, and `106a, 106b, 106c` in place of `106`.

- [ ] **Step 1: Write the failing tests** in `build_duas_test.dart`:
  - `splits 69 into four counters`: ids `69a`–`69d` with repeats `[33, 33, 33, 1]`, the Arabic `سُبْحَانَ اللَّهِ`, `الْحَمْدُ لِلَّهِ`, `اللَّهُ أَكْبَرُ` and the tahlil, each with the original reference.
  - `splits 106 into three counters`: repeats `[33, 33, 34]`.
  - `recited letters override the arabic field`: #258 has `letters == countArabicLetters('سبحان الله')`.
  - `detects whole Quranic verses`: #75 has `quranLetters` equal to the Ayat al-Kursi letters, and #76 has the three Quls. Match the normalised dua text against `aya_text_emlaey`, and count the letters from `aya_text`.
  - `bracketed instructions are not counted`: #93's `letters` excludes `(مائة مرة إذا أصبح)`.
  
  In `dua_repository_test.dart`, add `favourite 69 migrates to 69a`.
- [ ] **Step 2: Run** `flutter test test/tool/build_duas_test.dart`. Expected: FAIL.
- [ ] **Step 3: Implement.**
  - **`recited.json`:** maps a dua id to the Arabic recited for one repetition. It covers every dua with `repeat > 1`, after the split. Write each entry from that dua's own `arabic` field, never from memory, and fix #255's English to match its Arabic (the ten-times hadith).
  - **Converter:** it applies the splits, the overrides, bracket stripping and verse matching.
  - **Review report:** `build_duas.dart` writes `tool/duas_quranic_review.md`, listing each detected Quranic dua and its verses, for a person to check.
  - **Rebuild:** run `dart run tool/build_duas.dart`. The source is already in `tool/duas/source/`.
- [ ] **Step 4: Run** `flutter test test/tool test/features/duas`. Expected: PASS, with the existing duas tests still green.
- [ ] **Step 5: Commit:** `feat(duas): recited and Quranic letter counts; split after-prayer and sleep tasbih`.

### Task 3: Rules book, deed pricing and reading gates (pure)

**Files:**
- Create: `assets/hasanat/rules.json`
- Create: `lib/features/hasanat/domain/hasanat_rules.dart`
- Create: `lib/features/hasanat/domain/deed.dart`
- Create: `lib/features/hasanat/domain/deed_pricing.dart`
- Create: `lib/features/hasanat/domain/reading_gate.dart`
- Test: `test/features/hasanat/rules_and_pricing_test.dart`, `test/features/hasanat/reading_gate_test.dart`

**Interfaces:**
- Produces:
  - `enum RuleKind { stated, general }`
  - `enum RuleUnit { letter, completion, repetition }`
  - `class HasanatRule { id, kind, unit, amount, title, text, reference, grade, note?, url?, duaIds }`
  - `class RuleBook { int version; String updated; List<HasanatRule> rules; factory RuleBook.fromJson(Map) }`
- Produces:
  - `enum DeedKind { quranPage, dua, hadith, adhkarSet }`
  - `class Deed { DateTime t; String day; DeedKind kind; String ref; String rule; int units; int reps; int h; int n; toJson(); fromJson() }`
  - `String dayKey(DateTime t)`, giving the local `yyyy-mm-dd`.
- Produces: `Deed priceDeed({required RuleBook rules, required DeedKind kind, required String ref, required int units, required int reps, int quranLetters = 0, required DateTime t})`. It chooses the rule as follows:
  - `quranPage` → `quran.letter`;
  - `dua` → a stated rule whose `duaIds` contains the ref; otherwise `quran.letter` if `quranLetters > 0`, with `units = quranLetters × reps`; otherwise `general.deed`;
  - `hadith` → `general.deed` with `reps = 1`;
  - `adhkarSet` → no hasanat, and `rule` is `'none'`.
  
  Hasanat are worked out as: `letter` → units × amount; `completion` → amount; `repetition` → reps × amount. Noor follows the Global Constraints.
- Produces:
  - `Duration quranPageMinimum(int letters)`
  - `Duration duaReadMinimum(int letters)`
  - `Duration tapMinimum(int letters)`
  - `Duration hadithMinimum(int englishChars)`
  - `class DwellTimer { void start(DateTime now); void pause(DateTime now); void resume(DateTime now); Duration elapsed(DateTime now); }`
  - `class TapGate { TapGate(Duration minimum); bool accept(DateTime now); }`. The first tap is measured from `start`.

- [ ] **Step 1: Write the failing tests.**

```dart
test('page minimums scale with letters, floor 8 s', () {
  expect(quranPageMinimum(693), const Duration(milliseconds: 57857)); // page 552
  expect(quranPageMinimum(139), const Duration(milliseconds: 11605)); // page 1
  expect(quranPageMinimum(10), const Duration(seconds: 8));
});
test('hadith minimum clamps to 5..90 s', () { expect(hadithMinimum(10), const Duration(seconds: 5)); expect(hadithMinimum(5000), const Duration(seconds: 90)); });
test('dwell timer excludes time while paused', () { /* start 0s, pause 10s, resume 70s, elapsed at 80s == 20s */ });
test('tap gate rejects taps faster than the minimum', () { /* min 600ms: accept at 600, reject at 900, accept at 1200 */ });
test('#258 completion prices 1000 via dhikr.tasbih100', () { /* h == 1000, n == 1 */ });
test('general dua with repeat 3 prices 30', () {});
test('a Quranic dua prices quranLetters x reps x 10', () { /* quranLetters 50, reps 3 → h == 1500, rule quran.letter */ });
test('hadith prices 10 under general.deed', () {});
test('adhkar set prices 0 hasanat and 5 noor', () {});
test('rules.json loads every rule the pricing names', () {});
```

Fill each `/* */` from the Interfaces values. The first test pins the rounding: `Duration(milliseconds: (45000 * letters / 539).round())`, and the same rounding to whole milliseconds for the other minimums.
- [ ] **Step 2: Run** `flutter test test/features/hasanat`. Expected: FAIL.
- [ ] **Step 3: Implement** the files above, and write `rules.json` with the five rules from the spec's table: `version: 1`, `updated: "2026-12-08"`, each rule's wording, reference, grade, disagreement note and sunnah.com URL. The `general.deed` title is the exact general-rule label.
- [ ] **Step 4: Run the tests.** Expected: PASS.
- [ ] **Step 5: Commit:** `feat(hasanat): rules book, deed pricing and reading gates`.

### Task 4: Deed store and totals

**Files:**
- Create: `lib/features/hasanat/data/deed_store.dart` (the `DeedStore` interface, `HiveDeedStore` and `MemoryDeedStore`)
- Create: `lib/features/hasanat/domain/day_totals.dart`
- Create: `lib/features/hasanat/domain/hasanat_providers.dart`
- Modify: `lib/main.dart`: open the Hive store and override `deedStoreProvider`, the same way `notificationGatewayProvider` is overridden.
- Test: `test/features/hasanat/deed_store_test.dart`

**Interfaces:**
- Produces: `abstract class DeedStore { Future<void> add(Deed d); List<Deed> all(); Future<void> replaceAll(List<Deed> deeds); int? get rulesVersion; Future<void> setRulesVersion(int v); }`. The `HiveDeedStore.open()` box name is `deeds`, with the meta key `rulesVersion`.
- Produces: `class DayTotals { int hasanat; int stated; int general; int noor; Map<DeedSource, int> bySource; Map<DeedSource, int> countBySource; }` and `enum DeedSource { quran, duas, hadith }`. Also `Map<String, DayTotals> totalsByDay(List<Deed> deeds, RuleBook rules)`. `dua`, `adhkarSet` and Quranic duas all count as `duas`.
- Produces: `List<Deed> recalculate(List<Deed> deeds, RuleBook rules, {required int Function(String ref) duaQuranLetters})`, which re-prices each deed from `kind` and `ref`.
- Produces these providers:
  - `deedStoreProvider` (defaults to `MemoryDeedStore`);
  - `ruleBookProvider` (`FutureProvider<RuleBook>` from the asset);
  - `pageLettersProvider` (`FutureProvider<List<int>>`);
  - `deedClockProvider` (`Provider<DateTime Function()>`, `DateTime.now` by default);
  - `deedsProvider` (a `Notifier<List<Deed>>` exposing the store's list);
  - `todayTotalsProvider`;
  - `weekTotalsProvider` (the last 7 day keys, oldest first);
  - `allTimeHasanatProvider`.
  
  On first read, if `store.rulesVersion != rules.version`, run `recalculate`, then `replaceAll` and `setRulesVersion`.

- [ ] **Step 1: Write the failing tests:**
  - `memory store keeps deeds in order`;
  - `totals split stated and general by source`;
  - `deed day is the local date it was recorded`: a deed at 23:59:30 is on day D, even when read at 00:00:10;
  - `recalculates past deeds when rules version changes`: a deed for dua `X`, priced under `general.deed`, becomes stated after a version-2 book adds `X`;
  - `hive store round-trips a deed`: use `Hive.init(tempDir)`.
- [ ] **Step 2: Run** `flutter test test/features/hasanat/deed_store_test.dart`. Expected: FAIL.
- [ ] **Step 3: Implement.** Store deeds as `Map` values with Hive auto-increment keys, so no adapter is needed.
- [ ] **Step 4: Run.** Expected: PASS.
- [ ] **Step 5: Commit:** `feat(hasanat): deed store, totals and recalculation`.

### Task 5: DeedRecorder and the reading note

**Files:**
- Create: `lib/features/hasanat/domain/deed_recorder.dart`
- Create: `lib/features/hasanat/presentation/hasanat_note_listener.dart`
- Modify: `lib/features/quran/presentation/screens/main_screen.dart` (CRLF): wrap the shell body in `HasanatNoteListener`.
- Modify: `lib/core/constants/app_constants.dart`: add `prefShowHasanatNote = 'hasanat_show_while_reading'`.
- Test: `test/features/hasanat/deed_recorder_test.dart`

**Interfaces:**
- Consumes: the Task 3 and Task 4 providers.
- Produces `deedRecorderProvider` (a `Notifier<DeedAward?>` holding the last award) with:
  - `Future<DeedAward> recordQuranPage(int page)`
  - `Future<DeedAward> recordDua(Dua dua)`
  - `Future<DeedAward> recordHadith({required String ref, required int englishChars})`
  - `Future<DeedAward> recordAdhkarSet(AdhkarKind kind)`
  
  `class DeedAward { int hasanat; int noor; }`.
- Produces `showHasanatNoteProvider` (a `Notifier<bool>` backed by SharedPreferences, default `true`, with `set(bool)`).
- The listener shows a floating `SnackBar` reading `+5,320 hasanat`, using a thousands separator, for 1.5 s. It shows only when the award's hasanat is above 0 and the switch is on.

- [ ] **Step 1: Write the failing tests:**
  - `recordQuranPage(1) stores 1390 hasanat and 1 noor`;
  - `recordDua for #258 stores 1000`;
  - `note shows +1,390 hasanat after a page and hides when the switch is off`. This is a widget test with `MainScreen`-free `HasanatNoteListener` over a `Scaffold`.
- [ ] **Step 2: Run.** Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** the tests plus `flutter test test/widget_test.dart`. Expected: PASS.
- [ ] **Step 5: Commit:** `feat(hasanat): one recorder for all readers, and the reading note`.

### Task 6: Quran reader counts pages

**Files:**
- Create: `lib/features/hasanat/presentation/dwell_tracker.dart`: a small class the readers share. It owns a `DwellTimer`, the current key and its minimum, and the pause and resume calls from an `AppLifecycleListener`.
- Modify: `lib/features/quran/presentation/screens/quran_reader_screen.dart`.
- Test: `test/features/hasanat/dwell_tracker_test.dart`.

**Interfaces:**
- Produces `class DwellTracker { DwellTracker(DateTime Function() clock); void show(String key, Duration minimum); String? leave(); void pause(); void resume(); void dispose(); }`. `leave()` returns the key when its minimum was met, and `null` otherwise.
- The Quran reader calls these:
  - `show('p$page', quranPageMinimum(letters[page-1]))` on open and on every `onPageChanged`;
  - `leave()` before each new `show`, and in `dispose`.
  
  When `leave` returns a key, the reader calls `recordQuranPage`.

- [ ] **Step 1: Write the failing tests:**
  - `leaving before the minimum records nothing`;
  - `leaving after the minimum returns the key`;
  - `paused time does not count`;
  - `quran page counts when the reader closes after the minimum`. This one drives `DwellTracker` through show, then dispose, with a fake clock. The QCF widget is not pumped.
- [ ] **Step 2: Run.** Expected: FAIL.
- [ ] **Step 3: Implement** the tracker, and wire it into the reader. The reader gets `pageLettersProvider` and `deedClockProvider`.
- [ ] **Step 4: Run** `flutter test`. Expected: PASS.
- [ ] **Step 5: Commit:** `feat(quran): count recited pages after their reading time`.

### Task 7: Dua reader: tap gate, completion, adhkar set

**Files:**
- Modify: `lib/features/duas/presentation/screens/dua_reader_screen.dart`.
- Modify: `lib/features/duas/domain/adhkar_session.dart`: `AdhkarProgress` gains `earnedIds` (a `Set<String>`) and `setRecorded` (a `bool`). Both are JSON-compatible, and both default to empty or false when missing.
- Modify: `lib/features/duas/domain/duas_prefs_notifier.dart`: add `markEarned(String id)` and `markSetRecorded()`.
- Test: `test/features/duas/dua_reader_screen_test.dart`.

**Behaviour:**
- **Tap gate:** each dua page gets a `TapGate(tapMinimum(dua.letters))`, started when the page shows. For `repeat == 1`, the minimum is `duaReadMinimum(dua.letters)` instead. A rejected tap leaves the counter unchanged.
- **Completion:** when the counter reaches 0, the reader calls `recordDua(dua)` once and flags that visit as recorded. The auto page turn that follows must not record it again.
- **Swipe-past:** moving past a `repeat == 1` dua after `duaReadMinimum` records it, unless the visit was already recorded. Moving past a `repeat > 1` dua before its counter finishes records nothing.
- **Adhkar progress:** in adhkar, every recorded dua calls `markEarned`. When `earnedIds` covers the session's dua ids and `!setRecorded`, the reader calls `recordAdhkarSet(kind)` and `markSetRecorded()`.
- **Existing behaviour stays:** `markRead` keeps its current use for "read" ticks and the resume position.

- [ ] **Step 1: Write the failing tests**, overriding `deedClockProvider` with a mutable fake time and `deedStoreProvider` with `MemoryDeedStore`:
  - `taps faster than the minimum do not advance the counter`;
  - `completed counter records once despite the auto page turn`;
  - `swiping past a single dua after its time records it`;
  - `swiping past a repeat dua early records nothing`;
  - `finishing every morning dua records one adhkar set`.
- [ ] **Step 2: Run** `flutter test test/features/duas/dua_reader_screen_test.dart`. Expected: the new tests FAIL. Existing tests that tap quickly will also fail: advance the fake clock in them by each tap's minimum, without changing what they assert.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `flutter test test/features/duas`. Expected: PASS.
- [ ] **Step 5: Commit:** `feat(duas): gate counter taps and record completed duas`.

### Task 8: Hadith reader counts hadith

**Files:**
- Modify: `lib/features/hadith/presentation/screens/hadith_reader_screen.dart`
- Test: `test/features/hasanat/hadith_recording_test.dart`

**Interfaces:**
- Consumes: `DwellTracker`, `hadithMinimum` and `recordHadith`.
- `ref` is `'${bookKey}:${h.Reference ?? '$chapterNumber/$index'}'`, and `englishChars` is `h.cleanEnglish.length`.
- The reader calls `show` on the first build of the hadith list and on every `onPageChanged`, and calls `leave` before each `show` and in `dispose`.

- [ ] **Step 1: Write the failing tests:** `hadith counts on leaving the reader` and `hadith swiped past early records nothing`. Both pump `HadithReaderScreen`, overriding `loadHadithsByBookProvider` with a two-hadith list and setting a fake clock.
- [ ] **Step 2: Run.** Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `flutter test`. Expected: PASS.
- [ ] **Step 5: Commit:** `feat(hadith): count hadith read after their reading time`.

### Task 9: Icons in the app

**Files:**
- Create: `assets/icons/duas.svg`, `assets/icons/hadith.svg`, `assets/icons/hasanat.svg`, `assets/icons/noor.svg`. Copy them from `docs/superpowers/specs/2026-12-08-hasanat-icons/`.
- Modify: `lib/features/quran/presentation/screens/main_screen.dart` (CRLF): the Hadith tab uses `hadith.svg` and the Duas tab uses `duas.svg`, through `SvgPicture.asset` at `iconSizeNavBar`, with the same `tabIcon` opacity.
- Modify: `lib/features/quran/presentation/screens/home_screen.dart`:
  - "Continue Hadith" gets `leading:` with the `hadith.svg` picture;
  - the quick actions "Hadith Books" and "Supplications" use `hadith.svg` and `duas.svg`;
  - `_ActionCard` gains SVG support when the path ends in `.svg`.
- Modify: `lib/features/hadith/presentation/screens/hadith_picker_screen.dart`: the banner gets `leading:` with `hadith.svg`.
- Test: `test/widget_test.dart`, or a new `test/features/hasanat/icons_test.dart`.

- [ ] **Step 1: Write the failing test:** `bottom bar shows the duas and hadith svgs`. It finds a `SvgPicture` whose `bytesLoader` asset name is each new path.
- [ ] **Step 2: Run.** Expected: FAIL.
- [ ] **Step 3: Implement.** Before replacing any asset text, check that `flutter_svg` renders each SVG: a filter or gradient it doesn't support shows up blank. If one renders blank, simplify that SVG and keep its look.
- [ ] **Step 4: Run** `flutter test`. Expected: PASS.
- [ ] **Step 5: Commit:** `feat(ui): Duas, Hadith, Hasanat and Noor icons`.

### Task 10: Hasanat page, Home card, Settings switch

**Files:**
- Create: `lib/features/hasanat/presentation/hasanat_routes.dart`. It defines `/hasanat` and its child `deeds?source=quran|duas|hadith`.
- Create: `lib/features/hasanat/presentation/screens/hasanat_screen.dart` (the Today, Week and Sources tabs) and `hasanat_deeds_screen.dart`.
- Create: `lib/features/hasanat/presentation/widgets/hasanat_home_card.dart`.
- Modify: `lib/core/router.dart`: add the hasanat route inside the `ShellRoute`, next to `/settings`.
- Modify: `home_screen.dart`: put `HasanatHomeCard` after `AdhkarHomeCard`, using the same 12 dp gaps.
- Modify: `settings_screen.dart`: add a "Hasanat" `_SectionHeader` before "App", holding the "Show hasanat while reading" switch (same style as `_SwitchTile`).
- Test: `test/features/hasanat/hasanat_screen_test.dart`.

**UI checklist** (taken from Bookmarks, Home and Settings, the pages these sit beside):
- **App bar:** white, logo and Amiri `titleLarge` bold "Hasanat", `titleSpacing: 20`, `automaticallyImplyLeading: false`, and a back button like Settings'.
- **Tabs:** a Bookmarks-style `TabBar` in `AppBar.bottom`: Today, Week, Sources.
- **Header:** above the tabs, a green `ContinueReadingBanner`-style header. It shows today's hasanat (the `hasanat.svg` leading icon), the exact "at the least" line, and Noor (`noor.svg`).
- **Today tab:**
  - three source rows with `ic_quran.png`, `duas.svg` and `hadith.svg`, each with its count and a one-line basis;
  - the "From stated amounts" and "From the general rule" lines;
  - the five latest deeds.
  
  Tapping a row opens `hasanat_deeds_screen` for today and that source. Each deed there shows its calculation ("532 letters × 10", "3 × 10", "1,000 · Muslim 2698") and its rule's reference. A dua deed also shows the dua's own `reference` text, so a reward promised in words (such as the salawat's) is visible.
- **Week tab:** seven bars (today in primary, the rest in `primaryContainer`) and the all-time total.
- **Sources tab:** every rule card, showing its title, amount and unit, wording, reference, grade, note and a link opened with `url_launcher`. Only add `url_launcher` if it is not already a dependency; if it would be new, show the URL as selectable text instead. Below the cards, a closing note covers four points in plain words: letter counting, reading times, that these are minimums, and the scholars' caution about counting. If the rules have been updated, the tab also shows "Rules updated on <updated>".
- **Home card:** a `ContinueReadingBanner` titled "Today's hasanat", with the number as its subtitle, `hasanat.svg` as leading, and a tap that opens `/hasanat`.
- **No overflow** at text scale 1.0 and 1.3, on a 360 dp-wide phone.

- [ ] **Step 1: Write the failing widget tests**, seeding a `MemoryDeedStore` with one page (1,390), #258 (1,000) and one hadith (10):
  - `home card shows today's hasanat 2,400 and opens /hasanat`;
  - `today tab splits stated 2,390 and general 10`;
  - `sources tab lists every rule with its reference`;
  - `week tab shows seven bars`;
  - `settings switch turns the reading note off`;
  - `hasanat page has no overflow at 1.3x text`.
- [ ] **Step 2: Run.** Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `flutter test` and `flutter analyze --no-fatal-infos`. Expected: all pass, with no new warnings.
- [ ] **Step 5: Commit:** `feat(hasanat): Hasanat page, Home card and settings switch`.

### Task 11: Release prep

**Files:** `pubspec.yaml` (`version: 1.5.0+10500`), `CHANGELOG.md`, `README.md` (one Features line).

- [ ] **Step 1:** Add `## [1.5.0] - <release date>` with these entries:
  - **Added:** Hasanat tracking for Quran pages, duas and hadith, with sourced rules and reading-time checks; the Hasanat page; the Home card; new icons.
  - **Changed:** the after-prayer and before-sleep tasbih now count each phrase separately, and too-fast counter taps don't count.
- [ ] **Step 2:** Run `flutter test` and `flutter analyze --no-fatal-infos`. Expected: everything green.
- [ ] **Step 3:** Commit `chore: v1.5.0`. Then follow `docs/RELEASING.md` (PR, merge, tag) only when the user says to.
