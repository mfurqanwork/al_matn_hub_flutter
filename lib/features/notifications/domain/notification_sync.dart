import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../prayer_times/domain/prayer_providers.dart';
import '../../prayer_times/domain/prayer_schedule.dart';
import '../../prayer_times/domain/prayer_settings.dart';
import '../data/notification_gateway.dart';
import 'alert_planner.dart';
import 'notification_prefs.dart';
import 'notification_prefs_notifier.dart';

/// Brings the phone's pending notifications in line with [planAlerts]: cancels
/// what no longer belongs and schedules what's missing. Running it twice with
/// the same input changes nothing. The only place alerts are scheduled.
Future<void> syncNotifications({
  required NotificationGateway gateway,
  required NotificationPrefs prefs,
  required List<PrayerDay>? days,
  required DateTime now,
}) async {
  if (!prefs.allowed || !await gateway.permissionGranted()) {
    await gateway.cancelAll();
    return;
  }
  final planned = planAlerts(prefs: prefs, days: days, now: now);
  final exact = prefs.exactTiming && await gateway.canScheduleExact();
  final plannedIds = {for (final a in planned) a.id};
  final pending = (await gateway.pendingIds()).toSet();

  for (final id in pending) {
    if (!plannedIds.contains(id)) await gateway.cancel(id);
  }
  for (final alert in planned) {
    if (!pending.contains(alert.id)) {
      await gateway.schedule(alert, exact: exact);
    }
  }
}

/// Enough city days to cover the 7×24 h window from any time today; null
/// until a city is set.
final alertDaysProvider = Provider<List<PrayerDay>?>((ref) {
  final settings = ref.watch(prayerSettingsProvider).value;
  final location = settings?.location;
  final date = ref.watch(cityDateProvider);
  if (settings == null || location == null || date == null) return null;
  return computePrayerDays(
    location: location,
    method: settings.method,
    asr: settings.asr,
    from: date,
    count: 8,
  );
});

/// Runs [syncNotifications] with the saved switches and current prayer
/// times. Calls are queued so two triggers never interleave.
final notificationSyncProvider = Provider<Future<void> Function()>((ref) {
  Future<void> last = Future.value();
  return () {
    final run = last.then((_) async {
      await ref.read(prayerSettingsProvider.future);
      final prefs = await ref.read(notificationPrefsProvider.future);
      await syncNotifications(
        gateway: ref.read(notificationGatewayProvider),
        prefs: prefs,
        days: ref.read(alertDaysProvider),
        now: DateTime.now(),
      );
    });
    last = run.catchError((_) {});
    return run;
  };
});
