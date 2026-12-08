import 'package:al_matn_hub_flutter/features/hasanat/domain/reading_gate.dart';
import 'package:al_matn_hub_flutter/features/hasanat/presentation/dwell_tracker.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DateTime now;
  late DwellTracker tracker;
  setUp(() {
    now = DateTime(2026, 12, 8, 9);
    tracker = DwellTracker(() => now);
  });
  tearDown(() => tracker.dispose());
  void wait(int seconds) => now = now.add(Duration(seconds: seconds));

  test('leaving before the minimum records nothing', () {
    tracker.show('p1', const Duration(seconds: 12));
    wait(11);
    expect(tracker.leave(), isNull);
  });

  test('leaving after the minimum returns the key', () {
    tracker.show('p1', const Duration(seconds: 12));
    wait(12);
    expect(tracker.leave(), 'p1');
    // Nothing is on screen any more.
    expect(tracker.leave(), isNull);
  });

  test('paused time does not count', () {
    tracker.show('p1', const Duration(seconds: 12));
    wait(5);
    tracker.pause();
    wait(60);
    tracker.resume();
    wait(5);
    expect(tracker.leave(), isNull);
    tracker.show('p2', const Duration(seconds: 12));
    wait(5);
    tracker.pause();
    wait(60);
    tracker.resume();
    wait(7);
    expect(tracker.leave(), 'p2');
  });

  test('quran page counts when the reader closes after the minimum', () {
    final recorded = <String>[];
    // What the reader does: show on open, and on page change leave + show.
    tracker.show('p1', quranPageMinimum(139));
    wait(12);
    final left = tracker.leave();
    if (left != null) recorded.add(left);
    tracker.show('p2', quranPageMinimum(430));
    wait(40);
    // Closed with the close button: dispose leaves the current page.
    final closing = tracker.leave();
    if (closing != null) recorded.add(closing);
    expect(recorded, ['p1', 'p2']);
  });
}
