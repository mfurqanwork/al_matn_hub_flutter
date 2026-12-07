import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/settings_tile.dart';
import '../../../notifications/data/notification_gateway.dart';
import '../../../notifications/domain/notification_prefs_notifier.dart';
import '../../../notifications/domain/notification_types.dart';
import '../../../prayer_times/domain/prayer_settings.dart';

/// The rows of Settings › Notifications: the main switch, exact timing, and
/// one switch per [notificationTypes] entry under its group's sub-heading.
/// Changing any of them reschedules through the sync listener.
class NotificationSettingsSection extends ConsumerWidget {
  const NotificationSettingsSection({super.key});

  static const refusedMessage =
      "Notifications are off for Al-Matn Hub. You can allow them in your phone's settings.";

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(notificationPrefsProvider).value;
    if (prefs == null) return const SizedBox.shrink();
    final hasCity = ref.watch(
      prayerSettingsProvider.select((s) => s.value?.location != null),
    );
    final granted = ref.watch(notificationPermissionProvider).value ?? true;
    final notifier = ref.read(notificationPrefsProvider.notifier);

    final rows = <Widget>[
      _SwitchTile(
        icon: Icons.notifications_active_rounded,
        title: 'Allow notifications',
        value: prefs.allowed && !granted ? 'Blocked in system settings' : null,
        on: prefs.allowed,
        onChanged: (on) => _setAllowed(context, ref, on),
      ),
      const SizedBox(height: 8),
      _SwitchTile(
        icon: Icons.alarm_rounded,
        title: 'Exact timing',
        value: 'Alerts arrive on the minute',
        on: prefs.exactTiming,
        onChanged: prefs.allowed ? (on) => _setExact(ref, on) : null,
      ),
      if (!hasCity) ...[
        const SizedBox(height: 8),
        SettingsTile(
          icon: Icons.location_off_rounded,
          title: 'Set your city to get prayer and adhkar alerts',
          onTap: () => context.push('/settings/city'),
        ),
      ],
    ];

    String? group;
    for (final type in notificationTypes) {
      if (type.group != group) {
        group = type.group;
        rows.add(_SubHeader(group));
      } else {
        rows.add(const SizedBox(height: 8));
      }
      rows.add(
        _SwitchTile(
          icon: _iconFor(type.kind),
          title: type.title,
          value: type.subtitle,
          on: prefs.switchOn(type.kind),
          onChanged: prefs.allowed
              ? (on) => notifier.setEnabled(type.kind, on)
              : null,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }

  Future<void> _setAllowed(BuildContext context, WidgetRef ref, bool on) async {
    final notifier = ref.read(notificationPrefsProvider.notifier);
    if (!on) return notifier.setAllowed(false);
    final gateway = ref.read(notificationGatewayProvider);
    final granted =
        await gateway.permissionGranted() || await gateway.requestPermission();
    ref.invalidate(notificationPermissionProvider);
    await notifier.setAllowed(granted);
    if (!granted && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text(refusedMessage)));
    }
  }

  Future<void> _setExact(WidgetRef ref, bool on) async {
    final notifier = ref.read(notificationPrefsProvider.notifier);
    if (!on) return notifier.setExactTiming(false);
    final gateway = ref.read(notificationGatewayProvider);
    final allowed =
        await gateway.canScheduleExact() ||
        await gateway.requestExactPermission();
    await notifier.setExactTiming(allowed);
  }

  static IconData _iconFor(NotificationKind kind) => switch (kind) {
    NotificationKind.morningAdhkar => Icons.wb_sunny_rounded,
    NotificationKind.eveningAdhkar => Icons.nights_stay_rounded,
    _ => Icons.mosque_rounded,
  };
}

/// A [SettingsTile] with a switch; the whole row toggles it. Greyed out and
/// inert when [onChanged] is null.
class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.icon,
    required this.title,
    required this.on,
    required this.onChanged,
    this.value,
  });

  final IconData icon;
  final String title;
  final String? value;
  final bool on;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final change = onChanged;
    final tile = SettingsTile(
      icon: icon,
      title: title,
      value: value,
      onTap: change == null ? null : () => change(!on),
      trailing: Switch.adaptive(
        value: on,
        activeThumbColor: Theme.of(context).colorScheme.primary,
        onChanged: change,
      ),
    );
    return change == null ? Opacity(opacity: 0.4, child: tile) : tile;
  }
}

/// 'Prayer alerts' / 'Adhkar': smaller than a section header.
class _SubHeader extends StatelessWidget {
  const _SubHeader(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Colors.grey.shade600,
        ),
      ),
    );
  }
}
