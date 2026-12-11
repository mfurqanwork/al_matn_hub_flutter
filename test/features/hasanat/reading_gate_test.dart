import 'package:al_matn_hub_flutter/features/hasanat/domain/reading_gate.dart';
import 'package:flutter_test/flutter_test.dart';

final t0 = DateTime(2026, 12, 8, 9);
DateTime at(int ms) => t0.add(Duration(milliseconds: ms));

void main() {
  test('page minimums scale with letters, floor 4 s', () {
    expect(quranPageMinimum(693), const Duration(milliseconds: 28929));
    expect(quranPageMinimum(139), const Duration(milliseconds: 5802));
    expect(quranPageMinimum(10), const Duration(seconds: 4));
  });

  test('dua and tap minimums use 24 and 30 letters a second', () {
    expect(duaReadMinimum(120), const Duration(seconds: 5));
    expect(duaReadMinimum(5), const Duration(milliseconds: 1500));
    expect(tapMinimum(9), const Duration(milliseconds: 300));
    expect(tapMinimum(2), const Duration(milliseconds: 150));
  });

  test('hadith minimum clamps to 2.5..45 s', () {
    expect(hadithMinimum(10), const Duration(milliseconds: 2500));
    expect(hadithMinimum(5000), const Duration(seconds: 45));
    expect(hadithMinimum(340), const Duration(seconds: 10));
  });

  test('dwell timer excludes time while paused', () {
    final timer = DwellTimer()..start(at(0));
    timer.pause(at(10000));
    expect(timer.elapsed(at(60000)), const Duration(seconds: 10));
    timer.resume(at(70000));
    expect(timer.elapsed(at(80000)), const Duration(seconds: 20));
  });

  test('dwell timer ignores a second pause or resume', () {
    final timer = DwellTimer()..start(at(0));
    timer
      ..pause(at(10000))
      ..pause(at(20000))
      ..resume(at(30000))
      ..resume(at(40000));
    expect(timer.elapsed(at(50000)), const Duration(seconds: 30));
  });

  test('tap gate rejects taps faster than the minimum', () {
    final gate = TapGate(const Duration(milliseconds: 600))..start(at(0));
    expect(gate.accept(at(300)), isFalse);
    expect(gate.accept(at(600)), isTrue);
    expect(gate.accept(at(900)), isFalse);
    expect(gate.accept(at(1200)), isTrue);
  });
}
