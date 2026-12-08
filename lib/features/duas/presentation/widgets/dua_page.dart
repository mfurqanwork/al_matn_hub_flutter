import 'package:flutter/material.dart';

import '../../domain/dua_models.dart';
import '../../../../core/theme/app_palette.dart';

/// One dua: its note, Arabic, transliteration when asked for, the book's
/// evening note when asked for, English, and its reference. Scrolls on its own and leaves room for the
/// counter below.
class DuaPage extends StatelessWidget {
  const DuaPage({
    super.key,
    required this.dua,
    required this.fontScale,
    this.showEveningNote = false,
    this.showTransliteration = true,
  });

  final Dua dua;
  final double fontScale;
  final bool showEveningNote;
  final bool showTransliteration;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final note = showEveningNote ? dua.eveningNote : null;
    final instruction = dua.note;
    final reference = dua.reference;
    final latin = showTransliteration ? dua.transliteration : null;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 112),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (instruction != null) ...[
            Text(
              instruction,
              style: TextStyle(
                fontSize: 14 * fontScale,
                height: 1.5,
                fontStyle: FontStyle.italic,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
          ],
          Text(
            dua.arabic,
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontFamily: 'Amiri',
              fontSize: 26 * fontScale,
              height: 1.9,
              color: theme.colorScheme.onSurface,
            ),
          ),
          if (dua.repeat > 1)
            Text(
              '[${dua.repeat}x]',
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 15 * fontScale,
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.primary,
              ),
            ),
          if (latin != null) ...[
            const SizedBox(height: 12),
            Text(
              latin,
              style: TextStyle(
                fontSize: 17 * fontScale,
                height: 1.6,
                fontStyle: FontStyle.italic,
                color: context.palette.mutedInk,
              ),
            ),
          ],
          if (note != null) ...[
            const SizedBox(height: 8),
            Text(
              note,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 14 * fontScale,
                fontStyle: FontStyle.italic,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            '✿✿✿',
            textAlign: TextAlign.center,
            style: TextStyle(color: theme.colorScheme.primary, fontSize: 16),
          ),
          const SizedBox(height: 16),
          Text(
            dua.english,
            style: TextStyle(
              fontSize: 17 * fontScale,
              height: 1.6,
              color: theme.colorScheme.onSurface,
            ),
          ),
          if (reference != null) ...[
            const SizedBox(height: 24),
            const Text(
              'References',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              reference,
              style: TextStyle(
                fontSize: 14,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
