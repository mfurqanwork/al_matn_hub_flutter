import 'package:timezone/timezone.dart' as tz;

import 'masjid_settings.dart';
import 'prayer_schedule.dart';

/// Whether [slot] on [day] is Jumu'ah: Dhuhr on a Friday.
bool isJumuah(PrayerDay day, PrayerSlot slot) =>
    slot == PrayerSlot.dhuhr && day.date.weekday == DateTime.friday;

/// The masjid's time for [slot] on [day], or null when masjid times are off,
/// [slot] is not one of the five prayers, or no time is set for it. On a
/// Friday, Dhuhr uses Jumu'ah's time when that is set.
tz.TZDateTime? masjidTime(MasjidSettings s, PrayerDay day, PrayerSlot slot) {
  if (!s.enabled) return null;
  final adhan = day.times[slot];
  if (adhan == null) return null;
  var rule = s.rules[slot];
  if (rule == null) return null;
  if (isJumuah(day, slot) && s.jumuah is! MasjidOff) rule = s.jumuah;
  return switch (rule) {
    MasjidOff() => null,
    MasjidOffset(:final minutes) => adhan.add(Duration(minutes: minutes)),
    MasjidFixed(:final hour, :final minute) => tz.TZDateTime(
      adhan.location,
      day.date.year,
      day.date.month,
      day.date.day,
      hour,
      minute,
    ),
  };
}
