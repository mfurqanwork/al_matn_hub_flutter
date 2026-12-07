import 'package:al_matn_hub_flutter/core/widgets/brand_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/quran_reader_notifier.dart';
import '../../../../core/utils/quran_helpers.dart';
import '../../../hadith/domain/providers/hadith_providers.dart';
import '../../../../core/widgets/continue_reading_banner.dart';
import '../../../duas/presentation/widgets/adhkar_home_card.dart';
import '../../../prayer_times/presentation/widgets/prayer_carousel.dart';
import '../../../prayer_times/presentation/widgets/today_title.dart';
import '../../../updates/presentation/update_banner.dart';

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
            icon: const BrandIcon(BrandGlyph.settings),
            onPressed: () => context.push('/settings'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Continue Reading Section ─────────────────────────────────────
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const UpdateBanner(),
                const PrayerCarousel(),
                const SizedBox(height: 12),
                const AdhkarHomeCard(),
                const SizedBox(height: 12),
                ContinueReadingBanner(
                  title: 'Continue Quran',
                  subtitle: '$lastReadLabel · Page $lastReadPage',
                  leading: const BrandIcon(BrandGlyph.quran),
                  onTap: () => context.go('/quran/reader?page=$lastReadPage'),
                ),
                if (lastHadith != null) ...[
                  const SizedBox(height: 2),
                  ContinueReadingBanner(
                    title: 'Continue Hadith',
                    subtitle:
                        '${_getBookTitle(lastHadith['bookKey'])} · Ch ${lastHadith['chapterNumber']} · ${lastHadith['reference'].split(':').last}',
                    leading: const BrandIcon(BrandGlyph.hadith),
                    onTap: () => context.go(
                      '/hadith/${lastHadith['bookKey']}/${lastHadith['chapterNumber']}',
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 32),
            Text(
              'Quick Actions',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: const Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(height: 16),
            Column(
              children: [
                ContinueReadingBanner(
                  title: 'Quran',
                  subtitle: 'Read Quran',
                  leading: const BrandIcon(BrandGlyph.quran),
                  onTap: () => context.go('/quran'),
                ),
                const SizedBox(height: 4),
                ContinueReadingBanner(
                  title: 'Hadith Books',
                  subtitle: 'Read 6 major books',
                  leading: const BrandIcon(BrandGlyph.hadith),
                  onTap: () => context.go('/hadith'),
                ),
                const SizedBox(height: 4),
                ContinueReadingBanner(
                  title: 'Supplications',
                  subtitle: 'Hisnul Muslim',
                  leading: const BrandIcon(BrandGlyph.duas),
                  onTap: () => context.go('/duas'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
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
