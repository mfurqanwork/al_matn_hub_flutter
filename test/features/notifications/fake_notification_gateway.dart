import 'package:al_matn_hub_flutter/features/notifications/data/notification_gateway.dart';
import 'package:al_matn_hub_flutter/features/notifications/domain/notification_types.dart';

/// In-memory [NotificationGateway] for tests.
class FakeNotificationGateway implements NotificationGateway {
  FakeNotificationGateway({
    this.granted = true,
    this.grantOnRequest = true,
    this.exactAllowed = false,
    this.grantExactOnRequest = false,
    this.launch,
    this.failInit = false,
  });

  /// Makes [init] throw, as a broken plugin would.
  final bool failInit;

  final Map<int, PlannedAlert> pending = {};
  final Map<int, bool> exactUsed = {};

  /// Ids the plugin still lists but whose alarms the system dropped (a
  /// force-stop, or the exact-alarm permission revoked).
  final Set<int> dropped = {};

  /// Ids whose scheduling throws, like a time that has just passed.
  final Set<int> failOn = {};
  bool granted;
  bool grantOnRequest;
  bool exactAllowed;
  bool grantExactOnRequest;
  String? launch;
  void Function(String route)? onTap;

  int scheduleCalls = 0;
  int cancelCalls = 0;
  int permissionRequests = 0;
  int exactRequests = 0;

  @override
  Future<void> init({required void Function(String route) onTap}) async {
    if (failInit) throw StateError('plugin failed to start');
    this.onTap = onTap;
  }

  @override
  Future<String?> launchRoute() async => launch;

  @override
  Future<void> schedule(PlannedAlert alert, {required bool exact}) async {
    scheduleCalls++;
    if (failOn.contains(alert.id)) {
      throw ArgumentError.value(alert.at, 'at', 'Must be a date in the future');
    }
    dropped.remove(alert.id);
    pending[alert.id] = alert;
    exactUsed[alert.id] = exact;
  }

  @override
  Future<void> cancel(int id) async {
    cancelCalls++;
    pending.remove(id);
  }

  @override
  Future<void> cancelAll() async => pending.clear();

  @override
  Future<List<int>> pendingIds() async => pending.keys.toList();

  @override
  Future<bool> permissionGranted() async => granted;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    granted = grantOnRequest;
    return granted;
  }

  @override
  Future<bool> canScheduleExact() async => exactAllowed;

  @override
  Future<bool> requestExactPermission() async {
    exactRequests++;
    exactAllowed = grantExactOnRequest;
    return exactAllowed;
  }
}
