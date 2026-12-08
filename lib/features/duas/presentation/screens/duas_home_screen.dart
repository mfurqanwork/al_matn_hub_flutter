import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/dua_models.dart';
import '../../domain/dua_providers.dart';
import '../../domain/duas_prefs_notifier.dart';
import '../widgets/dua_category_card.dart';
import '../../../../core/theme/app_palette.dart';

/// Where tapping a category card goes: the adhkar reader, the only chapter,
/// or the category's chapter list.
String duaCategoryLocation(DuaCategory category) {
  final adhkar = category.adhkar;
  if (adhkar != null) return '/duas/adhkar/${adhkar.name}';
  if (category.chapterIds.length == 1) {
    return '/duas/chapter/${category.chapterIds.single}';
  }
  return '/duas/category/${category.id}';
}

/// The Duas tab: Hisnul Muslim as a grid of coloured categories.
class DuasHomeScreen extends ConsumerWidget {
  const DuasHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final book = ref.watch(duaBookProvider);
    final fontScale = ref.read(duaFontScaleProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/icons/logo.png', width: 28, height: 28),
            const SizedBox(width: 8),
            // Four actions leave little room on a 360 dp phone.
            Flexible(
              child: Text(
                'Duas',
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
        backgroundColor: context.palette.card,
        foregroundColor: context.palette.ink,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Search duas',
            icon: const Icon(Icons.search_rounded),
            onPressed: () => context.push('/duas/search'),
          ),
          IconButton(
            tooltip: 'Favourites',
            icon: const Icon(Icons.star_border_rounded),
            onPressed: () => context.push('/duas/favourites'),
          ),
          IconButton(
            tooltip: 'Smaller text',
            icon: const Icon(Icons.text_decrease_rounded),
            onPressed: fontScale.decrease,
          ),
          IconButton(
            tooltip: 'Larger text',
            icon: const Icon(Icons.text_increase_rounded),
            onPressed: fontScale.increase,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: book.when(
        data: (book) => GridView.builder(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: MediaQuery.textScalerOf(context).scale(17) > 24
                ? 1
                : 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            mainAxisExtent:
                88 + 3 * MediaQuery.textScalerOf(context).scale(17) * 1.2,
          ),
          itemCount: book.categories.length,
          itemBuilder: (context, index) {
            final category = book.categories[index];
            return DuaCategoryCard(
              category: category,
              onTap: () => context.push(duaCategoryLocation(category)),
            );
          },
        ),
        loading: () => Center(
          child: CircularProgressIndicator(color: theme.colorScheme.primary),
        ),
        error: (_, _) => const Center(child: Text("Couldn't load duas.")),
      ),
    );
  }
}
