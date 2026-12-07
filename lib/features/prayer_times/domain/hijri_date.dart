import 'package:hijri/hijri_calendar.dart';

/// English names of the Hijri months, Muharram first.
const List<String> hijriMonthNames = [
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
];

/// The first and last months the Monthly Timetable can show. The `hijri`
/// package covers 1356–1500 AH (14 March 1937 to 16 November 2077); these
/// stay inside it even with a two-day adjustment.
final DateTime firstTimetableMonth = DateTime(1937, 4);
final DateTime lastTimetableMonth = DateTime(2077, 10);

/// The smallest and largest Hijri date adjustment, in days.
const int minHijriAdjustment = -2;
const int maxHijriAdjustment = 2;

class HijriDate {
  const HijriDate(this.day, this.month, this.year);

  final int day;

  /// 1 (Muharram) to 12 (Dhu al-Hijjah).
  final int month;
  final int year;

  String get monthName => hijriMonthNames[month - 1];

  /// `26 Jumada al-Akhirah 1448`.
  String get label => '$day $monthName $year';
}

/// The Umm al-Qura Hijri date of the calendar [date], moved by [adjustment]
/// whole days to match local moon sighting (−1 shows the date a day behind).
HijriDate hijriFor(DateTime date, {int adjustment = 0}) {
  final shifted = DateTime.utc(date.year, date.month, date.day + adjustment);
  final h = HijriCalendar.fromDate(
    DateTime(shifted.year, shifted.month, shifted.day),
  );
  return HijriDate(h.hDay, h.hMonth, h.hYear);
}
