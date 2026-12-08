import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/deed_recorder.dart';
import '../data/hasanat_providers.dart';
import '../domain/hasanat_format.dart';

/// Shows a short "+5,320 hasanat" note whenever a reader records a deed that
/// earns hasanat, unless the Settings switch is off. When the app comes back
/// to the foreground, today's hasanat move on if the day has changed.
class HasanatNoteListener extends ConsumerStatefulWidget {
  const HasanatNoteListener({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<HasanatNoteListener> createState() =>
      _HasanatNoteListenerState();
}

class _HasanatNoteListenerState extends ConsumerState<HasanatNoteListener> {
  late final _lifecycle = AppLifecycleListener(
    onResume: () => ref.read(currentDayProvider.notifier).refresh(),
  );

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
    return widget.child;
  }
}
