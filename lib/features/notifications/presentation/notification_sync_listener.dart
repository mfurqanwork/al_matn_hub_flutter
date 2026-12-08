import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../hasanat/data/habit_providers.dart';
import '../../prayer_times/domain/masjid_settings.dart';
import '../../prayer_times/domain/prayer_settings.dart';
import '../data/notification_gateway.dart';
import '../domain/notification_prefs_notifier.dart';
import '../domain/notification_sync.dart';

/// Where the app opens: the screen a tapped notification points at, else Home.
Future<String> startRoute(NotificationGateway gateway) async =>
    await gateway.launchRoute() ?? '/home';

/// Keeps scheduled alerts current: syncs on the first frame, on every resume
/// (which slides the 7-day window forward), and whenever a notification
/// switch, the prayer-time inputs (city, method, Asr), the masjid
/// settings, the reminder time or whether today's minimum is met change.
class NotificationSyncListener extends ConsumerStatefulWidget {
  const NotificationSyncListener({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<NotificationSyncListener> createState() =>
      _NotificationSyncListenerState();
}

class _NotificationSyncListenerState
    extends ConsumerState<NotificationSyncListener> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _sync);
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _sync() {
    if (!mounted) return;
    // The user may have changed the permission in system settings.
    ref.invalidate(notificationPermissionProvider);
    ref.read(notificationSyncProvider)();
  }

  @override
  Widget build(BuildContext context) {
    // Only changes after the first load count: loading → data is not a change.
    ref.listen(notificationPrefsProvider.select((s) => s.value), (prev, next) {
      if (prev != null && next != null) _sync();
    });
    ref.listen(
      prayerSettingsProvider.select((s) {
        final v = s.value;
        return v == null ? null : (v.location, v.method, v.asr);
      }),
      (prev, next) {
        if (prev != null && next != null && prev != next) _sync();
      },
    );
    ref.listen(masjidSettingsProvider.select((s) => s.value), (prev, next) {
      if (prev != null && next != null && prev != next) _sync();
    });
    // Today's reminder goes once the minimum is met, and comes back if
    // the goal is raised.
    ref.listen(habitMinimumMetTodayProvider, (prev, next) {
      if (prev != null && prev != next) _sync();
    });
    ref.listen(habitGoalsProvider.select((g) => g.value?.reminderMinutes), (
      prev,
      next,
    ) {
      if (prev != null && next != null && prev != next) _sync();
    });
    return widget.child;
  }
}
