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

/// The daily-minimum reminder's text. Fixed and without numbers: it is
/// scheduled days ahead, so counts would be stale.
const habitReminderTitle = 'Daily minimum';
const habitReminderBody =
    "Today's minimum isn't done yet. A page or a dua keeps your streak going.";

/// Every alert due after [now] and within [alertWindow], soonest first, with
/// a keep-going notice a minute after the last one. Empty while notifications
/// aren't allowed or no city is set ([days] null). Prayer instants are
/// absolute (the city's own zone), so they're returned in UTC unchanged.
/// While [masjid] times are on, a prayer with a masjid time also gets an
/// alert [MasjidSettings.minutesBefore] minutes before it.
///
/// With [habit], the daily-minimum reminder fires at its local time of day
/// on each of the next 7 days, with or without a city, skipping today once
/// its minimum is met. These come first in the budget.
List<PlannedAlert> planAlerts({
  required NotificationPrefs prefs,
  required List<PrayerDay>? days,
  required DateTime now,
  MasjidSettings masjid = const MasjidSettings(),
  ({int minutes, bool metToday})? habit,
}) {
  if (!prefs.allowed) return const [];
  final end = now.add(alertWindow);
  final reminders = <PlannedAlert>[];
  if (habit != null && prefs.isOn(NotificationKind.habitReminder)) {
    final local = now.toLocal();
    for (var i = habit.metToday ? 1 : 0; i <= 7; i++) {
      final at = DateTime(
        local.year,
        local.month,
        local.day + i,
        0,
        habit.minutes,
      ).toUtc();
      if (!at.isAfter(now) || at.isAfter(end)) continue;
      reminders.add(
        PlannedAlert(
          id: alertId(
            NotificationKind.habitReminder.name,
            at,
            habitReminderTitle,
            habitReminderBody,
          ),
          channel: NotificationChannel.reminders,
          at: at,
          title: habitReminderTitle,
          body: habitReminderBody,
          route: '/hasanat',
        ),
      );
    }
  }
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

  for (final day in days ?? const <PrayerDay>[]) {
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

  if (alerts.isEmpty && reminders.isEmpty) return const [];
  alerts.sort((a, b) => a.at.compareTo(b.at));
  final kept = alerts.take(alertBudget - 1 - reminders.length).toList();
  reminders.sort((a, b) => a.at.compareTo(b.at));

  // After the last prayer-side alert kept: where the week runs out first.
  // With no city only the daily reminder is planned, so the body says that.
  const title = 'Keep your reminders coming';
  final body = kept.isEmpty
      ? 'Open Al-Matn Hub to keep your daily reminder going.'
      : 'Open Al-Matn Hub to keep your prayer and adhkar alerts going.';
  final noticeAt = (kept.isEmpty ? reminders : kept).last.at.add(
    const Duration(minutes: 1),
  );
  kept.addAll(reminders);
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
  kept.sort((a, b) => a.at.compareTo(b.at));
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
