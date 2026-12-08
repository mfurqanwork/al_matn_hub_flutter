import 'dart:io' show Platform;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../domain/notification_types.dart';
import 'notification_gateway.dart';

/// [NotificationGateway] on Android and iOS through
/// flutter_local_notifications. The only file that imports the plugin.
class FlnNotificationGateway implements NotificationGateway {
  FlnNotificationGateway([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  @override
  Future<void> init({required void Function(String route) onTap}) async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings(
          '@drawable/ic_stat_notification',
        ),
        // Permission is asked from Settings, never at launch.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) {
        final route = response.payload;
        if (route != null && route.isNotEmpty) onTap(route);
      },
    );
    final android = _android;
    if (android != null) {
      for (final channel in NotificationChannel.values) {
        await android.createNotificationChannel(
          AndroidNotificationChannel(
            channel.id,
            channel.label,
            importance: _importance(channel),
          ),
        );
      }
    }
  }

  @override
  Future<String?> launchRoute() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details == null || !details.didNotificationLaunchApp) return null;
    final route = details.notificationResponse?.payload;
    return (route == null || route.isEmpty) ? null : route;
  }

  @override
  Future<void> schedule(PlannedAlert alert, {required bool exact}) {
    final channel = alert.channel;
    return _plugin.zonedSchedule(
      id: alert.id,
      scheduledDate: tz.TZDateTime.from(alert.at, tz.UTC),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channel.id,
          channel.label,
          importance: _importance(channel),
          priority: channel == NotificationChannel.prayer
              ? Priority.high
              : Priority.defaultPriority,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      title: alert.title,
      body: alert.body,
      payload: alert.route,
    );
  }

  @override
  Future<void> cancel(int id) => _plugin.cancel(id: id);

  @override
  Future<void> cancelAll() => _plugin.cancelAll();

  @override
  Future<List<int>> pendingIds() async => [
    for (final p in await _plugin.pendingNotificationRequests()) p.id,
  ];

  @override
  Future<bool> permissionGranted() async {
    if (Platform.isAndroid) {
      return await _android?.areNotificationsEnabled() ?? false;
    }
    final options = await _ios?.checkPermissions();
    return options?.isEnabled ?? false;
  }

  @override
  Future<bool> requestPermission() async {
    if (Platform.isAndroid) {
      return await _android?.requestNotificationsPermission() ?? false;
    }
    return await _ios?.requestPermissions(alert: true, sound: true) ?? false;
  }

  @override
  Future<bool> canScheduleExact() async {
    if (!Platform.isAndroid) return true;
    return await _android?.canScheduleExactNotifications() ?? false;
  }

  @override
  Future<bool> requestExactPermission() async {
    if (!Platform.isAndroid) return true;
    await _android?.requestExactAlarmsPermission();
    return canScheduleExact();
  }

  static Importance _importance(NotificationChannel channel) =>
      switch (channel) {
        NotificationChannel.prayer => Importance.high,
        NotificationChannel.adhkar => Importance.defaultImportance,
        NotificationChannel.reminders => Importance.low,
      };
}
