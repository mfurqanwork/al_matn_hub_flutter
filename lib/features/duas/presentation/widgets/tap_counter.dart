import 'package:flutter/material.dart';

/// The 72 dp round counter under a dua: the repeats left, with a ring that
/// fills as they are said.
class TapCounter extends StatelessWidget {
  const TapCounter({
    super.key,
    required this.total,
    required this.left,
    required this.onTap,
  });

  final int total;
  final int left;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final done = total == 0 ? 1.0 : (total - left) / total;
    return Semantics(
      button: true,
      label: '$left of $total left. Tap to count.',
      excludeSemantics: true,
      child: Material(
        color: primary,
        shape: const CircleBorder(),
        elevation: 2,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 72,
            height: 72,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 64,
                  height: 64,
                  child: CircularProgressIndicator(
                    value: done,
                    strokeWidth: 3,
                    color: Colors.white,
                    backgroundColor: Colors.white24,
                  ),
                ),
                Text(
                  '$left',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
