import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../duas/domain/dua_providers.dart';
import '../../data/hasanat_providers.dart';
import '../../domain/day_totals.dart';
import '../../domain/deed.dart';
import '../../domain/hasanat_format.dart';
import '../hasanat_labels.dart';
import '../widgets/hasanat_app_bar.dart';
import '../widgets/source_icon.dart';

/// Today's deeds from one source, newest first, each with how its hasanat
/// were worked out and the rule's reference.
class HasanatDeedsScreen extends ConsumerWidget {
  const HasanatDeedsScreen({super.key, required this.source});

  final DeedSource source;

  static String _title(DeedSource s) => switch (s) {
    DeedSource.quran => 'Quran today',
    DeedSource.duas => 'Duas & adhkar today',
    DeedSource.hadith => 'Hadith today',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rulesAsync = ref.watch(ruleBookProvider);
    final deedsAsync = ref.watch(deedsProvider);
    final rules = rulesAsync.value;
    final book = ref.watch(duaBookProvider).value;
    final deeds = [
      for (final d in ref.watch(todayDeedsProvider).reversed)
        if (sourceOf(d.kind) == source) d,
    ];
    final ruleById = {for (final r in rules?.rules ?? const []) r.id: r};

    final Widget body;
    if (rulesAsync.hasError || deedsAsync.hasError) {
      body = const Center(child: Text(hasanatLoadError));
    } else if (rules == null || !deedsAsync.hasValue) {
      body = Center(
        child: CircularProgressIndicator(
          color: Theme.of(context).colorScheme.primary,
        ),
      );
    } else if (deeds.isEmpty) {
      body = Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Opacity(opacity: 0.2, child: SourceIcon(source, size: 64)),
            const SizedBox(height: 16),
            const Text(
              'Nothing yet today',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
          ],
        ),
      );
    } else {
      body = ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: deeds.length,
        itemBuilder: (context, i) {
          final d = deeds[i];
          final rule = ruleById[d.rule];
          final dua = d.kind == DeedKind.dua
              ? book?.duas[d.ref.substring(1)]
              : null;
          final t = TimeOfDay.fromDateTime(d.t).format(context);
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: ListTile(
              leading: SourceIcon(source),
              title: Text(
                dua == null ? deedTitle(d) : '${deedTitle(d)} · ${dua.english}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                [
                  '$t · ${deedCalculation(d, rules)}',
                  if (rule != null) rule.reference,
                  ?dua?.reference,
                ].join('\n'),
              ),
              isThreeLine: rule != null,
              trailing: Text(
                d.h > 0 ? '+${groupThousands(d.h)}' : '+${d.n} Noor',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
          );
        },
      );
    }
    return Scaffold(appBar: hasanatAppBar(context, _title(source)), body: body);
  }
}
