import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/settings_tile.dart';
import '../../domain/dua_providers.dart';
import '../../domain/dua_search.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/app_icon.dart';

/// Finds duas by English, Arabic (diacritics ignored) or chapter title.
class DuaSearchScreen extends ConsumerStatefulWidget {
  const DuaSearchScreen({super.key});

  @override
  ConsumerState<DuaSearchScreen> createState() => _DuaSearchScreenState();
}

class _DuaSearchScreenState extends ConsumerState<DuaSearchScreen> {
  String _query = '';

  /// A result's line: the English, cut at a word near [max] characters.
  static String _snippet(String text, [int max = 90]) {
    if (text.length <= max) return text;
    final cut = text.lastIndexOf(' ', max);
    return '${text.substring(0, cut > 0 ? cut : max)}…';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final book = ref.watch(duaBookProvider);

    return Scaffold(
      backgroundColor: context.palette.paper,
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/icons/logo.png', width: 28, height: 28),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'Search Duas',
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontFamily: 'Amiri',
                  fontWeight: FontWeight.bold,
                ),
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
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(width: 8),
        ],
        backgroundColor: context.palette.card,
        foregroundColor: context.palette.ink,
        elevation: 0,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: TextField(
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Search duas...',
                hintStyle: TextStyle(color: Colors.grey.shade400),
                prefixIcon: Padding(
                  padding: const EdgeInsets.all(14.0),
                  child: Image.asset(
                    'assets/icons/ic_search.png',
                    width: 24,
                    height: 24,
                  ),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: context.palette.fill,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
              ),
              onChanged: (q) => setState(() => _query = q),
            ),
          ),
          Expanded(
            child: book.when(
              data: (book) {
                if (_query.trim().length < 2) return const SizedBox.shrink();
                final results = searchDuas(book, _query);
                if (results.isEmpty) {
                  return Center(
                    child: Text(
                      'No duas found',
                      style: TextStyle(color: context.palette.mutedInk),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  itemCount: results.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final dua = results[i];
                    return SettingsTile(
                      icon: AppIcons.duas,
                      title: _snippet(dua.english),
                      value: book.chapters[dua.chapterId]?.title,
                      onTap: () => context.push(
                        '/duas/chapter/${dua.chapterId}?dua=${dua.id}',
                      ),
                    );
                  },
                );
              },
              loading: () => Center(
                child: CircularProgressIndicator(
                  color: theme.colorScheme.primary,
                ),
              ),
              error: (_, _) => const Center(child: Text("Couldn't load duas.")),
            ),
          ),
        ],
      ),
    );
  }
}
