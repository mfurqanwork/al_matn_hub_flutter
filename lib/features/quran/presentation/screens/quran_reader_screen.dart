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

// ── Medinah Mushaf Color Palette ─────────────────────────────────────────────

class QuranReaderScreen extends ConsumerStatefulWidget {
  const QuranReaderScreen({super.key, required this.initialPage});

  final int initialPage;

  @override
  ConsumerState<QuranReaderScreen> createState() => _QuranReaderScreenState();
}

class _QuranReaderScreenState extends ConsumerState<QuranReaderScreen> {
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
    _showPage(widget.initialPage);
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

  void _showPage(int page) => _dwell.show('p$page', _minimumFor(page));

  void _leavePage() {
    final key = _dwell.leave();
    if (key != null) _recorder.recordQuranPage(int.parse(key.substring(1)));
  }

  void _pageChanged(int page) {
    if (_dwell.current == 'p$page') return;
    _leavePage();
    _showPage(page);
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
          ref
              .read(quranReaderNotifierProvider.notifier)
              .updatePage(widget.initialPage);
        });
      }
    }

    final page = reader.currentPage;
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
        leadingWidth: 150,
        leading: Padding(
          padding: const EdgeInsets.only(left: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'سُورَةُ $surahNameAr',
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: context.palette.mushafInk,
                ),
              ),
              Text(
                juzNameAr,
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
              child: QuranPageView(
                pageController: _externalController,
                highlights: const [],
                isDarkMode: Theme.of(context).brightness == Brightness.dark,
                pageBackgroundColor: context.palette.mushafPage,
                // Honoured where the package does not force black or white.
                ayahStyle: TextStyle(color: context.palette.mushafInk),
                isTajweed: false,
                topBar: _MushafPageHeader(),
                bottomBar: _MushafFooter(),
                onPageChanged: (p) {
                  _pageChanged(p);
                  ref.read(quranReaderNotifierProvider.notifier).updatePage(p);
                },
                onLongPress: (surahNumber, verseNumber, details) {
                  // Optional features
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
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
