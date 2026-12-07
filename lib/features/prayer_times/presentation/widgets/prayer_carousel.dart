import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/continue_reading_banner.dart';
import '../../domain/prayer_providers.dart';
import '../../domain/prayer_schedule.dart';
import '../../domain/prayer_settings.dart';
import 'location_setup_sheet.dart';

/// Home's prayer cards: the next time with a countdown ring, then the times
/// after it, swiped sideways. Invites the user to set a location until one is.
class PrayerCarousel extends ConsumerStatefulWidget {
  const PrayerCarousel({super.key});

  @override
  ConsumerState<PrayerCarousel> createState() => _PrayerCarouselState();
}

class _PrayerCarouselState extends ConsumerState<PrayerCarousel> {
  // Kept across rebuilds: the clock rebuilds this every second, and a new
  // controller would throw the user back to the first card.
  final _controller = PageController(viewportFraction: 0.86);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final location = ref.watch(prayerSettingsProvider).value?.location;
    final upcoming = ref.watch(upcomingTimesProvider);

    if (location == null || upcoming == null) {
      return ContinueReadingBanner(
        title: 'Prayer Times',
        subtitle: 'Tap to set your location',
        leading: const Icon(
          Icons.mosque_rounded,
          color: Colors.white,
          size: 24,
        ),
        onTap: () => showLocationSetupSheet(context, ref),
      );
    }
    if (upcoming.isEmpty) return const SizedBox.shrink();

    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
    return SizedBox(
      // 176 at normal text size: 20 padding, the badge, name and time, and
      // the shadow's 8 below.
      height: 40 + 136 * scale,
      child: PageView.builder(
        controller: _controller,
        padEnds: false,
        itemCount: upcoming.length,
        itemBuilder: (context, i) => Padding(
          padding: const EdgeInsets.only(right: 8, bottom: 8),
          child: _Card(
            onTap: () => context.push('/prayer-times'),
            child: i == 0 ? _NextCard(upcoming.first) : _LaterCard(upcoming[i]),
          ),
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child, required this.onTap});

  final Widget child;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shadowColor: Colors.black26,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: Colors.grey.shade100),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(20), child: child),
      ),
    );
  }
}

String _clock(BuildContext context, DateTime t) =>
    TimeOfDay.fromDateTime(t).format(context);

/// `-01:05:09` until [d] runs out.
String _countdown(Duration d) {
  if (d.isNegative) d = Duration.zero;
  String two(int n) => n.toString().padLeft(2, '0');
  return '-${two(d.inHours)}:${two(d.inMinutes.remainder(60))}:'
      '${two(d.inSeconds.remainder(60))}';
}

class _NextCard extends ConsumerWidget {
  const _NextCard(this.next);

  final UpcomingTime next;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final now = ref.watch(nowProvider);
    final total = next.time.difference(next.previous).inSeconds;
    final elapsed = now.difference(next.previous).inSeconds;
    final progress = total <= 0 ? 0.0 : (elapsed / total).clamp(0.0, 1.0);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Next',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                next.slot.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A1A),
                ),
              ),
              Text(
                _clock(context, next.time),
                style: TextStyle(fontSize: 18, color: Colors.grey.shade800),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        SizedBox.square(
          dimension: 96,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CircularProgressIndicator(
                value: progress,
                strokeWidth: 6,
                strokeCap: StrokeCap.round,
                color: theme.colorScheme.primary,
                backgroundColor: Colors.grey.shade200,
              ),
              Center(
                child: FittedBox(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      _countdown(next.time.difference(now)),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1A1A1A),
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LaterCard extends StatelessWidget {
  const _LaterCard(this.time);

  final UpcomingTime time;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          time.slot.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: Colors.grey.shade500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _clock(context, time.time),
          style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
        ),
      ],
    );
  }
}
