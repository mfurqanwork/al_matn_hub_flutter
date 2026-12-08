import '../../prayer_times/domain/masjid_settings.dart';
import '../../prayer_times/domain/masjid_time.dart';
import '../../prayer_times/domain/prayer_schedule.dart';
import 'alert_id.dart';
import 'notification_prefs.dart';
import 'notification_types.dart';

/// How far ahead alerts are scheduled. Refreshed whenever the app opens.
const alertWindow = Duration(days: 7);

/// The most notifications kept pending, the keep-going notice included.
/// Headroom under iOS's silent limit of 64.
const alertBudget = 50;

/// Adhkar reminders fire this long after Fajr and Asr.
const adhkarOffset = Duration(minutes: 20);

const _keepGoingKey = 'keep-going';

/// Every alert due after [now] and within [alertWindow], soonest first, with
/// a keep-going notice a minute after the last one. Empty while notifications
/// aren't allowed or no city is set ([days] null). Prayer instants are
/// absolute (the city's own zone), so they're returned in UTC unchanged.
/// While [masjid] times are on, a prayer with a masjid time also gets an
/// alert [MasjidSettings.minutesBefore] minutes before it.
List<PlannedAlert> planAlerts({
  required NotificationPrefs prefs,
  required List<PrayerDay>? days,
  required DateTime now,
  MasjidSettings masjid = const MasjidSettings(),
}) {
  if (!prefs.allowed || days == null) return const [];
  final end = now.add(alertWindow);
  final alerts = <PlannedAlert>[];

  void add(
    NotificationKind kind,
    DateTime? time,
    String title,
    String body,
    String route,
  ) {
    if (time == null || !prefs.isOn(kind)) return;
    final at = time.toUtc();
    if (!at.isAfter(now) || at.isAfter(end)) return;
    alerts.add(
      PlannedAlert(
        id: alertId(kind.name, at, title, body),
        channel: typeDefFor(kind).channel,
        at: at,
        title: title,
        body: body,
        route: route,
      ),
    );
  }

  for (final day in days) {
    for (final (kind, slot) in _prayers) {
      add(
        kind,
        day.times[slot],
        slot.label,
        "It's time for ${slot.label}.",
        '/home',
      );
    }
    for (final (kind, slot) in _masjidAlerts) {
      final at = masjidTime(masjid, day, slot);
      if (at == null) continue;
      final name = isJumuah(day, slot) ? "Jumu'ah" : slot.label;
      final where = masjid.name.isEmpty ? 'the masjid' : masjid.name;
      final before = masjid.minutesBefore;
      add(
        kind,
        at.subtract(Duration(minutes: before)),
        name,
        '$name at $where in $before minutes',
        '/home',
      );
    }
    add(
      NotificationKind.morningAdhkar,
      day.times[PrayerSlot.fajr]?.add(adhkarOffset),
      'Morning adhkar',
      'Time for your morning adhkar.',
      '/duas/adhkar/morning',
    );
    add(
      NotificationKind.eveningAdhkar,
      day.times[PrayerSlot.asr]?.add(adhkarOffset),
      'Evening adhkar',
      'Time for your evening adhkar.',
      '/duas/adhkar/evening',
    );
  }

  if (alerts.isEmpty) return const [];
  alerts.sort((a, b) => a.at.compareTo(b.at));
  final kept = alerts.take(alertBudget - 1).toList();

  const title = 'Keep your reminders coming';
  const body = 'Open Al-Matn Hub to keep your prayer and adhkar alerts going.';
  final noticeAt = kept.last.at.add(const Duration(minutes: 1));
  kept.add(
    PlannedAlert(
      id: alertId(_keepGoingKey, noticeAt, title, body),
      channel: NotificationChannel.reminders,
      at: noticeAt,
      title: title,
      body: body,
      route: '/home',
    ),
  );
  return kept;
}

const _prayers = [
  (NotificationKind.fajr, PrayerSlot.fajr),
  (NotificationKind.dhuhr, PrayerSlot.dhuhr),
  (NotificationKind.asr, PrayerSlot.asr),
  (NotificationKind.maghrib, PrayerSlot.maghrib),
  (NotificationKind.isha, PrayerSlot.isha),
];

const _masjidAlerts = [
  (NotificationKind.fajrMasjid, PrayerSlot.fajr),
  (NotificationKind.dhuhrMasjid, PrayerSlot.dhuhr),
  (NotificationKind.asrMasjid, PrayerSlot.asr),
  (NotificationKind.maghribMasjid, PrayerSlot.maghrib),
  (NotificationKind.ishaMasjid, PrayerSlot.isha),
];
