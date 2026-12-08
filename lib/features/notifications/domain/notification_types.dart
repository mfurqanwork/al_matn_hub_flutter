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

  /// The sub-heading it sits under: 'Prayer alerts', 'Adhkar' or
  /// 'Reminders'.
  final String group;
  final String title;
  final String subtitle;
  final bool defaultOn;
  final NotificationChannel channel;
}

const _prayerGroup = 'Prayer alerts';
const _adhkarGroup = 'Adhkar';
const _remindersGroup = 'Reminders';
const _beforeMasjid = 'Before masjid';
const _beforeMasjidSubtitle = 'Before the masjid time';

/// Every type, in the order of the Settings rows: each prayer followed by
/// its masjid alert (shown only while it has a masjid time), then adhkar.
const List<NotificationTypeDef> notificationTypes = [
  NotificationTypeDef(
    kind: NotificationKind.fajr,
    group: _prayerGroup,
    title: 'Fajr',
    subtitle: 'At prayer time',
    channel: NotificationChannel.prayer,
  ),
  NotificationTypeDef(
    kind: NotificationKind.fajrMasjid,
    group: _prayerGroup,
    title: _beforeMasjid,
    subtitle: _beforeMasjidSubtitle,
    channel: NotificationChannel.prayer,
    defaultOn: false,
  ),
  NotificationTypeDef(
    kind: NotificationKind.dhuhr,
    group: _prayerGroup,
    title: 'Dhuhr',
    subtitle: 'At prayer time',
    channel: NotificationChannel.prayer,
  ),
  NotificationTypeDef(
    kind: NotificationKind.dhuhrMasjid,
    group: _prayerGroup,
    title: _beforeMasjid,
    subtitle: _beforeMasjidSubtitle,
    channel: NotificationChannel.prayer,
    defaultOn: false,
  ),
  NotificationTypeDef(
    kind: NotificationKind.asr,
    group: _prayerGroup,
    title: 'Asr',
    subtitle: 'At prayer time',
    channel: NotificationChannel.prayer,
  ),
  NotificationTypeDef(
    kind: NotificationKind.asrMasjid,
    group: _prayerGroup,
    title: _beforeMasjid,
    subtitle: _beforeMasjidSubtitle,
    channel: NotificationChannel.prayer,
    defaultOn: false,
  ),
  NotificationTypeDef(
    kind: NotificationKind.maghrib,
    group: _prayerGroup,
    title: 'Maghrib',
    subtitle: 'At prayer time',
    channel: NotificationChannel.prayer,
  ),
  NotificationTypeDef(
    kind: NotificationKind.maghribMasjid,
    group: _prayerGroup,
    title: _beforeMasjid,
    subtitle: _beforeMasjidSubtitle,
    channel: NotificationChannel.prayer,
    defaultOn: false,
  ),
  NotificationTypeDef(
    kind: NotificationKind.isha,
    group: _prayerGroup,
    title: 'Isha',
    subtitle: 'At prayer time',
    channel: NotificationChannel.prayer,
  ),
  NotificationTypeDef(
    kind: NotificationKind.ishaMasjid,
    group: _prayerGroup,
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
