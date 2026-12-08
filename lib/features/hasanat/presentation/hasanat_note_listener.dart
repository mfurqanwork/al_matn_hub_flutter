import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/deed_recorder.dart';
import '../domain/hasanat_format.dart';

/// Shows a short "+5,320 hasanat" note whenever a reader records a deed that
/// earns hasanat, unless the Settings switch is off.
class HasanatNoteListener extends ConsumerWidget {
  const HasanatNoteListener({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(deedRecorderProvider, (_, award) {
      if (award == null || award.hasanat <= 0) return;
      if (!ref.read(showHasanatNoteProvider)) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('+${groupThousands(award.hasanat)} hasanat'),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(milliseconds: 1500),
          ),
        );
    });
    return child;
  }
}
