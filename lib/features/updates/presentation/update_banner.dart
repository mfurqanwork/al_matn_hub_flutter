import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/continue_reading_banner.dart';
import '../domain/update_controller.dart';
import '../domain/update_logic.dart';

/// Home's "Update available" card, shown above the next-prayer card while an
/// update is available, downloading, or failed and can be retried. Includes its own gap below, so Home
/// keeps its spacing when there is nothing to show.
class UpdateBanner extends ConsumerWidget {
  const UpdateBanner({super.key});

  static const _icon = Icon(
    Icons.system_update_rounded,
    color: Colors.white,
    size: 24,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(updateControllerProvider);
    final (release, subtitle) = switch (state) {
      UpdateAvailable(:final release) => (
        release,
        'Tap to download and install',
      ),
      UpdateDownloading(:final release, :final percent) => (
        release,
        downloadLabel(percent, release.apkSize),
      ),
      UpdateFailed(:final release?, :final message) => (
        release,
        '$message — tap to try again',
      ),
      _ => (null, ''),
    };
    if (release == null) return const SizedBox.shrink();
    return Column(
      children: [
        ContinueReadingBanner(
          background: Theme.of(context).colorScheme.primary,
          foreground: Colors.white,
          title: 'Update available · Version ${release.version}',
          subtitle: subtitle,
          leading: _icon,
          onTap: () => ref.read(updateControllerProvider.notifier).install(),
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}
