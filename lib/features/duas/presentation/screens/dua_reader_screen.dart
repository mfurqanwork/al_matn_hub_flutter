import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/adhkar_session.dart';
import '../../domain/dua_models.dart';
import '../../domain/dua_providers.dart';
import '../../domain/duas_prefs_notifier.dart';
import '../widgets/dua_page.dart';
import '../widgets/tap_counter.dart';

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

  AdhkarKind? get _adhkar => switch (widget.source) {
    AdhkarSource(:final kind) => kind,
    _ => null,
  };

  @override
  void didUpdateWidget(DuaReaderScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source != widget.source ||
        oldWidget.initialDuaId != widget.initialDuaId) {
      _controller?.dispose();
      _controller = null;
      _duas = null;
      _page = 0;
      _left.clear();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  String _title(DuaBook? book) => switch (widget.source) {
    AdhkarSource(:final kind) => kind.title,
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
    final duas = _duas!;
    final dua = duas[index];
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
    HapticFeedback.lightImpact();
    await notifier?.markRead(dua.id);
    if (!mounted) return;
    if (index < duas.length - 1) {
      await _controller!.animateToPage(
        index + 1,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    } else if (kind != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Adhkar complete. May Allah accept it.'),
          ),
        );
    }
  }

  void _pageChanged(int index) {
    final kind = _adhkar;
    if (kind != null && index > _page) {
      ref
          .read(adhkarProgressProvider(kind).notifier)
          .markRead(_duas![_page].id);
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
                  color: Colors.grey.shade600,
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

    final book = bookAsync.value;
    final favourites = favouritesAsync.value;
    final progress = progressAsync?.value;
    final ready =
        book != null &&
        favourites != null &&
        (progressAsync == null || progress != null);
    if (ready && _duas == null) _open(book, favourites, progress);

    final duas = _duas;
    final current = (duas == null || duas.isEmpty) ? null : duas[_page];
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
          child: Text(
            widget.source is FavouritesSource
                ? 'No favourites yet. Tap ★ on any dua.'
                : "Couldn't find these duas.",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade600),
          ),
        ),
      );
    } else {
      body = Column(
        children: [
          LinearProgressIndicator(
            value: (_page + 1) / duas.length,
            minHeight: 2,
            backgroundColor: Colors.grey.shade100,
            color: theme.colorScheme.primary,
          ),
          Expanded(
            child: Stack(
              children: [
                PageView.builder(
                  controller: _controller,
                  itemCount: duas.length,
                  onPageChanged: _pageChanged,
                  itemBuilder: (_, i) => DuaPage(
                    dua: duas[i],
                    fontScale: fontScale,
                    showEveningNote: kind == AdhkarKind.evening,
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 24,
                  child: Center(
                    child: TapCounter(
                      key: const ValueKey('dua-counter'),
                      total: current!.repeat,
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
      backgroundColor: Colors.white,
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
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1A1A1A),
        elevation: 0,
        centerTitle: false,
        automaticallyImplyLeading: false,
        titleSpacing: 20,
        actions: [
          if (current != null) ...[
            IconButton(
              tooltip: starred ? 'Remove from favourites' : 'Add to favourites',
              icon: starred
                  ? Icon(Icons.star, color: theme.colorScheme.primary)
                  : const Icon(Icons.star_border, color: Colors.black),
              onPressed: () =>
                  ref.read(duaFavouritesProvider.notifier).toggle(current.id),
            ),
            IconButton(
              tooltip: 'All duas',
              icon: const Icon(
                Icons.format_list_bulleted_rounded,
                color: Colors.black,
              ),
              onPressed: () => _showList(progress),
            ),
          ],
          IconButton(
            tooltip: 'Close',
            icon: const Icon(Icons.close, color: Colors.black, size: 24),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: body,
    );
  }
}
