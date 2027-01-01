import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import '../providers/quran_reader_notifier.dart';
import '../../../../core/utils/quran_helpers.dart';
import '../../../hadith/domain/providers/hadith_providers.dart';
import '../../../../core/widgets/compact_banner_tile.dart';
import '../../../duas/domain/duas_prefs_notifier.dart';
import '../../../duas/presentation/widgets/adhkar_home_card.dart';
import '../../../duas/presentation/widgets/after_prayer_home_card.dart';
import '../../../hasanat/presentation/widgets/hasanat_home_card.dart';
import '../../../prayer_times/presentation/widgets/prayer_carousel.dart';
import '../../../prayer_times/presentation/widgets/today_title.dart';
import '../../../updates/presentation/update_banner.dart';
import '../../../../core/theme/app_palette.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final readerState = ref.watch(quranReaderNotifierProvider);
    final lastReadPage = readerState.value?.lastReadPage ?? 1;
    final lastReadLabel = pageOverlayLabel(lastReadPage);

    final hadithState = ref.watch(hadithReaderNotifierProvider).value;
    final lastHadith = hadithState?.lastRead;
    final afterPrayer = ref.watch(currentAfterPrayerProvider);

    final tiles = <Widget>[
      if (afterPrayer != null) const AdhkarHomeCard(compact: true),
      const HasanatHomeCard(compact: true),
      CompactBannerTile(
        title: 'Continue Quran',
        subtitle: '$lastReadLabel · Page $lastReadPage',
        icon: Image.asset('assets/icons/ic_quran.png', width: 18, height: 18),
        onTap: () => context.go('/quran/reader?page=$lastReadPage'),
      ),
      if (lastHadith != null)
        CompactBannerTile(
          title: 'Continue Hadith',
          subtitle:
              '${_getBookTitle(lastHadith['bookKey'])} · Ch ${lastHadith['chapterNumber']}',
          icon: SvgPicture.asset(
            'assets/icons/hadith.svg',
            width: 18,
            height: 18,
          ),
          onTap: () => context.go(
            '/hadith/${lastHadith['bookKey']}/${lastHadith['chapterNumber']}',
          ),
        ),
    ];

    final primary = theme.colorScheme.primary;
    final actions = [
      for (final (label, icon, route) in const [
        ('Bookmarks', Icons.bookmark_outline_rounded, '/bookmarks'),
        ('Prayer times', Icons.mosque_outlined, '/prayer-times'),
        ('Hasanat', Icons.auto_awesome_outlined, '/hasanat'),
        ('Settings', Icons.tune_rounded, '/settings'),
      ])
        _ActionCard(title: label, icon: icon, onTap: () => context.push(route)),
    ];

    return Scaffold(
      appBar: AppBar(
        scrolledUnderElevation: 0,
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        toolbarHeight: 20 + MediaQuery.textScalerOf(context).scale(40),
        title: const TodayTitle(),
        actions: [
          IconButton(
            tooltip: 'Settings',
            style: IconButton.styleFrom(
              fixedSize: const Size.square(40),
              backgroundColor: primary.withValues(alpha: 0.1),
            ),
            icon: Image.asset(
              'assets/icons/ic_settings.png',
              width: 24,
              height: 24,
            ),
            onPressed: () => context.push('/settings'),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: LayoutBuilder(
            builder: (context, bounds) {
              final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
              final width = (bounds.maxWidth - 40) / scale;
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const UpdateBanner(),
                    const PrayerCarousel(),
                    const SizedBox(height: 12),
                    if (afterPrayer != null)
                      AfterPrayerHomeCard(kind: afterPrayer)
                    else
                      const AdhkarHomeCard(),
                    const SizedBox(height: 12),
                    _Grid(
                      columns: width < 292
                          ? 1
                          : width >= 560
                          ? tiles.length
                          : 2,
                      spacing: 12,
                      children: tiles,
                    ),
                    const SizedBox(height: 22),
                    Text(
                      'Shortcuts',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: context.palette.ink,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _Grid(
                      columns: width < 290
                          ? 1
                          : width >= 630
                          ? 4
                          : 2,
                      spacing: 10,
                      children: actions,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Rows of [columns] equal-width cells, each row as tall as its tallest
/// cell, so larger text grows the rows instead of overflowing a fixed
/// aspect ratio.
class _Grid extends StatelessWidget {
  const _Grid({
    required this.columns,
    required this.spacing,
    required this.children,
  });

  final int columns;
  final double spacing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += columns) {
      final cells = <Widget>[];
      for (var j = i; j < i + columns && j < children.length; j++) {
        if (j > i) cells.add(SizedBox(width: spacing));
        cells.add(Expanded(child: children[j]));
      }
      if (i > 0) rows.add(SizedBox(height: spacing));
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: cells,
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

String _getBookTitle(String key) {
  switch (key) {
    case 'bukhari':
      return 'Sahih al-Bukhari';
    case 'muslim':
      return 'Sahih Muslim';
    case 'abu_dawud':
      return 'Sunan Abi Dawud';
    case 'tirmidhi':
      return 'Jami\' at-Tirmidhi';
    case 'nasai':
      return 'Sunan an-Nasa\'i';
    case 'ibn_majah':
      return 'Sunan Ibn Majah';
    default:
      return 'Hadith Book';
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.title,
    required this.icon,
    required this.onTap,
  });
  final String title;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: context.palette.card,
    borderRadius: BorderRadius.circular(14),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      key: ValueKey('quick-$title'),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
        child: Row(
          children: [
            Icon(icon, size: 22, color: context.palette.emerald),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: context.palette.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
