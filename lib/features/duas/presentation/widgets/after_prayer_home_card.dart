import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/continue_reading_banner.dart';
import '../../../prayer_times/domain/prayer_providers.dart';
import '../../../prayer_times/domain/prayer_schedule.dart';
import '../../domain/dua_models.dart';
import '../../domain/dua_providers.dart';
import '../../domain/duas_prefs_notifier.dart';
import '../../../../core/widgets/app_icon.dart';

const _prayers = [
  PrayerSlot.fajr,
  PrayerSlot.dhuhr,
  PrayerSlot.asr,
  PrayerSlot.maghrib,
  PrayerSlot.isha,
];

/// Home's wide card for the current after-prayer set: how many are read, or
/// that it is done, and the prayer it gives way to.
class AfterPrayerHomeCard extends ConsumerWidget {
  const AfterPrayerHomeCard({super.key, required this.kind});

  final AdhkarKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(nowProvider);
    final book = ref.watch(duaBookProvider).value;
    final progress = ref.watch(adhkarProgressProvider(kind)).value;
    if (book == null) return const SizedBox.shrink();

    final ids = book.adhkar[kind] ?? const <String>[];
    final read = progress == null
        ? 0
        : ids.where(progress.readIds.contains).length;
    final next = _prayers[(_prayers.indexOf(kind.prayer!) + 1) % 5];
    final status = ids.isNotEmpty && read >= ids.length
        ? 'Done'
        : '$read of ${ids.length}';
    return ContinueReadingBanner(
      title: kind.titleOn(now),
      subtitle: '$status · until ${next.label}',
      leading: const AppIcon(AppIcons.mosque, size: 24),
      onTap: () => context.go('/duas/adhkar/${kind.ref}'),
    );
  }
}
