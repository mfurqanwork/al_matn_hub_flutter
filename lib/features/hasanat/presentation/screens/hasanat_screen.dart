import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../data/hasanat_providers.dart';
import '../../data/reward_providers.dart';
import '../widgets/reward_art.dart';
import '../../domain/day_totals.dart';
import '../../domain/hasanat_format.dart';
import '../../domain/hasanat_rules.dart';
import '../hasanat_labels.dart';
import '../widgets/habits_card.dart';
import '../widgets/hasanat_app_bar.dart';
import '../widgets/source_icon.dart';
import '../../../../core/theme/app_palette.dart';

/// Today's hasanat and Noor, then tabs: Today (by source), Week, Sources.
class HasanatScreen extends ConsumerWidget {
  const HasanatScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rulesAsync = ref.watch(ruleBookProvider);
    final deedsAsync = ref.watch(deedsProvider);
    final rules = rulesAsync.value;
    final loaded = deedsAsync.hasValue && rules != null;
    return Scaffold(
      appBar: hasanatAppBar(context, 'Hasanat'),
      body: rulesAsync.hasError || deedsAsync.hasError
          ? const Center(child: Text(hasanatLoadError))
          : !loaded
          ? Center(
              child: CircularProgressIndicator(
                color: Theme.of(context).colorScheme.primary,
              ),
            )
          : DefaultTabController(
              length: 3,
              child: Column(
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: _Header(),
                  ),
                  const RewardLinks(),
                  TabBar(
                    indicatorColor: context.palette.emerald,
                    labelColor: context.palette.emerald,
                    unselectedLabelColor: Colors.grey,
                    tabs: [
                      Tab(text: 'Today'),
                      Tab(text: 'Week'),
                      Tab(text: 'Sources'),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        const _TodayTab(),
                        const _WeekTab(),
                        _SourcesTab(rules: rules),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

/// The green header, in the look of the Home banners.
class _Header extends ConsumerWidget {
  const _Header();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayTotalsProvider);
    final wallet = ref.watch(rewardsProvider);
    const small = TextStyle(color: Colors.white70, fontSize: 12);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: context.palette.emerald.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            Positioned.fill(
              child: SvgPicture.asset(
                'assets/rewards/${wallet.banner}.svg',
                fit: BoxFit.cover,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: SvgPicture.asset(
                      'assets/rewards/${wallet.avatar}.svg',
                      width: 42,
                      height: 42,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Today', style: small),
                        Text(
                          groupThousands(today.hasanat),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Text(
                          'at the least — Allah multiplies as He wills',
                          style: small,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text('Noor', style: small),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SvgPicture.asset(
                            'assets/icons/noor.svg',
                            width: 20,
                            height: 20,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            groupThousands(ref.watch(balanceProvider)),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A Bookmarks-style card.
Widget _card({required Widget child}) => Card(
  margin: const EdgeInsets.only(bottom: 12),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  child: child,
);

Widget _label(String text) => Builder(
  builder: (context) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 8),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: context.palette.ink.withValues(alpha: 0.8),
      ),
    ),
  ),
);

class _TodayTab extends ConsumerWidget {
  const _TodayTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayTotalsProvider);
    final deeds = ref.watch(todayDeedsProvider);
    final rules = ref.watch(ruleBookProvider).value!;
    final kinds = {for (final r in rules.rules) r.id: r.kind};
    final duas = deeds.where((d) => sourceOf(d.kind) == DeedSource.duas);
    final duaStated = duas.where((d) => kinds[d.rule] == RuleKind.stated);
    final duaGeneral = duas.where((d) => kinds[d.rule] == RuleKind.general);

    String basis(DeedSource s) => switch (s) {
      DeedSource.quran => '10 per letter · Tirmidhi 2910',
      DeedSource.duas =>
        '${duaStated.length} stated · ${duaGeneral.length} general rule',
      DeedSource.hadith => '10 each · general rule',
    };

    final latest = deeds.reversed.where((d) => d.h > 0).take(5).toList();
    return ListView(
      key: const ValueKey('hasanat-today-list'),
      padding: const EdgeInsets.all(16),
      children: [
        const HabitsCard(),
        for (final s in DeedSource.values)
          _card(
            child: ListTile(
              leading: SourceIcon(s),
              title: Text(
                sourceTitle(s, today.countBySource[s] ?? 0),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(basis(s)),
              trailing: Text(
                groupThousands(today.bySource[s] ?? 0),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              onTap: () => context.push('/hasanat/deeds?source=${s.name}'),
            ),
          ),
        _card(
          child: Column(
            children: [
              ListTile(
                title: const Text('From stated amounts'),
                trailing: Text(
                  groupThousands(today.stated),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                title: const Text('From the general rule'),
                trailing: Text(
                  groupThousands(today.general),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
        _label('Latest'),
        if (latest.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(
              'Nothing yet today. A Quran page, a dua or a hadith read in '
              'full counts here.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, color: Colors.grey),
            ),
          )
        else
          _card(
            child: Column(
              children: [
                for (final d in latest)
                  ListTile(
                    dense: true,
                    leading: SourceIcon(sourceOf(d.kind), size: 24),
                    title: Text(
                      deedTitle(d),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Text(
                      '+${groupThousands(d.h)}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _WeekTab extends ConsumerWidget {
  const _WeekTab();

  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final week = ref.watch(weekTotalsProvider);
    final allTime = ref.watch(allTimeHasanatProvider);
    final weekTotal = week.fold(0, (sum, w) => sum + w.totals.hasanat);
    final most = week.fold(
      0,
      (m, w) => w.totals.hasanat > m ? w.totals.hasanat : m,
    );
    return ListView(
      key: const ValueKey('hasanat-week-list'),
      padding: const EdgeInsets.all(16),
      children: [
        _card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              height: 140,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < week.length; i++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Flexible(
                              child: FractionallySizedBox(
                                heightFactor: most == 0
                                    ? 0.02
                                    : (week[i].totals.hasanat / most).clamp(
                                        0.02,
                                        1.0,
                                      ),
                                child: Container(
                                  key: ValueKey('week-bar-$i'),
                                  decoration: BoxDecoration(
                                    color: i == week.length - 1
                                        ? colors.primary
                                        : colors.primaryContainer,
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(4),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _days[DateTime.parse(week[i].day).weekday - 1],
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 11,
                                color: context.palette.mutedInk,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        _card(
          child: Column(
            children: [
              ListTile(
                title: const Text('This week'),
                trailing: Text(
                  groupThousands(weekTotal),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                title: const Text('All time'),
                trailing: Text(
                  groupThousands(allTime),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SourcesTab extends StatelessWidget {
  const _SourcesTab({required this.rules});

  final RuleBook rules;

  static String _amount(HasanatRule r) {
    final n = groupThousands(r.amount);
    return switch (r.unit) {
      RuleUnit.letter => '$n per letter',
      RuleUnit.completion => '$n when completed',
      RuleUnit.repetition => '$n per dua said, and per hadith read',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = TextStyle(color: context.palette.mutedInk, fontSize: 13);
    return ListView(
      key: const ValueKey('hasanat-sources-list'),
      padding: const EdgeInsets.all(16),
      children: [
        if (rules.version > 1) _label('Rules updated on ${rules.updated}'),
        for (final r in rules.rules)
          _card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_amount(r)} · '
                    '${r.kind == RuleKind.stated ? 'stated in the hadith' : 'general rule'}',
                    style: TextStyle(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '“${r.text}”',
                    style: const TextStyle(
                      fontStyle: FontStyle.italic,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    r.reference,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text('Grade: ${r.grade}', style: muted),
                  if (r.note != null) ...[
                    const SizedBox(height: 8),
                    Text(r.note!, style: muted),
                  ],
                  if (r.url != null) ...[
                    const SizedBox(height: 8),
                    SelectableText(
                      r.url!,
                      style: TextStyle(
                        color: theme.colorScheme.primary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        _label('How we count'),
        Text(
          'Quran letters are counted in the Uthmani text of the Madinah '
          'mushaf, written letters only. A page, dua or hadith counts once it '
          'has been on screen for the time it takes to read it, while the app '
          'is open; reading too fast earns nothing.\n\n'
          'These numbers are the least of the reward. Allah multiplies good '
          'deeds as He wills, and He alone knows what He accepts. Scholars '
          'warn against counting deeds out of pride: let this encourage you, '
          'never measure you against anyone.',
          style: TextStyle(
            color: context.palette.ink.withValues(alpha: 0.8),
            height: 1.5,
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}
