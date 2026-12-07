import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/notification_types.dart';

/// The phone's notification system, behind a port so scheduling logic and
/// tests never touch the plugin. Only `fln_notification_gateway.dart`
/// implements it for real.
abstract class NotificationGateway {
  /// Creates the channels and wires taps to [onTap] with the alert's route.
  Future<void> init({required void Function(String route) onTap});

  /// The route of the notification whose tap launched the app, if any.
  Future<String?> launchRoute();

  Future<void> schedule(PlannedAlert alert, {required bool exact});
  Future<void> cancel(int id);
  Future<void> cancelAll();
  Future<List<int>> pendingIds();

  Future<bool> permissionGranted();

  /// Shows the system prompt (Android 13+, iOS); true if granted.
  Future<bool> requestPermission();

  Future<bool> canScheduleExact();

  /// Opens Android's "Alarms & reminders" screen; returns the new state.
  Future<bool> requestExactPermission();
}

/// Where notifications aren't supported (web, desktop): does nothing.
class NoopNotificationGateway implements NotificationGateway {
  const NoopNotificationGateway();

  @override
  Future<void> init({required void Function(String route) onTap}) async {}
  @override
  Future<String?> launchRoute() async => null;
  @override
  Future<void> schedule(PlannedAlert alert, {required bool exact}) async {}
  @override
  Future<void> cancel(int id) async {}
  @override
  Future<void> cancelAll() async {}
  @override
  Future<List<int>> pendingIds() async => const [];
  @override
  Future<bool> permissionGranted() async => false;
  @override
  Future<bool> requestPermission() async => false;
  @override
  Future<bool> canScheduleExact() async => false;
  @override
  Future<bool> requestExactPermission() async => false;
}

/// Overridden in `main.dart` with the platform's gateway.
/// Starts [gateway], or falls back to no notifications if the plugin fails,
/// so a broken plugin can't keep the app from opening.
Future<NotificationGateway> startNotifications(
  NotificationGateway gateway, {
  required void Function(String route) onTap,
}) async {
  try {
    await gateway.init(onTap: onTap);
    return gateway;
  } on Object catch (e) {
    debugPrint('Notifications unavailable: $e');
    return const NoopNotificationGateway();
  }
}

final notificationGatewayProvider = Provider<NotificationGateway>(
  (ref) => const NoopNotificationGateway(),
);

/// Whether the phone currently lets the app post notifications. Re-read on
/// resume and after a permission request (invalidate it).
final notificationPermissionProvider = FutureProvider<bool>(
  (ref) => ref.watch(notificationGatewayProvider).permissionGranted(),
);
