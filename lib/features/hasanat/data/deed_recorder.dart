import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../duas/domain/dua_models.dart';
import '../domain/deed.dart';
import '../domain/deed_pricing.dart';
import 'hasanat_providers.dart';

class DeedAward {
  const DeedAward({required this.hasanat, required this.noor});

  final int hasanat;
  final int noor;
}

/// The one place the readers record deeds. Its state is the last award, so
/// the reading note can show it.
class DeedRecorder extends Notifier<DeedAward?> {
  @override
  DeedAward? build() => null;

  Future<DeedAward> recordQuranPage(int page) async {
    final letters = (await ref.read(pageLettersProvider.future))[page - 1];
    return _record(DeedKind.quranPage, 'p$page', units: letters);
  }

  Future<DeedAward> recordDua(Dua dua) => _record(
    DeedKind.dua,
    'd${dua.id}',
    units: dua.letters * dua.repeat,
    reps: dua.repeat,
    quranLetters: dua.quranLetters,
  );

  Future<DeedAward> recordHadith({
    required String ref,
    required int englishChars,
  }) => _record(DeedKind.hadith, ref, units: englishChars);

  Future<DeedAward> recordAdhkarSet(AdhkarKind kind) =>
      _record(DeedKind.adhkarSet, kind.name, units: 0);

  Future<DeedAward> _record(
    DeedKind kind,
    String deedRef, {
    required int units,
    int reps = 1,
    int quranLetters = 0,
  }) async {
    // The deed happened now, however long the rules take to load.
    final t = ref.read(deedClockProvider)();
    final deeds = ref.read(deedsProvider.notifier);
    final rules = await ref.read(ruleBookProvider.future);
    final deed = priceDeed(
      rules: rules,
      kind: kind,
      ref: deedRef,
      units: units,
      reps: reps,
      quranLetters: quranLetters,
      t: t,
    );
    final award = DeedAward(hasanat: deed.h, noor: deed.n);
    // The app is shutting down: there is nowhere left to keep it.
    if (!ref.mounted) return award;
    await deeds.add(deed);
    if (ref.mounted) state = award;
    return award;
  }
}

final deedRecorderProvider = NotifierProvider<DeedRecorder, DeedAward?>(
  DeedRecorder.new,
);

/// Settings › "Show hasanat while reading"; on by default.
class ShowHasanatNoteNotifier extends Notifier<bool> {
  @override
  bool build() {
    _load();
    return true;
  }

  Future<void> _load() async {
    final saved = (await _prefs())?.getBool(AppConstants.prefShowHasanatNote);
    if (saved != null && ref.mounted) state = saved;
  }

  Future<void> set(bool value) async {
    state = value;
    await (await _prefs())?.setBool(AppConstants.prefShowHasanatNote, value);
  }
}

final showHasanatNoteProvider = NotifierProvider<ShowHasanatNoteNotifier, bool>(
  ShowHasanatNoteNotifier.new,
);

Future<SharedPreferences?> _prefs() async {
  try {
    return await SharedPreferences.getInstance();
  } on MissingPluginException {
    return null;
  }
}
