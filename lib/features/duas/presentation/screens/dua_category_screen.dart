import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/settings_tile.dart';
import '../../domain/dua_providers.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/app_icon.dart';

/// The chapters of one category, for categories with more than one.
class DuaCategoryScreen extends ConsumerWidget {
  const DuaCategoryScreen({super.key, required this.categoryId});

  final String categoryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final book = ref.watch(duaBookProvider);
    final category = book.value?.categories
        .where((c) => c.id == categoryId)
        .firstOrNull;

    return Scaffold(
      backgroundColor: context.palette.paper,
      appBar: AppBar(
        title: Text(
          category?.title ?? 'Duas',
          style: theme.textTheme.titleLarge?.copyWith(
            fontFamily: 'Amiri',
            fontWeight: FontWeight.bold,
          ),
        ),
        titleSpacing: 20,
        centerTitle: false,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: Icon(Icons.close, color: context.palette.ink, size: 24),
            onPressed: () => context.pop(),
          ),
          const SizedBox(width: 8),
        ],
        backgroundColor: context.palette.card,
        foregroundColor: context.palette.ink,
        elevation: 0,
      ),
      body: book.when(
        data: (book) {
          if (category == null) {
            return const Center(child: Text("Couldn't find this category."));
          }
          final chapters = [
            for (final id in category.chapterIds) ?book.chapters[id],
          ];
          return ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: chapters.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final chapter = chapters[index];
              return SettingsTile(
                icon: AppIcons.duas,
                title: chapter.title,
                onTap: () => context.push('/duas/chapter/${chapter.id}'),
              );
            },
          );
        },
        loading: () => Center(
          child: CircularProgressIndicator(color: theme.colorScheme.primary),
        ),
        error: (_, _) => const Center(child: Text("Couldn't load duas.")),
      ),
    );
  }
}
