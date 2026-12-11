import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/adhkar_session.dart';
import '../../domain/dua_models.dart';
import '../../domain/dua_providers.dart';
import '../../domain/duas_prefs_notifier.dart';
import '../../../hasanat/data/deed_recorder.dart';
import '../../../hasanat/data/hasanat_providers.dart';
import '../../../hasanat/domain/reading_gate.dart';
import '../../../hasanat/presentation/dwell_tracker.dart';
import '../../../prayer_times/domain/prayer_providers.dart';
import '../widgets/dua_page.dart';
import '../widgets/dua_text_sheet.dart';
import '../../../settings/counter_haptics.dart';
import '../widgets/tap_counter.dart';
import '../../../../core/theme/app_palette.dart';

/// Reads a list of duas one page at a time, with a tap counter for repeats.
/// In Morning and Evening Adhkar, progress is kept for the session.
class DuaReaderScreen extends ConsumerStatefulWidget {
  const DuaReaderScreen({super.key, required this.source, this.initialDuaId});

  final DuaListSource source;

  /// Opens on this dua when it is in the list (`?dua=<id>`).
  final String? initialDuaId;

  @override
  ConsumerState<DuaReaderScreen> createState() => _DuaReaderScreenState();
}

class _DuaReaderScreenState extends ConsumerState<DuaReaderScreen> {
  PageController? _controller;

  /// The list as it was when the page opened, so un-starring a favourite
  /// doesn't pull the page out from under the reader.
  List<Dua>? _duas;
  int _page = 0;

  /// Counters touched on this visit, by dua id.
  final Map<String, int> _left = {};

  /// True while the counter turns the page; taps then would count the wrong
  /// dua.
  bool _turning = false;

  // Hasanat: each showing of a page is a visit. A dua counts once per visit,
  // when its counter finishes, or (said once) when left after its time.
  late final DateTime Function() _clock;
  late final DwellTracker _dwell;
  late final DeedRecorder _recorder;
  TapGate? _gate;
  int? _visitPage;
  bool _visitRecorded = false;

  @override
  void initState() {
    super.initState();
    _clock = ref.read(deedClockProvider);
    _dwell = DwellTracker(_clock);
    _recorder = ref.read(deedRecorderProvider.notifier);
  }

  void _beginVisit(int index) {
    _visitPage = index;
    _visitRecorded = false;
    final duas = _duas!;
    if (index >= duas.length) {
      _gate = null;
      return;
    }
    final dua = duas[index];
    if (dua.isAction) {
      // Nothing to say, so nothing to time or record.
      _gate = null;
      return;
    }
    final read = duaReadMinimum(dua.letters);
    // A dua said once waits on the dwell timer, which leaves out time away.
    _gate = dua.repeat == 1
        ? null
        : (TapGate(tapMinimum(dua.letters))..start(_clock()));
    _dwell.show('d${dua.id}', read);
  }

  /// Ends the visit to the page on screen; a dua said once that stayed for
  /// its reading time counts. [closing]: the reader is going away, so only
  /// the deed is recorded.
  void _endVisit({bool closing = false}) {
    final index = _visitPage;
    _visitPage = null;
    final met = _dwell.leave() != null;
    final duas = _duas;
    if (index == null || duas == null || index >= duas.length) return;
    final dua = duas[index];
    if (met && !dua.isAction && dua.repeat == 1 && !_visitRecorded) {
      _visitRecorded = true;
      if (closing) {
        _recorder.recordDua(dua);
      } else {
        _earn(dua);
      }
    }
  }

  /// Records [dua]; in adhkar, also marks it earned and, once every dua of
  /// the session is earned, records the set.
  Future<void> _earn(Dua dua) async {
    await _recorder.recordDua(dua);
    final kind = _adhkar;
    if (kind == null || !mounted) return;
    final notifier = ref.read(adhkarProgressProvider(kind).notifier);
    await notifier.markEarned(dua.id);
    if (!mounted) return;
    final p = ref.read(adhkarProgressProvider(kind)).value;
    final duas = _duas;
    if (p == null || p.setRecorded || duas == null) return;
    // Actions have nothing to earn; passing them is enough.
    if (duas.every((d) => d.isAction || p.earnedIds.contains(d.id))) {
      await notifier.markSetRecorded();
      await _recorder.recordAdhkarSet(kind);
    }
  }

  /// Adhkar end on a "complete" page, so swiping past the last dua reads it.
  int get _pageCount => _duas!.length + (_adhkar == null ? 0 : 1);

  AdhkarKind? get _adhkar => switch (widget.source) {
    AdhkarSource(:final kind) => kind,
    _ => null,
  };

  @override
  void didUpdateWidget(DuaReaderScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source != widget.source ||
        oldWidget.initialDuaId != widget.initialDuaId) {
      _endVisit();
      _controller?.dispose();
      _controller = null;
      _duas = null;
      _page = 0;
      _left.clear();
    }
  }

  @override
  void dispose() {
    _endVisit(closing: true);
    _dwell.dispose();
    _controller?.dispose();
    super.dispose();
  }

  String _title(DuaBook? book) => switch (widget.source) {
    AdhkarSource(:final kind) => kind.titleOn(ref.read(nowProvider)),
    ChapterSource(:final chapterId) =>
      book?.chapters[chapterId]?.title ?? 'Duas',
    FavouritesSource() => 'Favourites',
  };

  void _open(DuaBook book, Set<String> favourites, AdhkarProgress? progress) {
    final duas = book.duasFor(widget.source, favourites: favourites);
    final ids = [for (final d in duas) d.id];
    final asked = ids.indexOf(widget.initialDuaId ?? '');
    final start = asked >= 0 ? asked : (progress?.firstUnreadIndex(ids) ?? 0);
    _duas = duas;
    _page = start;
    _controller = PageController(initialPage: start);
    _beginVisit(start);
  }

  int _leftFor(Dua dua, AdhkarProgress? progress) {
    final touched = _left[dua.id];
    if (touched != null) return touched;
    if (progress != null &&
        progress.currentId == dua.id &&
        progress.repeatsLeft != null) {
      return progress.repeatsLeft!;
    }
    return dua.repeat;
  }

  Future<void> _count(int index, AdhkarProgress? progress) async {
    if (_turning) return;
    final duas = _duas!;
    final dua = duas[index];
    if (_visitPage != index) _beginVisit(index);
    // Faster than the words can be said: the tap doesn't count.
    final inTime = dua.repeat == 1
        ? _dwell.met
        : (_gate?.accept(_clock()) ?? true);
    if (!inTime) return;
    if (ref.read(counterHapticsProvider)) HapticFeedback.lightImpact();
    var left = _leftFor(dua, progress);
    if (left <= 0) left = dua.repeat;
    left -= 1;
    setState(() => _left[dua.id] = left);

    final kind = _adhkar;
    final notifier = kind == null
        ? null
        : ref.read(adhkarProgressProvider(kind).notifier);
    if (left > 0) {
      await notifier?.setCounter(dua.id, left);
      return;
    }
    _turning = true;
    try {
      await notifier?.markRead(dua.id);
      if (!_visitRecorded) {
        _visitRecorded = true;
        await _earn(dua);
      }
      if (!mounted) return;
      if (index < _pageCount - 1) {
        await _controller!.animateToPage(
          index + 1,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    } finally {
      _turning = false;
    }
  }

  void _pageChanged(int index) {
    final kind = _adhkar;
    if (kind != null && index > _page && _page < _duas!.length) {
      ref
          .read(adhkarProgressProvider(kind).notifier)
          .markRead(_duas![_page].id);
    }
    if (index != _visitPage) {
      _endVisit();
      _beginVisit(index);
    }
    setState(() => _page = index);
  }

  void _showList(AdhkarProgress? progress) {
    final duas = _duas!;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: duas.length,
          itemBuilder: (_, i) {
            final read = progress?.readIds.contains(duas[i].id) ?? false;
            return ListTile(
              leading: Text(
                '${i + 1}',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: context.palette.mutedInk,
                ),
              ),
              title: Text(
                duas[i].english,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: read
                  ? Icon(
                      Icons.check_rounded,
                      color: Theme.of(context).colorScheme.primary,
                    )
                  : null,
              selected: i == _page,
              onTap: () {
                Navigator.of(sheetContext).pop();
                // Set first so a jump isn't taken as a swipe past.
                if (i != _visitPage) {
                  _endVisit();
                  _beginVisit(i);
                }
                setState(() => _page = i);
                _controller!.jumpToPage(i);
              },
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final kind = _adhkar;
    final bookAsync = ref.watch(duaBookProvider);
    final favouritesAsync = ref.watch(duaFavouritesProvider);
    final progressAsync = kind == null
        ? null
        : ref.watch(adhkarProgressProvider(kind));
    final fontScale = ref.watch(duaFontScaleProvider).value ?? 1.0;
    final showLatin = ref.watch(showTransliterationProvider).value ?? true;

    final book = bookAsync.value;
    final favourites = favouritesAsync.value;
    final progress = progressAsync?.value;
    final ready =
        book != null &&
        favourites != null &&
        (progressAsync == null || progress != null);
    if (ready && _duas == null) _open(book, favourites, progress);

    final duas = _duas;
    // Null on the adhkar's "complete" page.
    final current = (duas == null || _page >= duas.length) ? null : duas[_page];
    final starred = current != null && (favourites ?? {}).contains(current.id);

    final Widget body;
    if (bookAsync.hasError) {
      body = const Center(child: Text("Couldn't load duas."));
    } else if (duas == null) {
      body = Center(
        child: CircularProgressIndicator(color: theme.colorScheme.primary),
      );
    } else if (duas.isEmpty) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.source is FavouritesSource) ...[
                Icon(
                  Icons.star_border_rounded,
                  size: 48,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 16),
              ],
              Text(
                widget.source is FavouritesSource
                    ? 'No favourites yet. Tap ★ on any dua.'
                    : "Couldn't find these duas.",
                textAlign: TextAlign.center,
                style: TextStyle(color: context.palette.mutedInk),
              ),
            ],
          ),
        ),
      );
    } else {
      body = Column(
        children: [
          LinearProgressIndicator(
            value: (_page + 1).clamp(1, duas.length) / duas.length,
            minHeight: 2,
            backgroundColor: context.palette.fill,
            color: theme.colorScheme.primary,
          ),
          Expanded(
            child: Stack(
              children: [
                PageView.builder(
                  controller: _controller,
                  itemCount: _pageCount,
                  onPageChanged: _pageChanged,
                  itemBuilder: (_, i) => i < duas.length
                      ? DuaPage(
                          dua: duas[i],
                          fontScale: fontScale,
                          showEveningNote: kind == AdhkarKind.evening,
                          showTransliteration: showLatin,
                        )
                      : const _CompletePage(),
                ),
                if (current != null && !current.isAction)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 24,
                    child: Center(
                      child: TapCounter(
                        key: const ValueKey('dua-counter'),
                        total: current.repeat,
                        left: _leftFor(current, progress),
                        onTap: () => _count(_page, progress),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
    }

    return Scaffold(
      backgroundColor: context.palette.card,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Duas',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            Text(
              _title(book),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.grey,
                fontWeight: FontWeight.bold,
                height: 1.2,
              ),
            ),
          ],
        ),
        backgroundColor: context.palette.card,
        foregroundColor: context.palette.ink,
        elevation: 0,
        centerTitle: false,
        automaticallyImplyLeading: false,
        titleSpacing: 20,
        actions: [
          if (current != null) ...[
            IconButton(
              tooltip: 'Text',
              icon: Icon(Icons.text_fields_rounded, color: context.palette.ink),
              onPressed: () => showDuaTextSheet(context),
            ),
            IconButton(
              tooltip: starred ? 'Remove from favourites' : 'Add to favourites',
              icon: starred
                  ? Icon(Icons.star, color: theme.colorScheme.primary)
                  : Icon(Icons.star_border, color: context.palette.ink),
              onPressed: () =>
                  ref.read(duaFavouritesProvider.notifier).toggle(current.id),
            ),
            IconButton(
              tooltip: 'All duas',
              icon: Icon(
                Icons.format_list_bulleted_rounded,
                color: context.palette.ink,
              ),
              onPressed: () => _showList(progress),
            ),
          ],
          IconButton(
            tooltip: 'Close',
            icon: Icon(Icons.close, color: context.palette.ink, size: 24),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: body,
    );
  }
}

/// The page after the last of the adhkar.
class _CompletePage extends StatelessWidget {
  const _CompletePage();

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle_rounded, size: 48, color: primary),
            const SizedBox(height: 16),
            Text(
              'Adhkar complete. May Allah accept it.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                height: 1.6,
                color: context.palette.ink.withValues(alpha: 0.9),
              ),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: () => Navigator.of(context).maybePop(),
              child: Text('Close', style: TextStyle(color: primary)),
            ),
          ],
        ),
      ),
    );
  }
}
