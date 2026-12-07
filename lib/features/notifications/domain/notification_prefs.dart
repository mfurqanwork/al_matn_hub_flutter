import 'notification_types.dart';

/// The user's notification switches. Nothing fires while [allowed] is off.
class NotificationPrefs {
  const NotificationPrefs({
    required this.allowed,
    required this.exactTiming,
    required this.enabled,
  });

  static const defaults = NotificationPrefs(
    allowed: false,
    exactTiming: false,
    enabled: {},
  );

  final bool allowed;
  final bool exactTiming;

  /// Per-kind switches the user has touched; others use their default.
  final Map<NotificationKind, bool> enabled;

  /// The switch as shown, ignoring [allowed].
  bool switchOn(NotificationKind kind) =>
      enabled[kind] ?? typeDefFor(kind).defaultOn;

  bool isOn(NotificationKind kind) => allowed && switchOn(kind);

  bool get anyOn => NotificationKind.values.any(isOn);

  NotificationPrefs copyWith({
    bool? allowed,
    bool? exactTiming,
    Map<NotificationKind, bool>? enabled,
  }) => NotificationPrefs(
    allowed: allowed ?? this.allowed,
    exactTiming: exactTiming ?? this.exactTiming,
    enabled: enabled ?? this.enabled,
  );
}
