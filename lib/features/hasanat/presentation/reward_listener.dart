import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../settings/counter_haptics.dart';
import '../data/reward_providers.dart';
import 'widgets/reward_art.dart';

class RewardListener extends ConsumerWidget {
  const RewardListener({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(settleRewardsProvider);
    ref.listen(rewardsProvider, (previous, wallet) {
      if (previous == null || !wallet.celebrate) return;
      final added = wallet.earned.keys
          .where((key) => !previous.earned.containsKey(key))
          .toList();
      if (added.isEmpty) return;
      final badge = ref
          .read(milestonesProvider)
          .where((b) => b.id == added.first)
          .firstOrNull;
      if (badge == null) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        if (ref.read(counterHapticsProvider)) HapticFeedback.lightImpact();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: const Color(0xFF104D3A),
            content: InkWell(
              onTap: () {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                if (added.length == 1) {
                  showAchievement(context, badge, wallet);
                } else {
                  context.push('/hasanat/profile');
                }
              },
              child: Row(
                children: [
                  SvgPicture.asset(badge.asset, width: 36),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      added.length == 1
                          ? '${badge.name} · ${badge.tier}'
                          : '${added.length} achievements earned',
                      style: const TextStyle(color: Color(0xFFFFDE94)),
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: Colors.white),
                ],
              ),
            ),
          ),
        );
      });
    });
    return child;
  }
}
