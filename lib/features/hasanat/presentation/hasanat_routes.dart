import 'package:go_router/go_router.dart';

import '../domain/day_totals.dart';
import 'screens/hasanat_deeds_screen.dart';
import 'screens/hasanat_screen.dart';

/// `/hasanat`, and `/hasanat/deeds?source=quran|duas|hadith` for today's
/// deeds from one source.
final hasanatRoute = GoRoute(
  path: '/hasanat',
  builder: (context, state) => const HasanatScreen(),
  routes: [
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
