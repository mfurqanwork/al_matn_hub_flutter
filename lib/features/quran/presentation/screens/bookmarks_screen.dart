import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:al_matn_hub_flutter/features/quran/presentation/providers/quran_reader_notifier.dart';
import 'package:al_matn_hub_flutter/core/utils/quran_helpers.dart';
import 'package:al_matn_hub_flutter/features/hadith/data/models/hadith_model.dart';
import 'package:al_matn_hub_flutter/features/hadith/domain/providers/hadith_providers.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/app_icon.dart';

enum BookmarkSection { quran, hadith }

class BookmarksScreen extends ConsumerWidget {
  const BookmarksScreen({super.key, this.section});

  final BookmarkSection? section;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    Widget quranBookmarks() => ref
        .watch(quranReaderNotifierProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Error: $e')),
          data: (reader) =>
              _buildQuranBookmarks(context, ref, reader.bookmarks),
        );
    Widget hadithBookmarks() => ref
        .watch(hadithReaderNotifierProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Error: $e')),
          data: (reader) =>
              _buildHadithBookmarks(context, ref, reader.bookmarks),
        );
    if (section != null) {
      final isQuran = section == BookmarkSection.quran;
      return Scaffold(
        appBar: AppBar(
          title: Text(isQuran ? 'Quran bookmarks' : 'Hadith bookmarks'),
        ),
        body: isQuran ? quranBookmarks() : hadithBookmarks(),
      );
    }

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset('assets/icons/logo.png', width: 28, height: 28),
              const SizedBox(width: 8),
              Text(
                'Bookmarks',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontFamily: 'Amiri',
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          centerTitle: false,
          automaticallyImplyLeading: false,
          titleSpacing: 20,
          actions: [
            IconButton(
              tooltip: 'Close',
              icon: Icon(Icons.close, color: context.palette.ink, size: 24),
              onPressed: () =>
                  context.canPop() ? context.pop() : context.go('/home'),
            ),
            const SizedBox(width: 8),
          ],
          bottom: TabBar(
            indicatorColor: context.palette.emerald,
            labelColor: context.palette.emerald,
            unselectedLabelColor: Colors.grey,
            tabs: [
              Tab(text: 'Quran'),
              Tab(text: 'Hadith'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Quran Bookmarks
            quranBookmarks(),
            // Hadith Bookmarks
            hadithBookmarks(),
          ],
        ),
      ),
    );
  }

  Widget _buildQuranBookmarks(
    BuildContext context,
    WidgetRef ref,
    List<int> bookmarks,
  ) {
    if (bookmarks.isEmpty) return _buildEmptyState('No Quran bookmarks yet');

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: bookmarks.length,
      itemBuilder: (context, index) {
        final page = bookmarks[index];
        final label = pageOverlayLabel(page);
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListTile(
            leading: _buildIndexCircle(context, index + 1),
            title: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text('Page $page'),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: () => ref
                  .read(quranReaderNotifierProvider.notifier)
                  .toggleBookmark(page),
            ),
            onTap: () => context.push('/quran/reader?page=$page'),
          ),
        );
      },
    );
  }

  Widget _buildHadithBookmarks(
    BuildContext context,
    WidgetRef ref,
    List<Hadith> bookmarks,
  ) {
    if (bookmarks.isEmpty) return _buildEmptyState('No Hadith bookmarks yet');

    final bookTitles = {
      'bukhari': 'Sahih al-Bukhari',
      'muslim': 'Sahih Muslim',
      'abu_dawud': 'Sunan Abi Dawud',
      'tirmidhi': 'Jami\' at-Tirmidhi',
      'nasai': 'Sunan an-Nasa\'i',
      'ibn_majah': 'Sunan Ibn Majah',
    };

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: bookmarks.length,
      itemBuilder: (context, index) {
        final h = bookmarks[index];
        final bookKey =
            bookTitles.entries
                .where((entry) => entry.value == h.Book.replaceAll('`', "'"))
                .firstOrNull
                ?.key ??
            h.Book.toLowerCase();
        final bookName = bookTitles[bookKey] ?? h.Book;
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListTile(
            leading: _buildIndexCircle(context, index + 1),
            title: Text(
              bookName,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              'Chapter ${h.Chapter_Number} Â· ${h.formattedReference}',
            ),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: () => ref
                  .read(hadithReaderNotifierProvider.notifier)
                  .toggleBookmark(h),
            ),
            onTap: () => context.push(
              Uri(
                path: '/hadith/$bookKey/${h.Chapter_Number}',
                queryParameters: {if (h.Reference != null) 'ref': h.Reference!},
              ).toString(),
            ),
          ),
        );
      },
    );
  }

  Widget _buildIndexCircle(BuildContext context, int index) {
    return CircleAvatar(
      backgroundColor: const Color(0xFF007A33).withValues(alpha: 0.1),
      child: Text(
        '$index',
        style: TextStyle(
          color: context.palette.emerald,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildEmptyState(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Opacity(
            opacity: 0.35,
            child: AppIcon(AppIcons.bookmark, size: 64),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: const TextStyle(fontSize: 16, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}
