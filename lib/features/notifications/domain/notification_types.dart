/// The kinds of notification the app can send, and how each appears in
/// Settings. Adding a kind here (and teaching the planner to place it) is all
/// a new feature needs: the Settings switch comes with it.
library;

/// Android notification channels. [id] is the platform channel id.
enum NotificationChannel {
  prayer('prayer_alerts', 'Prayer alerts'),
  adhkar('adhkar_reminders', 'Adhkar reminders'),
  reminders('reminders', 'Reminders');

  const NotificationChannel(this.id, this.label);

  final String id;
  final String label;
}

enum NotificationKind {
  fajr,
  dhuhr,
  asr,
  maghrib,
  isha,
  morningAdhkar,
  eveningAdhkar,

  /// Before the masjid's time for each prayer (Jumu'ah's on a Friday).
  fajrMasjid,
  dhuhrMasjid,
  asrMasjid,
  maghribMasjid,
  ishaMasjid,

  /// In the evening, while today's daily minimum isn't done.
  habitReminder,
}

/// How one [NotificationKind] is listed in Settings. Icons are chosen by the
/// Settings widget so this file stays free of Flutter.
class NotificationTypeDef {
  const NotificationTypeDef({
    required this.kind,
    required this.group,
    required this.title,
    required this.subtitle,
    required this.channel,
    this.defaultOn = true,
  });

  final NotificationKind kind;

  /// The sub-heading it sits under: the prayer's name (its adhan and
  /// masjid alerts together), 'Adhkar' or 'Reminders'.
  final String group;
  final String title;
  final String subtitle;
  final bool defaultOn;
  final NotificationChannel channel;
}

const _adhkarGroup = 'Adhkar';
const _remindersGroup = 'Reminders';
const _adhan = 'Adhan';
const _atPrayerTime = 'At prayer time';
const _beforeMasjid = 'Masjid';
const _beforeMasjidSubtitle = 'Before the masjid time';

/// Every type, in the order of the Settings rows: under each prayer's name
/// its adhan alert, then its masjid alert (shown only while it has a masjid
/// time); then adhkar and reminders.
const List<NotificationTypeDef> notificationTypes = [
  NotificationTypeDef(
    kind: NotificationKind.fajr,
    group: 'Fajr',
    title: _adhan,
    subtitle: _atPrayerTime,
    channel: NotificationChannel.prayer,
  ),
  NotificationTypeDef(
    kind: NotificationKind.fajrMasjid,
    group: 'Fajr',
    title: _beforeMasjid,
    subtitle: _beforeMasjidSubtitle,
    channel: NotificationChannel.prayer,
    defaultOn: false,
  ),
  NotificationTypeDef(
    kind: NotificationKind.dhuhr,
    group: 'Dhuhr',
    title: _adhan,
    subtitle: _atPrayerTime,
    channel: NotificationChannel.prayer,
  ),
  NotificationTypeDef(
    kind: NotificationKind.dhuhrMasjid,
    group: 'Dhuhr',
    title: _beforeMasjid,
    subtitle: _beforeMasjidSubtitle,
    channel: NotificationChannel.prayer,
    defaultOn: false,
  ),
  NotificationTypeDef(
    kind: NotificationKind.asr,
    group: 'Asr',
    title: _adhan,
    subtitle: _atPrayerTime,
    channel: NotificationChannel.prayer,
  ),
  NotificationTypeDef(
    kind: NotificationKind.asrMasjid,
    group: 'Asr',
    title: _beforeMasjid,
    subtitle: _beforeMasjidSubtitle,
    channel: NotificationChannel.prayer,
    defaultOn: false,
  ),
  NotificationTypeDef(
    kind: NotificationKind.maghrib,
    group: 'Maghrib',
    title: _adhan,
    subtitle: _atPrayerTime,
    channel: NotificationChannel.prayer,
  ),
  NotificationTypeDef(
    kind: NotificationKind.maghribMasjid,
    group: 'Maghrib',
    title: _beforeMasjid,
    subtitle: _beforeMasjidSubtitle,
    channel: NotificationChannel.prayer,
    defaultOn: false,
  ),
  NotificationTypeDef(
    kind: NotificationKind.isha,
    group: 'Isha',
    title: _adhan,
    subtitle: _atPrayerTime,
    channel: NotificationChannel.prayer,
  ),
  NotificationTypeDef(
    kind: NotificationKind.ishaMasjid,
    group: 'Isha',
    title: _beforeMasjid,
    subtitle: _beforeMasjidSubtitle,
    channel: NotificationChannel.prayer,
    defaultOn: false,
  ),
  NotificationTypeDef(
    kind: NotificationKind.morningAdhkar,
    group: _adhkarGroup,
    title: 'Morning adhkar',
    subtitle: '20 min after Fajr',
    channel: NotificationChannel.adhkar,
  ),
  NotificationTypeDef(
    kind: NotificationKind.eveningAdhkar,
    group: _adhkarGroup,
    title: 'Evening adhkar',
    subtitle: '20 min after Asr',
    channel: NotificationChannel.adhkar,
  ),
  NotificationTypeDef(
    kind: NotificationKind.habitReminder,
    group: _remindersGroup,
    title: 'Daily minimum',
    subtitle: "If today's minimum isn't done",
    channel: NotificationChannel.reminders,
    defaultOn: false,
  ),
];

NotificationTypeDef typeDefFor(NotificationKind kind) =>
    notificationTypes.firstWhere((t) => t.kind == kind);

/// One notification to have pending on the phone.
class PlannedAlert {
  const PlannedAlert({
    required this.id,
    required this.channel,
    required this.at,
    required this.title,
    required this.body,
    required this.route,
  });

  final int id;
  final NotificationChannel channel;

  /// When it fires, in UTC.
  final DateTime at;
  final String title;
  final String body;

  /// The go_router location a tap opens.
  final String route;

  @override
  String toString() => 'PlannedAlert($id, $title @ $at)';
}
