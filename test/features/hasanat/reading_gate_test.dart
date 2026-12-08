import 'package:al_matn_hub_flutter/features/hasanat/domain/reading_gate.dart';
import 'package:flutter_test/flutter_test.dart';

final t0 = DateTime(2026, 12, 8, 9);
DateTime at(int ms) => t0.add(Duration(milliseconds: ms));

void main() {
  test('page minimums scale with letters, floor 8 s', () {
    expect(quranPageMinimum(693), const Duration(milliseconds: 57857));
    expect(quranPageMinimum(139), const Duration(milliseconds: 11605));
    expect(quranPageMinimum(10), const Duration(seconds: 8));
  });

  test('dua and tap minimums use 12 and 15 letters a second', () {
    expect(duaReadMinimum(120), const Duration(seconds: 10));
    expect(duaReadMinimum(5), const Duration(seconds: 3));
    expect(tapMinimum(9), const Duration(milliseconds: 600));
    expect(tapMinimum(2), const Duration(milliseconds: 300));
  });

  test('hadith minimum clamps to 5..90 s', () {
    expect(hadithMinimum(10), const Duration(seconds: 5));
    expect(hadithMinimum(5000), const Duration(seconds: 90));
    expect(hadithMinimum(340), const Duration(seconds: 20));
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
