import 'package:timezone/timezone.dart' as tz;

import '../../prayer_times/domain/masjid_settings.dart';
import '../../prayer_times/domain/masjid_time.dart';
import '../../prayer_times/domain/prayer_schedule.dart';
import 'dua_models.dart';

/// The prayer an adhkar session starts at.
PrayerSlot _startSlot(AdhkarKind kind) => switch (kind) {
  AdhkarKind.morning => PrayerSlot.fajr,
  AdhkarKind.evening => PrayerSlot.asr,
  _ => kind.prayer!,
};

String _date(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// Which session [now] falls in, e.g. `morning:2026-12-07`: the city date of
/// the latest Fajr (morning), Asr (evening) or the set's prayer (after
/// prayer) at or before [now]. After Isha it stays that Isha's date past
/// midnight. Before the
/// first one in [days] it is the day before. Without [days] (no city set), the
/// calendar date of [now].
String sessionKey(AdhkarKind kind, DateTime now, List<PrayerDay>? days) {
  if (days == null || days.isEmpty) {
    return '${kind.name}:${_date(now.toLocal())}';
  }
  final slot = _startSlot(kind);
  DateTime? date;
  for (final day in days) {
    final start = day.times[slot];
    if (start == null || start.isAfter(now)) break;
    date = day.date;
  }
  final first = days.first.date;
  date ??= DateTime(first.year, first.month, first.day - 1);
  return '${kind.name}:${_date(date)}';
}

/// Which adhkar Home shows: morning from Fajr until Asr, evening from Asr
/// until the next Fajr. Morning when no city is set.
AdhkarKind currentAdhkar(DateTime now, List<PrayerDay>? days) {
  if (days == null || days.isEmpty) return AdhkarKind.morning;
  for (final day in days) {
    final fajr = day.times[PrayerSlot.fajr];
    final asr = day.times[PrayerSlot.asr];
    if (fajr == null || asr == null) continue;
    if (!fajr.isAfter(now) && asr.isAfter(now)) return AdhkarKind.morning;
  }
  return AdhkarKind.evening;
}

typedef AfterPrayerWindow = ({
  AdhkarKind kind,
  tz.TZDateTime start,
  tz.TZDateTime end,
});

/// The after-prayer set due at [now]: that of the latest of the five prayers
/// at or before [now]. It opens at the prayer's masjid time when there is
/// one, else its adhan, and runs until the next prayer's adhan (Isha's until
/// the next Fajr). Null with no [days], before it opens, or when [days] does
/// not reach the next prayer.
AfterPrayerWindow? afterPrayerWindow(
  DateTime now,
  List<PrayerDay>? days,
  MasjidSettings masjid,
) {
  if (days == null) return null;
  final timeline = [
    for (final day in days)
      for (final slot in MasjidSettings.prayers)
        if (day.times[slot] case final adhan?)
          (day: day, slot: slot, adhan: adhan),
  ];
  final i = timeline.lastIndexWhere((e) => !e.adhan.isAfter(now));
  if (i < 0 || i + 1 >= timeline.length) return null;
  final e = timeline[i];
  final start = masjidTime(masjid, e.day, e.slot) ?? e.adhan;
  if (now.isBefore(start)) return null;
  return (
    kind: AdhkarKind.afterPrayer(e.slot),
    start: start,
    end: timeline[i + 1].adhan,
  );
}

/// What has been read in one adhkar session.
class AdhkarProgress {
  const AdhkarProgress({
    required this.key,
    this.readIds = const {},
    this.currentId,
    this.repeatsLeft,
    this.earnedIds = const {},
    this.setRecorded = false,
  });

  factory AdhkarProgress.fromJson(Map<String, dynamic> j) => AdhkarProgress(
    key: j['key'] as String,
    readIds: {...(j['readIds'] as List? ?? const []).cast<String>()},
    currentId: j['currentId'] as String?,
    repeatsLeft: j['repeatsLeft'] as int?,
    earnedIds: {...(j['earnedIds'] as List? ?? const []).cast<String>()},
    setRecorded: (j['setRecorded'] as bool?) ?? false,
  );

  /// The [sessionKey] this progress belongs to.
  final String key;
  final Set<String> readIds;

  /// The dua whose counter is part-way, and how many repeats it has left.
  final String? currentId;
  final int? repeatsLeft;

  /// Duas recorded as deeds this session (read for their full time or
  /// counted to the end), and whether the whole set has been recorded.
  final Set<String> earnedIds;
  final bool setRecorded;

  Map<String, dynamic> toJson() => {
    'key': key,
    'readIds': [...readIds],
    'currentId': currentId,
    'repeatsLeft': repeatsLeft,
    'earnedIds': [...earnedIds],
    'setRecorded': setRecorded,
  };

  AdhkarProgress copyWith({
    Set<String>? readIds,
    String? Function()? currentId,
    int? Function()? repeatsLeft,
    Set<String>? earnedIds,
    bool? setRecorded,
  }) => AdhkarProgress(
    key: key,
    readIds: readIds ?? this.readIds,
    currentId: currentId == null ? this.currentId : currentId(),
    repeatsLeft: repeatsLeft == null ? this.repeatsLeft : repeatsLeft(),
    earnedIds: earnedIds ?? this.earnedIds,
    setRecorded: setRecorded ?? this.setRecorded,
  );

  /// Where the reader opens: the first id not yet read, or 0 when all are.
  int firstUnreadIndex(List<String> ids) {
    final i = ids.indexWhere((id) => !readIds.contains(id));
    return i < 0 ? 0 : i;
  }
}
