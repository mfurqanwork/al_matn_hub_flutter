import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/theme_mode_provider.dart';
import '../../../../core/widgets/settings_tile.dart';
import '../../../hasanat/data/habit_providers.dart';
import '../../../hasanat/presentation/widgets/reward_settings.dart';
import '../../../hasanat/presentation/screens/habit_goals_screen.dart';
import '../../../hasanat/presentation/widgets/hasanat_note_switch_tile.dart';
import '../../../prayer_times/domain/hijri_date.dart';
import '../../../prayer_times/domain/location_sync.dart';
import '../../../prayer_times/domain/masjid_settings.dart';
import '../../../prayer_times/domain/prayer_method.dart';
import '../../../prayer_times/domain/prayer_providers.dart';
import '../../../prayer_times/domain/prayer_settings.dart';
import '../../../updates/presentation/update_tile.dart';
import '../../counter_haptics.dart';
import 'privacy_screen.dart';
import '../widgets/notification_settings_section.dart';
import '../../../../core/theme/app_palette.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final haptics = ref.watch(counterHapticsProvider);
    final setHaptics = ref.read(counterHapticsProvider.notifier).set;
    final theme = Theme.of(context);
    final settings = ref.watch(prayerSettingsProvider).value;
    final notifier = ref.read(prayerSettingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/icons/logo.png', width: 28, height: 28),
            const SizedBox(width: 8),
            Text(
              'Settings',
              style: theme.textTheme.titleLarge?.copyWith(
                fontFamily: 'Amiri',
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        centerTitle: false,
        automaticallyImplyLeading: false,
        titleSpacing: 20,
        actions: [
          IconButton(
            icon: Icon(Icons.close, color: context.palette.ink, size: 24),
            onPressed: () => context.pop(),
          ),
          const SizedBox(width: 8),
        ],
        backgroundColor: context.palette.card,
        foregroundColor: context.palette.ink,
        elevation: 0,
      ),
      body: settings == null
          ? Center(
              child: CircularProgressIndicator(
                color: theme.colorScheme.primary,
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              children: [
                const _SectionHeader('Prayer times'),
                Card(
                  clipBehavior: Clip.antiAlias,
                  elevation: 0,
                  margin: EdgeInsets.zero,
                  child: Column(
                    children: [
                      _AutoDetectTile(on: settings.autoDetect),
                      const Divider(height: 1, indent: 48, endIndent: 16),
                      SettingsTile(
                        icon: Icons.location_city_rounded,
                        title: 'Choose city',
                        value: settings.location?.label ?? 'Not set',
                        onTap: () => context.push('/settings/city'),
                      ),
                      const Divider(height: 1, indent: 48, endIndent: 16),
                      SettingsTile(
                        icon: Icons.calculate_outlined,
                        title: 'Calculation method',
                        value: _withRecommended(
                          settings.method.label,
                          settings.methodIsRecommended,
                        ),
                        onTap: () => _pickOption<PrayerMethod>(
                          context,
                          title: 'Calculation method',
                          recommendedLabel: _recommendedLabel(
                            settings,
                            recommendedMethodFor(
                              settings.location?.countryCode ?? '',
                            ).label,
                          ),
                          options: PrayerMethod.values,
                          labelOf: (m) => m.label,
                          selected: settings.methodOverride,
                          onSelected: notifier.setMethod,
                        ),
                      ),
                      const Divider(height: 1, indent: 48, endIndent: 16),
                      SettingsTile(
                        icon: Icons.wb_sunny_outlined,
                        title: 'Asr method',
                        value: _withRecommended(
                          settings.asr.label,
                          settings.asrIsRecommended,
                        ),
                        onTap: () => _pickOption<AsrMadhab>(
                          context,
                          title: 'Asr method',
                          recommendedLabel: _recommendedLabel(
                            settings,
                            recommendedAsrFor(
                              settings.location?.countryCode ?? '',
                            ).label,
                          ),
                          options: AsrMadhab.values,
                          labelOf: (a) => a.label,
                          selected: settings.asrOverride,
                          onSelected: notifier.setAsr,
                        ),
                      ),
                      const Divider(height: 1, indent: 48, endIndent: 16),
                      SettingsTile(
                        icon: Icons.calendar_today_rounded,
                        title: 'Hijri date',
                        value: _hijriValue(
                          ref.watch(cityDateProvider) ??
                              ref.watch(deviceDateProvider),
                          settings.hijriAdjustment,
                        ),
                        onTap: () => _pickOption<int>(
                          context,
                          title: 'Hijri date',
                          recommendedLabel: 'As calculated (Umm al-Qura)',
                          options: const [-2, -1, 1, 2],
                          labelOf: _adjustmentLabel,
                          selected: settings.hijriAdjustment == 0
                              ? null
                              : settings.hijriAdjustment,
                          onSelected: (days) =>
                              notifier.setHijriAdjustment(days ?? 0),
                        ),
                      ),
                      const Divider(height: 1, indent: 48, endIndent: 16),
                      SettingsTile(
                        icon: Icons.mosque_rounded,
                        title: 'My masjid',
                        value: _masjidValue(
                          ref.watch(masjidSettingsProvider).value,
                        ),
                        onTap: () => context.push('/settings/masjid'),
                      ),
                    ],
                  ),
                ),
                const _SectionHeader('Notifications'),
                const NotificationSettingsSection(),
                const _SectionHeader('Hasanat'),
                SettingsTile(
                  icon: Icons.flag_rounded,
                  title: 'Daily goal',
                  value: switch (ref.watch(habitGoalsProvider).value) {
                    final goals? => habitGoalsSummary(goals),
                    null => null,
                  },
                  onTap: () => context.push('/settings/habits'),
                ),
                const SizedBox(height: 8),
                const HasanatNoteSwitchTile(),
                const RewardSettings(),
                const _SectionHeader('Duas'),
                SettingsTile(
                  icon: Icons.vibration_rounded,
                  title: 'Counter haptics',
                  value: 'Vibrate when a dua counter tap counts',
                  onTap: () => setHaptics(!haptics),
                  trailing: Switch.adaptive(
                    value: haptics,
                    onChanged: setHaptics,
                  ),
                ),
                const _SectionHeader('Appearance'),
                const _ThemeTile(),
                const _SectionHeader('App'),
                SettingsTile(
                  icon: Icons.privacy_tip_outlined,
                  title: 'Privacy & data',
                  value: 'Privacy policy, saved location and support',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const PrivacyScreen(),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const UpdateTile(),
                const SizedBox(height: 8),
                SettingsTile(
                  icon: Icons.article_outlined,
                  title: 'Open-source licences',
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: 'Al-Matn Hub',
                  ),
                ),
                const _SectionHeader('About'),
                const SettingsTile(
                  icon: Icons.info_outline_rounded,
                  title: 'City data © GeoNames (CC BY 4.0)',
                ),
                const SizedBox(height: 8),
                const SettingsTile(
                  icon: Icons.menu_book_rounded,
                  title:
                      'Duas: Hisnul Muslim, al-Qahtani · text via hisnmuslim.com',
                ),
              ],
            ),
    );
  }
}

/// The auto-detect switch. While GPS is working it shows a spinner instead,
/// so a second tap can't start another lookup.
class _AutoDetectTile extends ConsumerStatefulWidget {
  const _AutoDetectTile({required this.on});

  final bool on;

  @override
  ConsumerState<_AutoDetectTile> createState() => _AutoDetectTileState();
}

class _AutoDetectTileState extends ConsumerState<_AutoDetectTile> {
  bool _locating = false;

  Future<void> _turnOn() async {
    setState(() => _locating = true);
    try {
      final outcome = await ref
          .read(locationSyncProvider)
          .sync(userInitiated: true);
      if (!mounted) return;
      _showMessage(context, syncMessage(outcome, userInitiated: true));
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return SettingsTile(
      icon: Icons.my_location_rounded,
      title: 'Detect my location automatically',
      value:
          'Save approximate location for prayer times when you open or return to the app.',
      trailing: _locating
          ? SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: primary,
              ),
            )
          : Switch.adaptive(
              value: widget.on,
              activeThumbColor: primary,
              onChanged: (on) => on
                  ? _turnOn()
                  : ref
                        .read(prayerSettingsProvider.notifier)
                        .setAutoDetect(false),
            ),
    );
  }
}

String _withRecommended(String label, bool recommended) =>
    recommended ? '$label (recommended)' : label;

/// The phone's own date, when no city is set to take a date from.
/// Watches only the date, so the clock's ticks don't rebuild Settings.
/// `26 Jumada al-Akhirah 1448`, then `· adjusted −1 day` when adjusted.
String _hijriValue(DateTime date, int adjustment) {
  final label = hijriFor(date, adjustment: adjustment).label;
  if (adjustment == 0) return label;
  final sign = adjustment < 0 ? '−' : '+';
  final days = adjustment.abs() == 1 ? 'day' : 'days';
  return '$label · adjusted $sign${adjustment.abs()} $days';
}

/// "2 days earlier", "1 day later".
String _adjustmentLabel(int days) {
  final n = days.abs();
  return '$n ${n == 1 ? 'day' : 'days'} ${days < 0 ? 'earlier' : 'later'}';
}

String _recommendedLabel(PrayerSettings settings, String label) {
  final country = settings.location?.countryName;
  return country == null
      ? 'Recommended ($label)'
      : 'Recommended for $country ($label)';
}

void _showMessage(BuildContext context, String? message) {
  if (message == null) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Bottom sheet listing "Recommended for (country)" then every option.
/// Picking the first clears the override (null).
Future<void> _pickOption<T>(
  BuildContext context, {
  required String title,
  required String recommendedLabel,
  required List<T> options,
  required String Function(T) labelOf,
  required T? selected,
  required Future<void> Function(T?) onSelected,
}) {
  final primary = Theme.of(context).colorScheme.primary;
  Widget tile(
    BuildContext sheetContext,
    String label,
    bool isSelected,
    T? value,
  ) => ListTile(
    title: Text(label),
    trailing: isSelected ? Icon(Icons.check_rounded, color: primary) : null,
    onTap: () {
      Navigator.of(sheetContext).pop();
      onSelected(value);
    },
  );
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.7,
        ),
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: context.palette.ink,
                ),
              ),
            ),
            tile(sheetContext, recommendedLabel, selected == null, null),
            for (final o in options)
              tile(sheetContext, labelOf(o), o == selected, o),
          ],
        ),
      ),
    ),
  );
}

/// "Off", or the masjid's name ("On" without one).
String _masjidValue(MasjidSettings? s) {
  if (s == null || !s.enabled) return 'Off';
  return s.name.isEmpty ? 'On' : s.name;
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: context.palette.ink.withValues(alpha: 0.8),
        ),
      ),
    );
  }
}

/// Settings › Appearance › Theme: System, Light or Dark, from a sheet.
class _ThemeTile extends ConsumerWidget {
  const _ThemeTile();

  static const _labels = {
    ThemeMode.system: 'System',
    ThemeMode.light: 'Light',
    ThemeMode.dark: 'Dark',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    return SettingsTile(
      icon: Icons.dark_mode_rounded,
      title: 'Theme',
      value: _labels[mode],
      onTap: () => showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        showDragHandle: true,
        builder: (sheetContext) {
          final primary = Theme.of(sheetContext).colorScheme.primary;
          return SafeArea(
            child: ListView(
              shrinkWrap: true,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Text(
                    'Theme',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                for (final entry in _labels.entries)
                  ListTile(
                    title: Text(entry.value),
                    trailing: entry.key == mode
                        ? Icon(Icons.check_rounded, color: primary)
                        : null,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      ref.read(themeModeProvider.notifier).set(entry.key);
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
