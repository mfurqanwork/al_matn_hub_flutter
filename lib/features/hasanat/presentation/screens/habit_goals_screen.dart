import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/settings_tile.dart';
import '../../data/habit_providers.dart';
import '../../domain/habit_goals.dart';
import '../../domain/hasanat_format.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/app_icon.dart';

/// Settings › Daily goal: the minimum that keeps the streak, and the ring.
class HabitGoalsScreen extends ConsumerWidget {
  const HabitGoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final goals = ref.watch(habitGoalsProvider).value;
    final notifier = ref.read(habitGoalsProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Daily goal',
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
      body: goals == null
          ? Center(
              child: CircularProgressIndicator(
                color: theme.colorScheme.primary,
              ),
            )
          : _Body(goals: goals, set: notifier.set),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.goals, required this.set});

  final HabitGoals goals;
  final Future<void> Function(HabitGoals) set;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final itemsOn = [
      goals.quranPages > 0,
      goals.dailyAdhkar,
      goals.afterPrayers > 0,
      goals.hadith > 0,
    ].where((on) => on).length;
    final last = itemsOn <= 1;
    final hint = TextStyle(fontSize: 13, color: context.palette.mutedInk);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      children: [
        const _SectionHeader('Daily minimum'),
        Text('Do every item on a day to keep your streak going.', style: hint),
        const SizedBox(height: 12),
        _Group([
          SettingsTile(
            key: const ValueKey('goal-quranPages'),
            icon: AppIcons.quran,
            title: 'Quran pages',
            trailing: _Stepper(
              value: goals.quranPages,
              max: HabitGoals.maxCount,
              floor: last && goals.quranPages > 0 ? 1 : 0,
              onChanged: (v) => set(goals.copyWith(quranPages: v)),
            ),
          ),
          SettingsTile(
            key: const ValueKey('goal-dailyAdhkar'),
            icon: AppIcons.sunrise,
            title: 'Morning or evening adhkar',
            trailing: Switch.adaptive(
              value: goals.dailyAdhkar,
              activeThumbColor: theme.colorScheme.primary,
              onChanged: last && goals.dailyAdhkar
                  ? null
                  : (v) => set(goals.copyWith(dailyAdhkar: v)),
            ),
          ),
          SettingsTile(
            key: const ValueKey('goal-afterPrayers'),
            icon: AppIcons.mosque,
            title: 'After-prayer adhkar',
            value: 'Prayers',
            trailing: _Stepper(
              value: goals.afterPrayers,
              max: 5,
              floor: last && goals.afterPrayers > 0 ? 1 : 0,
              onChanged: (v) => set(goals.copyWith(afterPrayers: v)),
            ),
          ),
          SettingsTile(
            key: const ValueKey('goal-hadith'),
            icon: AppIcons.hadith,
            title: 'Hadith',
            trailing: _Stepper(
              value: goals.hadith,
              max: HabitGoals.maxCount,
              floor: last && goals.hadith > 0 ? 1 : 0,
              onChanged: (v) => set(goals.copyWith(hadith: v)),
            ),
          ),
        ]),
        if (last) ...[
          const SizedBox(height: 12),
          Text('Keep at least one', style: hint),
        ],
        const _SectionHeader('Hasanat ring'),
        _Group([
          SettingsTile(
            icon: AppIcons.ring,
            title: 'Ring goal',
            value: groupThousands(goals.ringGoal),
            onTap: () => _pickRing(context),
          ),
        ]),
        const SizedBox(height: 12),
        Text(
          "The ring fills with today's hasanat. It can pass full.",
          style: hint,
        ),
      ],
    );
  }

  Future<void> _pickRing(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                'Ring goal',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: context.palette.ink,
                ),
              ),
            ),
            for (final choice in HabitGoals.ringChoices)
              if (choice != goals.ringGoal)
                ListTile(
                  title: Text(groupThousands(choice)),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    set(goals.copyWith(ringGoal: choice));
                  },
                )
              else
                ListTile(
                  title: Text(groupThousands(choice)),
                  trailing: Icon(Icons.check_rounded, color: primary),
                  onTap: () => Navigator.of(sheetContext).pop(),
                ),
          ],
        ),
      ),
    );
  }
}

/// − value + with tooltips "Fewer" and "More".
class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.value,
    required this.max,
    required this.floor,
    required this.onChanged,
  });

  final int value;
  final int max;
  final int floor;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Fewer',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.remove_rounded),
          onPressed: value <= floor ? null : () => onChanged(value - 1),
        ),
        SizedBox(
          width: 28,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
        IconButton(
          tooltip: 'More',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.add_rounded),
          onPressed: value >= max ? null : () => onChanged(value + 1),
        ),
      ],
    );
  }
}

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

/// The Settings row's value, like "1 page · adhkar · 10,000".
String habitGoalsSummary(HabitGoals g) => [
  if (g.quranPages > 0)
    '${g.quranPages} ${g.quranPages == 1 ? 'page' : 'pages'}',
  if (g.dailyAdhkar) 'adhkar',
  if (g.afterPrayers > 0) '${g.afterPrayers} after-prayer',
  if (g.hadith > 0) '${g.hadith} hadith',
  groupThousands(g.ringGoal),
].join(' · ');
