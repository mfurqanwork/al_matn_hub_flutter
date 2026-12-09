import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../hasanat/data/habit_providers.dart';
import '../../prayer_times/domain/masjid_settings.dart';
import '../../prayer_times/domain/prayer_providers.dart';
import '../../prayer_times/domain/prayer_schedule.dart';
import '../../prayer_times/domain/prayer_settings.dart';
import '../data/notification_gateway.dart';
import 'alert_planner.dart';
import 'notification_prefs.dart';
import 'notification_prefs_notifier.dart';

/// Brings the phone's pending notifications in line with [planAlerts]: cancels
/// what no longer belongs and (re)schedules every planned alert. Scheduling an
/// id again replaces it, so running it twice leaves the same alerts. Every
/// alert is set again because the plugin's pending list can outlive the
/// alarms (a force-stop drops them) and doesn't record exact or inexact.
/// The only place alerts are scheduled.
Future<void> syncNotifications({
  required NotificationGateway gateway,
  required NotificationPrefs prefs,
  required List<PrayerDay>? days,
  required DateTime now,
  MasjidSettings masjid = const MasjidSettings(),
  ({int minutes, bool metToday})? habit,
}) async {
  if (!prefs.allowed || !await gateway.permissionGranted()) {
    await gateway.cancelAll();
    return;
  }
  // An alert due in the next few seconds would be past by the time the
  // plugin sees it.
  final planned = planAlerts(
    prefs: prefs,
    days: days,
    now: now.add(const Duration(seconds: 5)),
    masjid: masjid,
    habit: habit,
  );
  final exact = prefs.exactTiming && await gateway.canScheduleExact();
  final plannedIds = {for (final a in planned) a.id};
  final pending = (await gateway.pendingIds()).toSet();

  for (final id in pending) {
    if (!plannedIds.contains(id)) await gateway.cancel(id);
  }
  for (final alert in planned) {
    try {
      await gateway.schedule(alert, exact: exact);
    } on Object catch (e) {
      // One bad alert mustn't cost the rest of the week.
      debugPrint('Could not schedule alert ${alert.id}: $e');
    }
  }
}

/// Yesterday through the 7×24 h window from [now]: before Fajr, last
/// night's Isha and its late alerts still belong to yesterday's prayer day.
/// Null until a city is set.
List<PrayerDay>? alertDaysAt(PrayerSettings? settings, DateTime now) {
  final location = settings?.location;
  if (settings == null || location == null) return null;
  final local = tz.TZDateTime.from(now, tz.getLocation(location.timezone));
  return _daysFrom(settings, DateTime(local.year, local.month, local.day));
}

/// [alertDaysAt] for the city's date today, rebuilt when that date changes.
final alertDaysProvider = Provider<List<PrayerDay>?>((ref) {
  final settings = ref.watch(prayerSettingsProvider).value;
  final date = ref.watch(cityDateProvider);
  if (settings?.location == null || date == null) return null;
  return _daysFrom(settings!, date);
});

List<PrayerDay> _daysFrom(PrayerSettings settings, DateTime today) =>
    computePrayerDays(
      location: settings.location!,
      method: settings.method,
      asr: settings.asr,
      from: DateTime(today.year, today.month, today.day - 1),
      count: 9,
    );

/// The wall clock a sync plans from. Not [nowProvider]: that is the last
/// tick, which can be days old when the app resumes from the background.
final notificationClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

/// Runs [syncNotifications] with the saved switches and current prayer
/// times. Calls are queued so two triggers never interleave.
final notificationSyncProvider = Provider<Future<void> Function()>((ref) {
  Future<void> last = Future.value();
  return () {
    final run = last.then((_) async {
      final settings = await ref.read(prayerSettingsProvider.future);
      final prefs = await ref.read(notificationPrefsProvider.future);
      final masjid = await ref.read(masjidSettingsProvider.future);
      final goals = await ref.read(habitGoalsProvider.future);
      final now = ref.read(notificationClockProvider)();
      await syncNotifications(
        gateway: ref.read(notificationGatewayProvider),
        prefs: prefs,
        days: alertDaysAt(settings, now),
        now: now,
        masjid: masjid,
        habit: (
          minutes: goals.reminderMinutes,
          metToday: ref.read(habitMinimumMetTodayProvider),
        ),
      );
    });
    last = run.catchError((_) {});
    return run;
  };
});
