import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/settings_tile.dart';
import '../domain/update_controller.dart';
import '../domain/update_logic.dart';

/// Settings' "Version 1.0.0" row: checks for, downloads and installs updates.
/// Where updates are off (not Android, or a debug build) it only shows the
/// version.
class UpdateTile extends ConsumerWidget {
  const UpdateTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(updateControllerProvider);
    final version = ref.watch(installedVersionProvider).value;
    final controller = ref.read(updateControllerProvider.notifier);
    return SettingsTile(
      icon: Icons.system_update_rounded,
      title: version == null ? 'Version' : 'Version $version',
      value: switch (state) {
        UpdateUnsupported() => null,
        UpdateIdle() => 'Tap to check for updates',
        UpdateChecking() => 'Checking for updates…',
        UpdateUpToDate() => "You're up to date",
        UpdateAvailable(:final release) =>
          'Version ${release.version} is available — tap to update',
        UpdateDownloading(:final release, :final percent) => downloadLabel(
          percent,
          release.apkSize,
        ),
        UpdateInstalling() => 'Opening the installer…',
        UpdateFailed(:final message, :final release) =>
          release == null ? message : '$message — tap to try again',
      },
      progress: switch (state) {
        UpdateDownloading(:final percent) => percent / 100,
        _ => null,
      },
      onTap: switch (state) {
        UpdateUnsupported() || UpdateChecking() || UpdateDownloading() => null,
        UpdateAvailable() || UpdateFailed(release: _?) => controller.install,
        _ => controller.check,
      },
    );
  }
}
