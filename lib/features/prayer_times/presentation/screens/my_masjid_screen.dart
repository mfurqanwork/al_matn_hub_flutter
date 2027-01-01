import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/settings_tile.dart';
import '../../domain/masjid_settings.dart';
import '../../domain/prayer_providers.dart';
import '../../domain/prayer_schedule.dart';
import '../widgets/prayer_day_view.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/app_icon.dart';

/// Settings › My masjid: the masjid you pray at and its congregation times.
class MyMasjidScreen extends ConsumerStatefulWidget {
  const MyMasjidScreen({super.key});

  @override
  ConsumerState<MyMasjidScreen> createState() => _MyMasjidScreenState();
}

class _MyMasjidScreenState extends ConsumerState<MyMasjidScreen> {
  TextEditingController? _name;

  @override
  void dispose() {
    _name?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = ref.watch(masjidSettingsProvider).value;
    final notifier = ref.read(masjidSettingsProvider.notifier);
    final today = ref.watch(todayPrayersProvider);
    if (settings != null) _name ??= TextEditingController(text: settings.name);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'My masjid',
          style: theme.textTheme.titleLarge?.copyWith(
            fontFamily: 'Amiri',
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: false,
        automaticallyImplyLeading: false,
        titleSpacing: 20,
        actions: [
          IconButton(
            tooltip: 'Close',
            icon: Icon(Icons.close, color: context.palette.ink, size: 24),
            onPressed: () => context.canPop()
                ? context.pop()
                : Navigator.of(context).maybePop(),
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
                const SizedBox(height: 16),
                _Group([
                  SettingsTile(
                    icon: AppIcons.mosque,
                    title: 'Show masjid times',
                    trailing: Switch.adaptive(
                      value: settings.enabled,
                      activeThumbColor: theme.colorScheme.primary,
                      onChanged: notifier.setEnabled,
                    ),
                  ),
                ]),
                const _SectionHeader('Masjid name'),
                TextField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  onChanged: notifier.setName,
                  decoration: InputDecoration(
                    hintText: 'e.g. Masjid Al-Noor',
                    hintStyle: TextStyle(color: Colors.grey.shade400),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: context.palette.fill,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                  ),
                ),
                const _SectionHeader('Congregation times'),
                _Group([
                  for (final prayer in MasjidSettings.prayers)
                    _RuleTile(
                      icon: prayer.icon,
                      title: prayer.label,
                      rule: settings.rules[prayer]!,
                      adhan: today?.times[prayer],
                      onTap: () => _editRule(
                        title: prayer.label,
                        rule: settings.rules[prayer]!,
                        adhan: today?.times[prayer],
                        offsets: true,
                        onChanged: (r) => notifier.setRule(prayer, r),
                      ),
                    ),
                  _RuleTile(
                    icon: AppIcons.mosque,
                    title: "Jumu'ah",
                    rule: settings.jumuah,
                    adhan: null,
                    onTap: () => _editRule(
                      title: "Jumu'ah",
                      rule: settings.jumuah,
                      adhan: today?.times[PrayerSlot.dhuhr],
                      offsets: false,
                      onChanged: notifier.setJumuah,
                    ),
                  ),
                ]),
                const SizedBox(height: 12),
                Text(
                  'On Fridays, Jumu\'ah replaces Dhuhr when its time is set.',
                  style: TextStyle(
                    fontSize: 13,
                    color: context.palette.mutedInk,
                  ),
                ),
              ],
            ),
    );
  }

  /// The sheet for one row: Off, minutes after the adhan (when [offsets]),
  /// or a fixed time.
  Future<void> _editRule({
    required String title,
    required MasjidRule rule,
    required DateTime? adhan,
    required bool offsets,
    required Future<void> Function(MasjidRule) onChanged,
  }) {
    final primary = Theme.of(context).colorScheme.primary;
    var current = rule;
    var minutes = rule is MasjidOffset ? rule.minutes : 15;
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: StatefulBuilder(
          builder: (sheetContext, setSheet) {
            Widget? check(bool on) =>
                on ? Icon(Icons.check_rounded, color: primary) : null;
            void choose(MasjidRule r) {
              setSheet(() => current = r);
              onChanged(r);
            }

            return ListView(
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
                ListTile(
                  title: const Text('Off'),
                  trailing: check(current is MasjidOff),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    onChanged(const MasjidOff());
                  },
                ),
                if (offsets) ...[
                  ListTile(
                    title: const Text('Minutes after adhan'),
                    trailing: check(current is MasjidOffset),
                    onTap: () => choose(MasjidOffset(minutes)),
                  ),
                  if (current is MasjidOffset)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          tooltip: 'Fewer minutes',
                          icon: const Icon(Icons.remove_rounded),
                          onPressed: minutes <= 0
                              ? null
                              : () {
                                  minutes -= 5;
                                  choose(MasjidOffset(minutes));
                                },
                        ),
                        SizedBox(
                          width: 88,
                          child: Text(
                            '$minutes min',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'More minutes',
                          icon: const Icon(Icons.add_rounded),
                          onPressed: minutes >= MasjidOffset.max
                              ? null
                              : () {
                                  minutes += 5;
                                  choose(MasjidOffset(minutes));
                                },
                        ),
                      ],
                    ),
                ],
                ListTile(
                  title: const Text('Fixed time'),
                  subtitle: current is MasjidFixed
                      ? Text(_ruleLabel(sheetContext, current))
                      : null,
                  trailing: check(current is MasjidFixed),
                  onTap: () async {
                    final start = switch (current) {
                      MasjidFixed(:final hour, :final minute) => TimeOfDay(
                        hour: hour,
                        minute: minute,
                      ),
                      _ when adhan != null => TimeOfDay.fromDateTime(adhan),
                      _ => const TimeOfDay(hour: 13, minute: 30),
                    };
                    final picked = await showTimePicker(
                      context: sheetContext,
                      initialTime: start,
                    );
                    if (picked == null || !sheetContext.mounted) return;
                    Navigator.of(sheetContext).pop();
                    onChanged(MasjidFixed(picked.hour, picked.minute));
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// "Off", "15 min after adhan" or "1:30 PM".
String _ruleLabel(BuildContext context, MasjidRule rule) => switch (rule) {
  MasjidOff() => 'Off',
  MasjidOffset(:final minutes) => '$minutes min after adhan',
  MasjidFixed(:final hour, :final minute) => TimeOfDay(
    hour: hour,
    minute: minute,
  ).format(context),
};

class _RuleTile extends StatelessWidget {
  const _RuleTile({
    required this.icon,
    required this.title,
    required this.rule,
    required this.adhan,
    required this.onTap,
  });

  final AppIcons icon;
  final String title;
  final MasjidRule rule;

  /// Today's adhan, to warn about a fixed time before it.
  final DateTime? adhan;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final adhan = this.adhan;
    final early =
        rule is MasjidFixed &&
        adhan != null &&
        (rule as MasjidFixed).hour * 60 + (rule as MasjidFixed).minute <
            adhan.hour * 60 + adhan.minute;
    return SettingsTile(
      icon: icon,
      title: title,
      value: _ruleLabel(context, rule),
      warning: early ? "Before today's adhan" : null,
      onTap: onTap,
    );
  }
}

/// Rows in one white card, divided like Settings.
class _Group extends StatelessWidget {
  const _Group(this.children);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 56, endIndent: 16),
            children[i],
          ],
        ],
      ),
    );
  }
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
