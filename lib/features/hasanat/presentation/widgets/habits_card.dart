import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../data/habit_providers.dart';
import '../../data/reward_providers.dart';
import '../../data/hasanat_providers.dart';
import '../../domain/habit_goals.dart';
import '../../domain/habit_streak.dart';
import '../../domain/hasanat_format.dart';
import 'goal_ring.dart';

/// The top of the Today tab: the ring, the streak, today's minimum and
/// this week's row.
class HabitsCard extends ConsumerWidget {
  const HabitsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(habitStatusProvider);
    if (status == null) return const SizedBox.shrink();
    final held = ref.watch(rewardsProvider).held;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final todayIndex =
        DateTime.parse(ref.watch(currentDayProvider)).weekday - 1;
    return Card(
      key: const ValueKey('habits-card'),
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                GoalRing(value: status.hasanat, goal: status.ringGoal),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          SvgPicture.asset(
                            'assets/icons/hasanat.svg',
                            width: 18,
                            height: 18,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              _streakText(status),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        status.freezeReady ? 'Freeze ready' : 'Freeze used',
                        style: muted,
                      ),
                      if (held > 0) Text('$held extra available', style: muted),
                      const SizedBox(height: 6),
                      Text(
                        '${groupThousands(status.hasanat)} / '
                        '${groupThousands(status.ringGoal)}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (status.today.isEmpty)
              Text('No daily minimum is set.', style: muted)
            else
              for (final p in status.today) _ItemRow(p),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var i = 0; i < 7; i++)
                  _Day(i, status.week[i], today: i == todayIndex),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

String _streakText(HabitStatus s) => s.streak > 0
    ? '${s.streak}-day streak'
    : s.broke
    ? 'Start again today'
    : 'Start your streak today';

String _itemLabel(ItemProgress p) => switch (p.item) {
  HabitItem.quranPages =>
    'Quran · ${p.done} / ${p.target} ${p.target == 1 ? 'page' : 'pages'}',
  HabitItem.dailyAdhkar => 'Morning or evening adhkar',
  HabitItem.afterPrayers => 'After-prayer adhkar · ${p.done} / ${p.target}',
  HabitItem.hadith => 'Hadith · ${p.done} / ${p.target}',
};

class _ItemRow extends StatelessWidget {
  const _ItemRow(this.p);

  final ItemProgress p;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final done = p.done >= p.target;
    return Padding(
      key: ValueKey('habit-item-${p.item.name}'),
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 24,
            child: Text(
              done ? '✓' : '○',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: done
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(child: Text(_itemLabel(p))),
        ],
      ),
    );
  }
}

const _letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

class _Day extends StatelessWidget {
  const _Day(this.index, this.mark, {required this.today});

  final int index;
  final DayMark mark;
  final bool today;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final symbol = switch (mark) {
      DayMark.met => '●',
      DayMark.frozen => '❄',
      DayMark.partial => '◐',
      DayMark.missed => '○',
      DayMark.today => '',
      DayMark.neutral || DayMark.future => '·',
    };
    return Column(
      key: ValueKey('habit-day-$index'),
      children: [
        Text(
          _letters[index],
          style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 4),
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: today ? Border.all(color: scheme.primary, width: 2) : null,
          ),
          child: Text(
            symbol,
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              fontSize: 14,
              color: mark == DayMark.frozen ? scheme.secondary : scheme.primary,
            ),
          ),
        ),
      ],
    );
  }
}
