import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/continue_reading_banner.dart';
import '../../domain/dua_models.dart';
import '../../domain/dua_providers.dart';
import '../../domain/duas_prefs_notifier.dart';

/// Home's card for the adhkar due now: morning from Fajr to Asr, evening
/// after, with how many of today's are read.
class AdhkarHomeCard extends ConsumerWidget {
  const AdhkarHomeCard({super.key});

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
    final morning = kind == AdhkarKind.morning;
    return ContinueReadingBanner(
      background: morning ? const Color(0xFFF5EAD4) : const Color(0xFFECE5F2),
      foreground: morning ? const Color(0xFF59451D) : const Color(0xFF503B61),
      title: kind.title,
      subtitle: ids.isNotEmpty && read >= ids.length
          ? 'Done for today'
          : '$read of ${ids.length}',
      leading: SvgPicture.asset('assets/images/dua_categories/${kind.name}.svg',
        width: 48, height: 36, excludeFromSemantics: true,
        colorFilter: ColorFilter.mode(morning ? const Color(0xFF795C24) : const Color(0xFF614878), BlendMode.srcIn)),
      onTap: () => context.go('/duas/adhkar/${kind.name}'),
    );
  }
}
