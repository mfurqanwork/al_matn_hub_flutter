import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qcf_quran_plus/qcf_quran_plus.dart';
import 'package:quran/quran.dart' as quran;

import '../../../../core/utils/quran_helpers.dart';
import '../../../hasanat/data/deed_recorder.dart';
import '../../../hasanat/data/hasanat_providers.dart';
import '../../../hasanat/domain/reading_gate.dart';
import '../../../hasanat/presentation/dwell_tracker.dart';
import '../providers/quran_reader_notifier.dart';
import '../../../../core/theme/app_palette.dart';

/// Register one QCF font per requested page instead of extracting all 604
/// before Home can open. Riverpod shares pending work across page turns.
final pageFontProvider = FutureProvider.family<void, int>(
  (ref, page) => QcfFontLoader.ensureFontLoaded(page),
);

class QuranReaderScreen extends ConsumerStatefulWidget {
  const QuranReaderScreen({super.key, required this.initialPage});

  final int initialPage;

  @override
  ConsumerState<QuranReaderScreen> createState() => _QuranReaderScreenState();
}

class _QuranReaderScreenState extends ConsumerState<QuranReaderScreen> {
  late int _visiblePage;
  bool _didSyncInitialPage = false;
  late final PageController _externalController;

  // A page counts once it has been on screen for its reading time.
  late final DwellTracker _dwell;
  late final DeedRecorder _recorder;
  List<int>? _pageLetters;

  @override
  void initState() {
    super.initState();
    _externalController = PageController(initialPage: widget.initialPage - 1);
    _dwell = DwellTracker(ref.read(deedClockProvider));
    _recorder = ref.read(deedRecorderProvider.notifier);
    _visiblePage = widget.initialPage;
    ref.read(pageLettersProvider.future).then((letters) {
      _pageLetters = letters;
      // Re-time the page on screen with its own letters.
      final key = _dwell.current;
      if (mounted && key != null) {
        _dwell.show(key, _minimumFor(int.parse(key.substring(1))));
      }
    }, onError: (_) {});
  }

  Duration _minimumFor(int page) {
    final letters = _pageLetters;
    // Until the table loads, time pages as the longest page.
    return quranPageMinimum(letters == null ? 693 : letters[page - 1]);
  }

  void _pageReady(int page) {
    if (page != _visiblePage || _dwell.current != null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || page != _visiblePage || _dwell.current != null) return;
      _dwell.show('p$page', _minimumFor(page));
      for (final adjacent in [page - 1, page + 1]) {
        if (adjacent >= 1 && adjacent <= totalPagesCount) {
          ref.read(pageFontProvider(adjacent));
        }
      }
    });
  }

  void _leavePage() {
    final key = _dwell.leave();
    if (key != null) _recorder.recordQuranPage(int.parse(key.substring(1)));
  }

  void _pageChanged(int page) {
    if (_visiblePage == page) return;
    _leavePage();
    setState(() => _visiblePage = page);
    ref.read(quranReaderNotifierProvider.notifier).updatePage(page);
  }

  @override
  void dispose() {
    _leavePage();
    _dwell.dispose();
    _externalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final readerAsync = ref.watch(quranReaderNotifierProvider);

    return readerAsync.when(
      loading: () => Scaffold(
        backgroundColor: context.palette.mushafPage,
        body: Center(
          child: CircularProgressIndicator(color: context.palette.emerald),
        ),
      ),
      error: (e, _) => Scaffold(body: Center(child: Text('Error: $e'))),
      data: (reader) => _buildReader(context, reader),
    );
  }

  Widget _buildReader(BuildContext context, ReaderState reader) {
    if (!_didSyncInitialPage) {
      _didSyncInitialPage = true;
      if (reader.currentPage != widget.initialPage) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || _visiblePage != widget.initialPage) return;
          ref
              .read(quranReaderNotifierProvider.notifier)
              .updatePage(widget.initialPage);
        });
      }
    }

    final page = _visiblePage;
    final pageData = quran.getPageData(page);
    final firstSurah = int.parse(pageData.first['surah'].toString());
    final firstVerse = int.parse(pageData.first['start'].toString());
    final surahNameAr = quran.getSurahNameArabic(firstSurah);
    final juzNum = quran.getJuzNumber(firstSurah, firstVerse);
    final juzNameAr = getJuzNameArabic(juzNum);
    final isBookmarked = reader.isBookmarked(page);

    return Scaffold(
      backgroundColor: context.palette.mushafPage,
      appBar: AppBar(
        backgroundColor: context.palette.mushafPage,
        foregroundColor: context.palette.ink,
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
        toolbarHeight: 16 + MediaQuery.textScalerOf(context).scale(44),
        leadingWidth: 150,
        leading: Padding(
          padding: const EdgeInsets.only(left: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'سُورَةُ $surahNameAr',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: context.palette.mushafInk,
                ),
              ),
              Text(
                juzNameAr,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 12,
                  color: context.palette.mutedInk,
                ),
              ),
            ],
          ),
        ),
        title: Text(
          toArabicNumber(page),
          style: TextStyle(
            fontFamily: 'Amiri',
            fontSize: 22,
            color: context.palette.mushafInk,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              isBookmarked ? Icons.bookmark : Icons.bookmark_border,
              color: isBookmarked
                  ? context.palette.emerald
                  : context.palette.ink,
            ),
            onPressed: () => ref
                .read(quranReaderNotifierProvider.notifier)
                .toggleBookmark(page),
          ),
          IconButton(
            icon: Icon(Icons.close, color: context.palette.ink, size: 24),
            onPressed: () => context.go('/quran'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            // ── QCF Page Content ──────────────────────────────────────
            Expanded(
              child: _MushafPages(
                pageController: _externalController,
                highlights: const [],
                isDarkMode: Theme.of(context).brightness == Brightness.dark,
                pageBackgroundColor: context.palette.mushafPage,
                ayahStyle: TextStyle(color: context.palette.mushafInk),
                isTajweed: false,
                onPageChanged: _pageChanged,
                onReady: _pageReady,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Keep the package's page data, RTL paging and single-page renderer, but
/// never paint encoded glyphs or count reading time before the font is ready.
class _MushafPages extends QuranPageView {
  _MushafPages({
    required super.pageController,
    required super.highlights,
    required super.isDarkMode,
    required super.pageBackgroundColor,
    required super.ayahStyle,
    required super.isTajweed,
    required super.onPageChanged,
    required this.onReady,
  });

  final ValueChanged<int> onReady;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: PageView.builder(
      controller: pageController,
      itemCount: pages.length,
      onPageChanged: (index) => onPageChanged?.call(index + 1),
      itemBuilder: (context, index) {
        final page = index + 1;
        return Consumer(
          builder: (context, ref, _) {
            final font = pageFontProvider(page);
            return ref
                .watch(font)
                .when(
                  skipLoadingOnRefresh: false,
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, _) => Center(
                    child: TextButton.icon(
                      onPressed: () => ref.invalidate(font),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Could not load this page. Retry'),
                    ),
                  ),
                  data: (_) {
                    onReady(page);
                    return Column(
                      children: [
                        _MushafPageHeader(),
                        Expanded(
                          child: QuranSinglePageWidget(
                            page: pages[index],
                            pageIndex: page,
                            pageController: pageController,
                            highlights: highlights,
                            isDark: isDarkMode,
                            isTajweed: isTajweed,
                            ayahStyle: ayahStyle,
                          ),
                        ),
                        _MushafFooter(),
                      ],
                    );
                  },
                );
          },
        );
      },
    ),
  );
}

class _MushafPageHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/icons/quran_page_header.png',
      width: double.infinity,
      fit: BoxFit.fitWidth,
    );
  }
}

class _MushafFooter extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/icons/quran_page_footer.png',
      width: double.infinity,
      fit: BoxFit.fitWidth,
    );
  }
}
