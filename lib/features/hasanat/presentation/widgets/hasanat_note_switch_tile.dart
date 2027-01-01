import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/settings_tile.dart';
import '../../data/deed_recorder.dart';
import '../../../../core/widgets/app_icon.dart';

/// Settings' "Show hasanat while reading" switch; the whole row toggles it.
class HasanatNoteSwitchTile extends ConsumerWidget {
  const HasanatNoteSwitchTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final on = ref.watch(showHasanatNoteProvider);
    final notifier = ref.read(showHasanatNoteProvider.notifier);
    return SettingsTile(
      icon: AppIcons.hasanat,
      title: 'Show hasanat while reading',
      value: 'A short note when a page, dua or hadith counts',
      onTap: () => notifier.set(!on),
      trailing: Switch.adaptive(
        value: on,
        activeThumbColor: Theme.of(context).colorScheme.primary,
        onChanged: notifier.set,
      ),
    );
  }
}
