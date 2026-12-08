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

    Widget symbol(IconData icon, Color color) =>
        Icon(icon, color: color, size: 24);
    Widget asset(String path) => path.endsWith('.svg')
        ? SvgPicture.asset(path, width: 24, height: 24)
        : Image.asset(path, width: 24, height: 24);
    final primary = theme.colorScheme.primary;
    final actions = <Widget>[
      _ActionCard(
        title: 'Quran',
        icon: asset('assets/icons/ic_quran.png'),
        color: const Color(0xFFB8860B),
        onTap: () => context.go('/quran'),
      ),
      _ActionCard(
        title: 'Hadith',
        icon: asset('assets/icons/hadith.svg'),
        color: const Color(0xFF8B4513),
        onTap: () => context.go('/hadith'),
      ),
      _ActionCard(
        title: 'Duas',
        icon: asset('assets/icons/duas.svg'),
        color: theme.colorScheme.secondary,
        onTap: () => context.go('/duas'),
      ),
      _ActionCard(
        title: 'Bookmarks',
        icon: symbol(Icons.bookmark_rounded, primary),
        color: primary,
        onTap: () => context.push('/bookmarks'),
      ),
      _ActionCard(
        title: 'Hasanat',
        icon: asset('assets/icons/hasanat.svg'),
        color: const Color(0xFFB8860B),
        onTap: () => context.push('/hasanat'),
      ),
      _ActionCard(
        title: 'Prayer times',
        icon: symbol(Icons.mosque_rounded, primary),
        color: primary,
        onTap: () => context.push('/prayer-times'),
      ),
      _ActionCard(
        title: 'Settings',
        icon: asset('assets/icons/ic_settings.png'),
        color: Colors.blueGrey,
        onTap: () => context.push('/settings'),
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        scrolledUnderElevation: 0,
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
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
            _Grid(columns: 2, spacing: 12, children: tiles),
            const SizedBox(height: 28),
            Text(
              'Quick Actions',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: context.palette.ink,
              ),
            ),
            const SizedBox(height: 12),
            _Grid(columns: 4, spacing: 10, children: actions),
          ],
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
      for (var j = i; j < i + columns; j++) {
        if (j > i) cells.add(SizedBox(width: spacing));
        cells.add(
          Expanded(child: j < children.length ? children[j] : const SizedBox()),
        );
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
  final String title;
  final Widget icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: ValueKey('quick-$title'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Ink(
        decoration: BoxDecoration(
          color: context.palette.card,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
          border: Border.all(color: color.withValues(alpha: 0.1), width: 1.5),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.05),
                  shape: BoxShape.circle,
                ),
                child: icon,
              ),
              const SizedBox(height: 6),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                  color: context.palette.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
