import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:al_matn_hub_flutter/core/utils/hadith_helpers.dart';
import '../../../hasanat/data/deed_recorder.dart';
import '../../../hasanat/data/hasanat_providers.dart';
import '../../../hasanat/domain/reading_gate.dart';
import '../../../hasanat/presentation/dwell_tracker.dart';
import '../../data/models/hadith_model.dart';
import '../../domain/providers/hadith_providers.dart';
import '../widgets/hadith_card.dart';
import '../../../../core/theme/app_palette.dart';

class HadithReaderScreen extends ConsumerStatefulWidget {
  final String bookKey;
  final int chapterNumber;
  final String? initialReference;

  const HadithReaderScreen({
    super.key,
    required this.bookKey,
    required this.chapterNumber,
    this.initialReference,
  });

  @override
  ConsumerState<HadithReaderScreen> createState() => _HadithReaderScreenState();
}

class _HadithReaderScreenState extends ConsumerState<HadithReaderScreen> {
  int _currentIndex = 0;
  bool _isInitialized = false;

  // A hadith counts once it has been on screen for its reading time.
  late final DwellTracker _dwell;
  late final DeedRecorder _recorder;
  List<Hadith>? _shownList;
  int? _shownIndex;

  @override
  void initState() {
    super.initState();
    _dwell = DwellTracker(ref.read(deedClockProvider));
    _recorder = ref.read(deedRecorderProvider.notifier);
  }

  @override
  void dispose() {
    _leaveHadith();
    _dwell.dispose();
    super.dispose();
  }

  String _deedRef(Hadith h, int index) =>
      '${widget.bookKey}:${h.Reference ?? '${widget.chapterNumber}/$index'}';

  void _showHadith(List<Hadith> hadiths, int index) {
    _shownList = hadiths;
    _shownIndex = index;
    final h = hadiths[index];
    _dwell.show(_deedRef(h, index), hadithMinimum(h.cleanEnglish.length));
  }

  void _leaveHadith() {
    final key = _dwell.leave();
    final list = _shownList;
    final index = _shownIndex;
    if (key == null || list == null || index == null) return;
    _recorder.recordHadith(
      ref: key,
      englishChars: list[index].cleanEnglish.length,
    );
  }

  @override
  Widget build(BuildContext context) {
    final hadithsAsync = ref.watch(
      loadHadithsByBookProvider((
        bookKey: widget.bookKey,
        chapterNumber: widget.chapterNumber,
      )),
    );

    final bookTitles = {
      'bukhari': 'Sahih al-Bukhari',
      'muslim': 'Sahih Muslim',
      'abu_dawud': 'Sunan Abi Dawud',
      'tirmidhi': 'Jami\' at-Tirmidhi',
      'nasai': 'Sunan an-Nasa\'i',
      'ibn_majah': 'Sunan Ibn Majah',
    };

    final readerState = ref.watch(hadithReaderNotifierProvider);
    final chaptersAsync = ref.watch(chaptersProvider(widget.bookKey));

    return Scaffold(
      backgroundColor: context.palette.card,
      appBar: AppBar(
        title: hadithsAsync.maybeWhen(
          data: (hadiths) {
            final chapterTitle = hadiths.isNotEmpty
                ? hadiths.first.displayChapterTitle
                : null;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  bookTitles[widget.bookKey] ?? 'Hadith',
                  style: const TextStyle(
                    fontSize: 14, // Even smaller
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  chapterTitle != null
                      ? 'Chapter ${widget.chapterNumber}: $chapterTitle'
                      : 'Chapter ${widget.chapterNumber}',
                  style: const TextStyle(
                    fontSize: 12, // Smaller
                    color: Colors.grey,
                    fontWeight: FontWeight.bold,
                    height: 1.2,
                  ),
                  softWrap: true,
                ),
              ],
            );
          },
          orElse: () => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                bookTitles[widget.bookKey] ?? 'Hadith',
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'Chapter ${widget.chapterNumber}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        backgroundColor: context.palette.card,
        foregroundColor: context.palette.ink,
        elevation: 0,
        centerTitle: false,
        automaticallyImplyLeading: false,
        titleSpacing: 20,
        actions: [
          hadithsAsync.when(
            data: (hadiths) {
              if (hadiths.isEmpty) return const SizedBox.shrink();
              final currentHadith =
                  hadiths[_currentIndex < hadiths.length ? _currentIndex : 0];
              final isBookmarked = ref
                  .watch(hadithReaderNotifierProvider.notifier)
                  .isBookmarked(currentHadith.Reference ?? '');

              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: Icon(
                      isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                      color: isBookmarked
                          ? context.palette.emerald
                          : context.palette.ink,
                    ),
                    onPressed: () => ref
                        .read(hadithReaderNotifierProvider.notifier)
                        .toggleBookmark(currentHadith),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.close,
                      color: context.palette.ink,
                      size: 24,
                    ),
                    onPressed: () => context.pop(),
                  ),
                  const SizedBox(width: 8),
                ],
              );
            },
            loading: () => IconButton(
              icon: Icon(Icons.close, color: context.palette.ink, size: 24),
              onPressed: () => context.pop(),
            ),
            error: (_, __) => IconButton(
              icon: Icon(Icons.close, color: context.palette.ink, size: 24),
              onPressed: () => context.pop(),
            ),
          ),
        ],
      ),
      body: hadithsAsync.when(
        data: (hadiths) {
          if (hadiths.isEmpty) {
            return const Center(child: Text('No hadiths found.'));
          }

          if (!_isInitialized) {
            final reference = widget.initialReference;
            if (reference != null) {
              final index = hadiths.indexWhere((h) => h.Reference == reference);
              _currentIndex = index < 0 ? 0 : index;
            } else if (readerState.value?.lastRead?['bookKey'] == widget.bookKey &&
                readerState.value?.lastRead?['chapterNumber'] ==
                    widget.chapterNumber) {
              _currentIndex = readerState.value?.lastRead?['hadithIndex'] ?? 0;
              if (_currentIndex >= hadiths.length) _currentIndex = 0;
            }

            // Sync initial progress to ensure "Continue Reading" works even if user doesn't swipe
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && hadiths.isNotEmpty) {
                final h = hadiths[_currentIndex];
                ref
                    .read(hadithReaderNotifierProvider.notifier)
                    .saveProgress(
                      bookKey: widget.bookKey,
                      chapterNumber: widget.chapterNumber,
                      hadithIndex: _currentIndex,
                      reference: h.Reference ?? '',
                    );
              }
            });
            _isInitialized = true;
            _showHadith(hadiths, _currentIndex);
          }

          return Column(
            children: [
              LinearProgressIndicator(
                value: (_currentIndex + 1) / hadiths.length,
                backgroundColor: context.palette.fill,
                valueColor: AlwaysStoppedAnimation<Color>(
                  context.palette.emerald,
                ),
                minHeight: 2,
              ),
              Expanded(
                child: PageView.builder(
                  controller: PageController(initialPage: _currentIndex),
                  itemCount: hadiths.length,
                  onPageChanged: (index) {
                    _leaveHadith();
                    _showHadith(hadiths, index);
                    setState(() => _currentIndex = index);
                    final h = hadiths[index];
                    ref
                        .read(hadithReaderNotifierProvider.notifier)
                        .saveProgress(
                          bookKey: widget.bookKey,
                          chapterNumber: widget.chapterNumber,
                          hadithIndex: index,
                          reference: h.Reference ?? '',
                        );
                  },
                  itemBuilder: (context, index) {
                    final h = hadiths[index];
                    final displayGrade = h.displayGrade;
                    final gradeColor = getGradeColor(displayGrade);

                    // Chapter navigation info
                    final nextPrev = chaptersAsync.maybeWhen(
                      data: (chapters) {
                        final currentIdx = chapters.indexWhere(
                          (c) => c['number'] == widget.chapterNumber,
                        );
                        return (
                          prev: currentIdx > 0
                              ? chapters[currentIdx - 1]['number'] as int
                              : null,
                          next: currentIdx < chapters.length - 1
                              ? chapters[currentIdx + 1]['number'] as int
                              : null,
                        );
                      },
                      orElse: () => (prev: null, next: null),
                    );

                    return Column(
                      children: [
                        // Pinned Reference and Grade Header
                        Padding(
                          padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                          child: Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            runSpacing: 6,
                            spacing: 8,
                            children: [
                              Text(
                                h.formattedReference,
                                style: TextStyle(
                                  color: context.palette.mutedInk,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.2,
                                ),
                              ),
                              if (displayGrade != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: gradeColor.withOpacity(0.08),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: gradeColor.withOpacity(0.2),
                                      width: 1,
                                    ),
                                  ),
                                  child: Text(
                                    displayGrade.toUpperCase(),
                                    style: TextStyle(
                                      color: gradeColor,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        // Scrollable Hadith Content
                        Expanded(
                          child: SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            child: Column(
                              children: [
                                HadithCard(hadith: h),
                                const SizedBox(height: 12),
                                Text(
                                  'Hadith ${index + 1} of ${hadiths.length}',
                                  style: TextStyle(
                                    color: Colors.grey.shade400,
                                    fontSize: 11,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                                if (index == 0 && nextPrev.prev != null)
                                  _buildNavButton(
                                    context,
                                    nextPrev.prev!,
                                    false,
                                  ),
                                if (index == hadiths.length - 1 &&
                                    nextPrev.next != null)
                                  _buildNavButton(
                                    context,
                                    nextPrev.next!,
                                    true,
                                  ),
                                const SizedBox(height: 40),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          );
        },
        loading: () => Center(
          child: CircularProgressIndicator(color: context.palette.emerald),
        ),
        error: (err, stack) => Center(child: Text('Error: $err')),
      ),
    );
  }

  Widget _buildNavButton(BuildContext context, int targetChapter, bool isNext) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: InkWell(
        onTap: () =>
            context.pushReplacement('/hadith/${widget.bookKey}/$targetChapter'),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 20),
          decoration: BoxDecoration(
            color: isNext
                ? const Color(0xFF007A33).withOpacity(0.05)
                : context.palette.paper,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isNext
                  ? const Color(0xFF007A33).withOpacity(0.1)
                  : context.palette.divider,
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (!isNext)
                Icon(
                  Icons.arrow_back_ios_new,
                  size: 16,
                  color: context.palette.mutedInk,
                ),
              if (!isNext) const SizedBox(width: 12),
              Column(
                children: [
                  Text(
                    isNext ? 'Next Chapter' : 'Previous Chapter',
                    style: TextStyle(
                      color: isNext
                          ? context.palette.emerald
                          : context.palette.ink,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Continue to Chapter $targetChapter',
                    style: TextStyle(
                      color: context.palette.mutedInk,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              if (isNext) const SizedBox(width: 12),
              if (isNext)
                Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: context.palette.emerald,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
