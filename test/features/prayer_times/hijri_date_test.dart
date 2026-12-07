import 'package:al_matn_hub_flutter/features/prayer_times/domain/hijri_date.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('converts with the Umm al-Qura calendar', () {
    final h = hijriFor(DateTime(2026, 12, 10));
    expect((h.day, h.month, h.year), (1, 7, 1448));
    expect(h.label, '1 Rajab 1448');
  });

  test('an adjustment of -1 moves the month start a day later', () {
    expect(
      hijriFor(DateTime(2026, 12, 11), adjustment: -1).label,
      '1 Rajab 1448',
    );
    expect(
      hijriFor(DateTime(2026, 12, 10), adjustment: -1).label,
      '29 Jumada al-Akhirah 1448',
    );
  });

  test("matches the owner's Bahawalpur calendar with -1", () {
    expect(
      hijriFor(DateTime(2026, 12, 7), adjustment: -1).label,
      '26 Jumada al-Akhirah 1448',
    );
  });

  test('+2 moves two days the other way', () {
    expect(
      hijriFor(DateTime(2026, 12, 8), adjustment: 2).label,
      '1 Rajab 1448',
    );
  });

  test('uses our English month names', () {
    expect(hijriMonthNames, [
      'Muharram',
      'Safar',
      "Rabi' al-Awwal",
      "Rabi' al-Akhir",
      'Jumada al-Ula',
      'Jumada al-Akhirah',
      'Rajab',
      "Sha'ban",
      'Ramadan',
      'Shawwal',
      "Dhu al-Qa'dah",
      'Dhu al-Hijjah',
    ]);
    expect(hijriFor(DateTime(2026, 12, 10)).monthName, 'Rajab');
  });

  test('every day of the reachable months converts, with any adjustment', () {
    for (final adjustment in [-2, 2]) {
      for (final d in [DateTime(1937, 4, 1), DateTime(2077, 10, 31)]) {
        expect(() => hijriFor(d, adjustment: adjustment), returnsNormally);
      }
    }
    expect(firstTimetableMonth, DateTime(1937, 4));
    expect(lastTimetableMonth, DateTime(2077, 10));
  });
}
