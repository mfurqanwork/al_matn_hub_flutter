import 'dart:io';
import 'package:al_matn_hub_flutter/features/hasanat/data/deed_store.dart';
import 'package:al_matn_hub_flutter/features/hasanat/data/hasanat_providers.dart';
import 'package:al_matn_hub_flutter/features/hasanat/data/reward_providers.dart';
import 'package:al_matn_hub_flutter/features/hasanat/domain/deed.dart';
import 'package:al_matn_hub_flutter/features/hasanat/presentation/reward_listener.dart';
import 'package:al_matn_hub_flutter/features/hasanat/presentation/hasanat_routes.dart';
import 'package:al_matn_hub_flutter/features/duas/domain/dua_providers.dart';
import 'package:al_matn_hub_flutter/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../duas/dua_fixture.dart';
import 'deed_store_test.dart' show price, rules;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('each reward can be decoded offline', () async {
    for (final file in Directory(
      'assets/rewards',
    ).listSync().whereType<File>()) {
      final info = await vg.loadPicture(
        SvgStringLoader(file.readAsStringSync()),
        null,
      );
      expect(info.size.width, greaterThan(0));
      info.picture.dispose();
    }
  });
  for (final brightness in Brightness.values) {
    testWidgets('shop, equip and view an earned badge in $brightness', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final store = MemoryDeedStore();
      await store.setRulesVersion(rules.version);
      final date = DateTime(2026, 12, 12, 9);
      for (var i = 1; i <= 30; i++) {
        await store.add(price(DeedKind.quranPage, 'p$i', date, units: 500));
      }
      final router = GoRouter(
        initialLocation: '/hasanat',
        routes: [
          ShellRoute(
            builder: (_, _, child) => RewardListener(child: child),
            routes: [hasanatRoute],
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            deedStoreProvider.overrideWithValue(store),
            deedClockProvider.overrideWithValue(() => date),
            ruleBookProvider.overrideWith((ref) async => rules),
            duaBookProvider.overrideWith((ref) async => smallBook()),
          ],
          child: MaterialApp.router(
            theme: appTheme(brightness),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final c = ProviderScope.containerOf(
        tester.element(find.byType(RewardListener)),
      );
      expect(c.read(rewardsProvider).earned['pages30'], '2026-12-12');
      await tester.tap(find.text('Noor shop'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Jade lattice'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buy for 50 Noor'));
      await tester.pumpAndSettle();
      expect(c.read(balanceProvider), 40);
      await tester.tap(find.text('Equip'));
      await tester.pumpAndSettle();
      expect(c.read(rewardsProvider).avatar, 'jade');
      router.pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text('My profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Quran reader').first);
      await tester.pumpAndSettle();
      expect(find.text('Earned 2026-12-12'), findsOneWidget);
    });
  }
}
