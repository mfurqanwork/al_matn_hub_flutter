import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../data/deed_recorder.dart';
import '../data/hasanat_providers.dart';
import '../domain/hasanat_format.dart';

/// Shows a short "+5,320 hasanat" pill whenever a reader records a deed that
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
      final screen = MediaQuery.sizeOf(context).width;
      final side = (screen - math.min(screen * 0.55, 260)) / 2;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: _HasanatPill(hasanat: award.hasanat),
            behavior: SnackBarBehavior.floating,
            backgroundColor: Colors.transparent,
            elevation: 0,
            padding: EdgeInsets.zero,
            margin: EdgeInsets.fromLTRB(side, 0, side, 16),
            duration: const Duration(milliseconds: 1500),
          ),
        );
    });
    return widget.child;
  }
}

/// The note itself: emerald with a gold rim, the hasanat star and the
/// amount in gold.
class _HasanatPill extends StatelessWidget {
  const _HasanatPill({required this.hasanat});

  final int hasanat;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      key: const ValueKey('hasanat-pill'),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF004D1F), Color(0xFF00662A)],
        ),
        border: Border.all(color: const Color(0xFFD4AF37), width: 1.5),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SvgPicture.asset(
                'assets/icons/hasanat.svg',
                width: 24,
                height: 24,
              ),
              const SizedBox(width: 8),
              Text(
                '+${groupThousands(hasanat)}',
                style: const TextStyle(
                  color: Color(0xFFF3D488),
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 6),
              const Text(
                'hasanat',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
