import 'package:flutter/material.dart';
import '../../data/models/hadith_model.dart';

class HadithCard extends StatelessWidget {
  final Hadith hadith;

  const HadithCard({super.key, required this.hadith});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final english = hadith.cleanEnglish;
    final arabic = Text(
      hadith.cleanArabic,
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.start,
      style: theme.textTheme.bodyLarge?.copyWith(
        fontFamily: 'Amiri',
        fontSize: 23,
        height: 1.9,
      ),
    );
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 0,
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Reference info
            if (hadith.In_book_reference != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: Text(
                  hadith.In_book_reference!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontStyle: FontStyle.italic,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),

            if (english.isNotEmpty) ...[
              Text(
                english,
                style: theme.textTheme.bodyLarge?.copyWith(height: 1.55),
              ),
              if (hadith.cleanArabic.isNotEmpty)
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                  title: const Text('Arabic text'),
                  children: [arabic],
                ),
            ] else ...[
              arabic,
              const SizedBox(height: 12),
              Text(
                'English translation unavailable',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
