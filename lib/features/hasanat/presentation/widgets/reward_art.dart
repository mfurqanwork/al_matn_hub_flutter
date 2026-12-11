import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_palette.dart';
import '../../domain/achievements.dart';
import '../../domain/rewards.dart';

class RewardLinks extends StatelessWidget {
  const RewardLinks({super.key});
  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final (id, title) in [
        ('profile', 'My profile'),
        ('shop', 'Noor shop'),
      ])
        Expanded(
          child: TextButton.icon(
            onPressed: () => context.push('/hasanat/$id'),
            icon: SvgPicture.asset('assets/rewards/$id.svg', width: 22),
            label: Text(title, textAlign: TextAlign.center),
          ),
        ),
    ],
  );
}

class ProfileArt extends StatelessWidget {
  const ProfileArt(this.wallet, {super.key});
  final Rewards wallet;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 142,
    child: Stack(
      alignment: Alignment.bottomCenter,
      children: [
        Positioned.fill(
          bottom: 32,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SvgPicture.asset(
              'assets/rewards/${wallet.banner}.svg',
              fit: BoxFit.cover,
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: context.palette.background,
          ),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: SvgPicture.asset(
              'assets/rewards/${wallet.avatar}.svg',
              width: 88,
            ),
          ),
        ),
      ],
    ),
  );
}

void showAchievement(BuildContext context, Achievement badge, Rewards wallet) {
  final date = wallet.earned[badge.id] ?? badge.earned;
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset(badge.asset, width: 112),
            const SizedBox(height: 12),
            Text(
              badge.name,
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            Text(
              badge.tier,
              style: TextStyle(
                color: context.palette.emerald,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(badge.description, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            if (date != null)
              Text('Earned $date')
            else ...[
              LinearProgressIndicator(
                value: badge.target == 0
                    ? 0
                    : (badge.progress / badge.target).clamp(0, 1),
              ),
              const SizedBox(height: 8),
              Text('${badge.progress} / ${badge.target}'),
            ],
            for (final item in catalog.where((i) => i.badge == badge.id))
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Text('Unlocks ${item.title} · ${item.kind.name}'),
              ),
          ],
        ),
      ),
    ),
  );
}
