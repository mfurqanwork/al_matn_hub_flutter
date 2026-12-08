import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/compact_banner_tile.dart';
import '../../../../core/widgets/continue_reading_banner.dart';
import '../../domain/dua_models.dart';
import '../../domain/dua_providers.dart';
import '../../domain/duas_prefs_notifier.dart';

/// Home's card for the adhkar due now: morning from Fajr to Asr, evening
/// after, with how many of today's are read.
class AdhkarHomeCard extends ConsumerWidget {
  const AdhkarHomeCard({super.key, this.compact = false});

  /// A half-width tile for Home's grid instead of the wide banner.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kind = ref.watch(currentAdhkarProvider);
    final book = ref.watch(duaBookProvider).value;
    final progress = ref.watch(adhkarProgressProvider(kind)).value;
    if (book == null) return const SizedBox.shrink();

    final ids = book.adhkar[kind] ?? const <String>[];
    final read = progress == null
        ? 0
        : ids.where(progress.readIds.contains).length;
    final subtitle = ids.isNotEmpty && read >= ids.length
        ? 'Done for today'
        : '$read of ${ids.length}';
    final icon = kind == AdhkarKind.morning
        ? Icons.wb_sunny_rounded
        : Icons.nights_stay_rounded;
    void open() => context.go('/duas/adhkar/${kind.ref}');
    if (compact) {
      return CompactBannerTile(
        title: kind.title,
        subtitle: subtitle,
        icon: Icon(icon, color: Colors.white, size: 18),
        onTap: open,
      );
    }
    return ContinueReadingBanner(
      title: kind.title,
      subtitle: subtitle,
      leading: Icon(icon, color: Colors.white, size: 24),
      onTap: open,
    );
  }
}
