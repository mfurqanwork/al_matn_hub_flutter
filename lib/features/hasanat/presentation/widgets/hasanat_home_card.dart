import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/compact_banner_tile.dart';
import '../../../../core/widgets/continue_reading_banner.dart';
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
    if (compact) {
      return CompactBannerTile(
        title: "Today's hasanat",
        value: groupThousands(today.hasanat),
        icon: SvgPicture.asset(
          'assets/icons/hasanat.svg',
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
        'assets/icons/hasanat.svg',
        width: 24,
        height: 24,
      ),
      onTap: () => context.push('/hasanat'),
    );
  }
}
