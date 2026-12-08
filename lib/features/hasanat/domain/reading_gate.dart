/// Minimum reading times, so a deed counts only after it could have been
/// read. All times are passed in; nothing here reads the clock.
library;

Duration _ms(num ms) => Duration(milliseconds: ms.round());

Duration _atLeast(Duration floor, Duration d) => d < floor ? floor : d;

/// 45 s for an average page (539 letters), scaled by the page's letters,
/// and never under 8 s.
Duration quranPageMinimum(int letters) =>
    _atLeast(const Duration(seconds: 8), _ms(45000 * letters / 539));

/// A dua without a counter: 12 letters a second, and never under 3 s.
Duration duaReadMinimum(int letters) =>
    _atLeast(const Duration(seconds: 3), _ms(letters * 1000 / 12));

/// Between two counter taps: 15 letters a second, and never under 0.3 s.
Duration tapMinimum(int letters) =>
    _atLeast(const Duration(milliseconds: 300), _ms(letters * 1000 / 15));

/// A hadith: 17 English characters a second, kept between 5 and 90 s.
Duration hadithMinimum(int englishChars) =>
    _ms((englishChars * 1000 / 17).clamp(5000, 90000));

/// Time an item has been on screen, not counting time while paused (the app
/// in the background).
class DwellTimer {
  Duration _done = Duration.zero;
  DateTime? _since;

  void start(DateTime now) {
    _done = Duration.zero;
    _since = now;
  }

  void pause(DateTime now) {
    final since = _since;
    if (since == null) return;
    _done += now.difference(since);
    _since = null;
  }

  void resume(DateTime now) => _since ??= now;

  Duration elapsed(DateTime now) {
    final since = _since;
    return since == null ? _done : _done + now.difference(since);
  }
}

/// Accepts a counter tap only if it comes at least [minimum] after the last
/// accepted one; the first tap is measured from [start].
class TapGate {
  TapGate(this.minimum);

  final Duration minimum;
  DateTime? _last;

  void start(DateTime now) => _last = now;

  bool accept(DateTime now) {
    final last = _last;
    if (last != null && now.difference(last) < minimum) return false;
    _last = now;
    return true;
  }
}
