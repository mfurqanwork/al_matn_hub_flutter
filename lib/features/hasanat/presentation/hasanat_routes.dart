import 'package:go_router/go_router.dart';

import '../domain/day_totals.dart';
import 'screens/hasanat_deeds_screen.dart';
import 'screens/hasanat_screen.dart';
import 'screens/rewards_screen.dart';

/// `/hasanat`, and `/hasanat/deeds?source=quran|duas|hadith` for today's
/// deeds from one source.
final hasanatRoute = GoRoute(
  path: '/hasanat',
  builder: (context, state) => const HasanatScreen(),
  routes: [
    GoRoute(path: 'profile', builder: (_, _) => const RewardsScreen()),
    GoRoute(path: 'shop', builder: (_, _) => const RewardsScreen(shop: true)),
    GoRoute(
      path: 'deeds',
      builder: (context, state) => HasanatDeedsScreen(
        source:
            DeedSource.values
                .where((s) => s.name == state.uri.queryParameters['source'])
                .firstOrNull ??
            DeedSource.quran,
      ),
    ),
  ],
);
