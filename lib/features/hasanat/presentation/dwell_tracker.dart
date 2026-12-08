import 'package:flutter/widgets.dart';

import '../domain/reading_gate.dart';

/// Times the item a reader has on screen (a page, a dua, a hadith), and
/// says on leaving whether it stayed long enough to count. Time while the
/// app is hidden does not count.
class DwellTracker {
  DwellTracker(this._clock) {
    _lifecycle = AppLifecycleListener(onHide: pause, onShow: resume);
  }

  final DateTime Function() _clock;
  late final AppLifecycleListener _lifecycle;
  final _timer = DwellTimer();
  String? _key;
  Duration _minimum = Duration.zero;
  bool _paused = false;

  /// The key on screen now, if any.
  String? get current => _key;

  void show(String key, Duration minimum) {
    _key = key;
    _minimum = minimum;
    _timer.start(_clock());
    if (_paused) _timer.pause(_clock());
  }

  /// Whether the item on screen has stayed its minimum, not counting time
  /// while the app was hidden.
  bool get met => _key != null && _timer.elapsed(_clock()) >= _minimum;

  /// Ends the current item: its key if it met its minimum, else null.
  String? leave() {
    final key = _key;
    _key = null;
    if (key == null) return null;
    return _timer.elapsed(_clock()) >= _minimum ? key : null;
  }

  void pause() {
    _paused = true;
    _timer.pause(_clock());
  }

  void resume() {
    _paused = false;
    _timer.resume(_clock());
  }

  void dispose() => _lifecycle.dispose();
}
