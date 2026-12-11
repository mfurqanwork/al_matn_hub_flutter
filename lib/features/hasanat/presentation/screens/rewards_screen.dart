import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_palette.dart';
import '../../data/hasanat_providers.dart';
import '../../data/reward_providers.dart';
import '../../domain/achievements.dart';
import '../../domain/hasanat_format.dart';
import '../../domain/rewards.dart';
import '../widgets/hasanat_app_bar.dart';
import '../widgets/reward_art.dart';

class RewardsScreen extends ConsumerWidget {
  const RewardsScreen({super.key, this.shop = false});
  final bool shop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wallet = ref.watch(rewardsProvider);
    final badges = ref.watch(milestonesProvider);
    final balance = ref.watch(balanceProvider);
    final deeds = ref.watch(deedsProvider);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: hasanatAppBar(context, shop ? 'Noor shop' : 'My profile'),
      body: deeds.hasError
          ? const Center(child: Text('Unable to load reading history.'))
          : !deeds.hasValue
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                if (!shop) ProfileArt(wallet),
                Row(
                  children: [
                    SvgPicture.asset('assets/icons/noor.svg', width: 26),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${groupThousands(balance)} Noor',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    if (!shop)
                      TextButton(
                        onPressed: () => context.push('/hasanat/shop'),
                        child: const Text('Noor shop'),
                      )
                    else
                      IconButton(
                        tooltip: 'How Noor works',
                        onPressed: () => showDialog<void>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('How Noor works'),
                            content: const SingleChildScrollView(
                              child: Text(
                                'Noor is app currency. Spending it never affects your hasanat.\n\nQuran page · 2–4 Noor\nHadith · 1–3 Noor\nDua · 1 Noor\nAdhkar set · 5 extra Noor\nDaily minimum · 5 extra Noor once a day\n\nLonger pages and hadith earn more Noor.',
                              ),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('Close'),
                              ),
                            ],
                          ),
                        ),
                        icon: const Icon(Icons.info_outline),
                      ),
                  ],
                ),
                if (shop)
                  Card(
                    child: ListTile(
                      leading: SvgPicture.asset(freeze.asset, width: 42),
                      title: Text('Extra freeze · ${wallet.held}/3'),
                      subtitle: Text(
                        wallet.held == 3 ? 'All three available' : '50 Noor',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _preview(context, freeze),
                    ),
                  ),
                if (!shop) ...[
                  Row(
                    children: [
                      SvgPicture.asset('assets/rewards/award.svg', width: 24),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Achievements',
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      if (badges.isNotEmpty)
                        TextButton(
                          onPressed: () => _allBadges(context, badges, wallet),
                          child: const Text('View all'),
                        ),
                    ],
                  ),
                  Text('${wallet.earned.length} of ${badges.length} earned'),
                  const SizedBox(height: 10),
                  if (badges.isEmpty)
                    const Text('Reading history unavailable.')
                  else
                    _Badges(badges, wallet),
                ],
                for (final kind in [ArtKind.avatar, ArtKind.banner]) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 18, bottom: 10),
                    child: Text(
                      kind == ArtKind.avatar ? 'Avatars' : 'Banners',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  _Collection(kind, shop, wallet, badges),
                ],
              ],
            ),
    );
  }
}

void _allBadges(
  BuildContext context,
  List<Achievement> badges,
  Rewards wallet,
) {
  showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => FractionallySizedBox(
      heightFactor: .85,
      child: Column(
        children: [
          Text('Achievements', style: Theme.of(context).textTheme.titleLarge),
          Expanded(
            child: ListView.builder(
              itemCount: badges.length,
              itemBuilder: (context, index) {
                final b = badges[index];
                final date = wallet.earned[b.id];
                return ListTile(
                  leading: Opacity(
                    opacity: date == null ? 0.5 : 1,
                    child: SvgPicture.asset(b.asset, width: 48),
                  ),
                  title: Text('${b.name} · ${b.tier}'),
                  subtitle: Text(
                    date == null
                        ? '${b.description} · ${b.progress} / ${b.target}'
                        : 'Earned $date',
                  ),
                  onTap: () => showAchievement(context, b, wallet),
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}

class _Badges extends StatelessWidget {
  const _Badges(this.badges, this.wallet);
  final List<Achievement> badges;
  final Rewards wallet;
  @override
  Widget build(BuildContext context) {
    final ordered = [
      ...badges.where((b) => wallet.earned.containsKey(b.id)),
      ...badges.where((b) => !wallet.earned.containsKey(b.id)),
    ];
    return SizedBox(
      height: MediaQuery.textScalerOf(context).scale(56) + 108,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: ordered.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final b = ordered[index];
          final unlocked = wallet.earned.containsKey(b.id);
          return SizedBox(
            width: 126,
            child: Material(
              color: context.palette.card,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => showAchievement(context, b, wallet),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Opacity(
                        opacity: unlocked ? 1 : 0.48,
                        child: SvgPicture.asset(b.asset, width: 68),
                      ),
                      Text(
                        b.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        unlocked ? b.tier : '${b.progress} / ${b.target}',
                        style: TextStyle(
                          fontSize: 12,
                          color: context.palette.emerald,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Collection extends StatelessWidget {
  const _Collection(this.kind, this.shop, this.wallet, this.badges);
  final ArtKind kind;
  final bool shop;
  final Rewards wallet;
  final List<Achievement> badges;
  @override
  Widget build(BuildContext context) {
    final items = catalog.where(
      (i) => i.kind == kind && (shop || wallet.owns(i)),
    );
    final banner = kind == ArtKind.banner;
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = (constraints.maxWidth / (banner ? 246 : 104))
            .floor()
            .clamp(1, banner ? 2 : 5);
        final width = (constraints.maxWidth - 10 * (columns - 1)) / columns;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final item in items)
              SizedBox(
                width: width,
                child: Material(
                  color: context.palette.card,
                  borderRadius: BorderRadius.circular(16),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _preview(context, item),
                    child: Column(
                      children: [
                        if (banner)
                          AspectRatio(
                            aspectRatio: 3.5,
                            child: SvgPicture.asset(
                              item.asset,
                              fit: BoxFit.cover,
                            ),
                          )
                        else
                          Padding(
                            padding: const EdgeInsets.all(10),
                            child: SvgPicture.asset(item.asset, width: 76),
                          ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(4, 6, 4, 10),
                          child: Column(
                            children: [
                              Text(
                                item.title,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                _label(item),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: context.palette.emerald,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  String _label(ShopItem item) {
    if (item.id == wallet.avatar || item.id == wallet.banner) return 'Equipped';
    if (wallet.owns(item)) return 'Owned';
    if (item.badge != null) {
      return badges.where((b) => b.id == item.badge).firstOrNull?.name ??
          'Achievement';
    }
    return '${item.price} Noor';
  }
}

void _preview(BuildContext context, ShopItem item) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _Preview(item),
  );
}

class _Preview extends ConsumerStatefulWidget {
  const _Preview(this.item);
  final ShopItem item;
  @override
  ConsumerState<_Preview> createState() => _PreviewState();
}

class _PreviewState extends ConsumerState<_Preview> {
  bool busy = false;
  String? error;
  Future<void> apply(bool owned) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    final item = widget.item;
    final store = ref.read(rewardStoreProvider);
    final day = ref.read(currentDayProvider);
    final deeds = ref.read(deedsProvider).requireValue;
    try {
      await store.update(
        (r) => owned ? r.equip(item) : r.buy(item, deeds, day),
      );
      if (!mounted) return;
      if (owned || item == freeze) {
        Navigator.pop(context);
        return;
      }
      setState(() => busy = false);
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          error = 'Could not save. Please try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final wallet = ref.watch(rewardsProvider);
    final item = widget.item;
    final owned = wallet.owns(item);
    final equipped = item.id == wallet.avatar || item.id == wallet.banner;
    final locked = item.badge != null && !owned;
    final full = item == freeze && wallet.held >= 3;
    final balance = ref.watch(balanceProvider);
    final enough = owned || balance >= item.price;
    final badge = ref
        .watch(milestonesProvider)
        .where((b) => b.id == item.badge)
        .firstOrNull;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (item == freeze)
              SvgPicture.asset(item.asset, width: 86)
            else
              ProfileArt(
                item.kind == ArtKind.avatar
                    ? wallet.copy(avatar: item.id)
                    : wallet.copy(banner: item.id),
              ),
            const SizedBox(height: 12),
            Text(item.title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            if (item == freeze)
              const Text(
                'Automatically covers a missed day in a running streak after the weekly freeze. Extra freezes never expire. You can keep up to three.',
                textAlign: TextAlign.center,
              ),
            if (locked)
              TextButton(
                onPressed: badge == null
                    ? null
                    : () => showAchievement(context, badge, wallet),
                child: Text(
                  badge == null
                      ? 'Achievement required'
                      : 'Unlock with ${badge.name} · ${badge.tier}',
                ),
              )
            else ...[
              if (!owned) Text('Available · $balance Noor'),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: busy || equipped || full || !enough
                    ? null
                    : () => apply(owned),
                child: Text(
                  equipped
                      ? 'Equipped'
                      : full
                      ? 'Three available'
                      : owned
                      ? 'Equip'
                      : !enough
                      ? '${item.price - balance} more Noor needed'
                      : 'Buy for ${item.price} Noor',
                ),
              ),
            ],
            if (error != null) Text(error!),
          ],
        ),
      ),
    );
  }
}
