import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/compact_banner_tile.dart';
import '../../../../core/widgets/continue_reading_banner.dart';
import '../../data/habit_providers.dart';
import '../../data/reward_providers.dart';
import '../../data/hasanat_providers.dart';
import '../../domain/hasanat_format.dart';

/// Home's way into the Hasanat page: today's total.
class HasanatHomeCard extends ConsumerWidget {
  const HasanatHomeCard({super.key, this.compact = false});

  /// A half-width tile for Home's grid, the total in gold.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayTotalsProvider);
    final avatar = ref.watch(rewardsProvider.select((r) => r.avatar));
    if (compact) {
      final streak = ref.watch(habitStatusProvider)?.streak ?? 0;
      return CompactBannerTile(
        title: "Today's hasanat",
        value: groupThousands(today.hasanat),
        subtitle: streak > 0 ? '✦ $streak-day streak' : null,
        icon: SvgPicture.asset(
          'assets/rewards/$avatar.svg',
          width: 18,
          height: 18,
        ),
        onTap: () => context.push('/hasanat'),
      );
    }
    return ContinueReadingBanner(
      title: "Today's hasanat",
      subtitle: groupThousands(today.hasanat),
      leading: SvgPicture.asset(
        'assets/rewards/$avatar.svg',
        width: 24,
        height: 24,
      ),
      onTap: () => context.push('/hasanat'),
    );
  }
}
