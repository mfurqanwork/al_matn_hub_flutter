import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/settings_tile.dart';
import '../data/update_service.dart';
import '../domain/update_controller.dart';
import '../domain/update_logic.dart';
import '../../../core/widgets/app_icon.dart';

class UpdateTile extends ConsumerWidget {
  const UpdateTile({super.key, this.banner = false});
  final bool banner;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(updateControllerProvider);
    final status = state.status;
    final version = banner ? null : ref.watch(installedVersionProvider).value;
    final title = switch (status) {
      UpdateStatus.available || UpdateStatus.storeUpdate => 'Update available',
      UpdateStatus.ready => 'Update ready',
      UpdateStatus.failed => 'Update interrupted',
      _ => 'Google Play update',
    };
    final text = switch (status) {
      UpdateStatus.unsupported => null,
      UpdateStatus.idle => 'Check Google Play for updates',
      UpdateStatus.checking => 'Checking Google Play…',
      UpdateStatus.current => 'Up to date · Tap to check again',
      UpdateStatus.unavailable => 'Couldn’t check Google Play · Tap to retry',
      UpdateStatus.storeOnly => 'Check for updates in the Play Store',
      UpdateStatus.storeUpdate => 'Open Google Play to update',
      UpdateStatus.available => 'Update with Google Play',
      UpdateStatus.prompting => 'Waiting for Google Play…',
      UpdateStatus.pending => 'Waiting for download…',
      UpdateStatus.downloading => state.downloadLabel,
      UpdateStatus.ready => 'Restart Al-Matn Hub to install',
      UpdateStatus.installing => 'Installing update…',
      UpdateStatus.failed => 'Download interrupted · Tap to retry',
    };
    final canTap = !const {
      UpdateStatus.unsupported,
      UpdateStatus.checking,
      UpdateStatus.prompting,
      UpdateStatus.downloading,
      UpdateStatus.pending,
      UpdateStatus.installing,
    }.contains(status);
    return SettingsTile(
      icon: status == UpdateStatus.ready ? AppIcons.restart : AppIcons.update,
      title: banner
          ? title
          : version == null
          ? 'Version'
          : 'Version $version',
      value: text,
      progress: status == UpdateStatus.downloading ? state.fraction : null,
      indeterminate:
          status == UpdateStatus.pending ||
          (status == UpdateStatus.downloading && state.fraction == null),
      onTap: canTap ? ref.read(updateControllerProvider.notifier).act : null,
    );
  }
}
