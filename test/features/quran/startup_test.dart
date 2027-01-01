import 'dart:async';

import 'package:al_matn_hub_flutter/features/notifications/data/notification_gateway.dart';
import 'package:al_matn_hub_flutter/features/quran/presentation/screens/quran_reader_screen.dart';
import 'package:al_matn_hub_flutter/features/quran/presentation/screens/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:qcf_quran_plus/qcf_quran_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Launch extends NoopNotificationGateway {
  _Launch(this.route);
  final Future<String?> Function() route;
  @override
  Future<String?> launchRoute() => route();
}

void main() {
  for (final scenario in ['ordinary', 'tap', 'timeout', 'error']) {
    testWidgets('startup bypasses page fonts on $scenario', (tester) async {
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const SplashScreen()),
          GoRoute(path: '/home', builder: (_, _) => const Text('Home')),
          GoRoute(
            path: '/prayer-times',
            builder: (_, _) => const Text('Prayers'),
          ),
        ],
      );
      addTearDown(router.dispose);
      final requests = <int>[];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            pageFontProvider.overrideWith((ref, page) async {
              requests.add(page);
            }),
            notificationGatewayProvider.overrideWithValue(
              _Launch(
                () async => switch (scenario) {
                  'tap' => '/prayer-times',
                  'timeout' => Completer<String?>().future,
                  'error' => throw Exception(),
                  _ => null,
                },
              ),
            ),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pump();
      if (scenario == 'timeout') await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text(scenario == 'tap' ? 'Prayers' : 'Home'), findsOneWidget);
      expect(requests, isEmpty);
    });
  }

  testWidgets('a pending page is never painted with fallback glyphs', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final requests = <int>[];
    final load = Completer<void>();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          pageFontProvider.overrideWith((ref, page) {
            requests.add(page);
            return load.future;
          }),
        ],
        child: const MaterialApp(home: QuranReaderScreen(initialPage: 604)),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(requests, [604]);
    expect(find.byType(QuranSinglePageWidget), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    load.complete();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
