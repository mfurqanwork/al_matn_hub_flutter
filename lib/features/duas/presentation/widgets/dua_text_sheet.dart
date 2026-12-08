import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/duas_prefs_notifier.dart';

/// The reader's text settings: size, and whether the transliteration shows.
Future<void> showDuaTextSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (_) => const SafeArea(child: _DuaTextSheet()),
  );
}

class _DuaTextSheet extends ConsumerWidget {
  const _DuaTextSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final primary = Theme.of(context).colorScheme.primary;
    final scale = ref.watch(duaFontScaleProvider).value ?? 1.0;
    final showLatin = ref.watch(showTransliterationProvider).value ?? true;
    final fontScale = ref.read(duaFontScaleProvider.notifier);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListTile(
          title: const Text('Text size'),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Smaller text',
                icon: const Icon(Icons.remove_rounded),
                onPressed: scale <= DuaFontScaleNotifier.min
                    ? null
                    : fontScale.decrease,
              ),
              SizedBox(
                width: 48,
                child: Text(
                  '${(scale * 100).round()}%',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              IconButton(
                tooltip: 'Larger text',
                icon: const Icon(Icons.add_rounded),
                onPressed: scale >= DuaFontScaleNotifier.max
                    ? null
                    : fontScale.increase,
              ),
            ],
          ),
        ),
        SwitchListTile.adaptive(
          title: const Text('Transliteration'),
          subtitle: const Text('The Arabic in Latin letters'),
          value: showLatin,
          activeThumbColor: primary,
          onChanged: ref.read(showTransliterationProvider.notifier).set,
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}
