import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/update_controller.dart';
import '../domain/update_logic.dart';
import 'update_tile.dart';

class UpdateBanner extends ConsumerWidget {
  const UpdateBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(updateControllerProvider.select((s) => s.status));
    if (!const {
      UpdateStatus.available,
      UpdateStatus.storeUpdate,
      UpdateStatus.failed,
      UpdateStatus.pending,
      UpdateStatus.downloading,
      UpdateStatus.ready,
      UpdateStatus.installing,
      UpdateStatus.prompting,
    }.contains(status)) {
      return const SizedBox.shrink();
    }
    return const Padding(
      padding: EdgeInsets.only(bottom: 12),
      child: UpdateTile(banner: true),
    );
  }
}
