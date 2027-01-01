import 'package:al_matn_hub_flutter/features/updates/data/update_service.dart';
import 'package:al_matn_hub_flutter/features/updates/domain/update_controller.dart';
import 'package:al_matn_hub_flutter/features/updates/domain/update_logic.dart';
import 'package:al_matn_hub_flutter/features/updates/presentation/update_banner.dart';
import 'package:al_matn_hub_flutter/features/updates/presentation/update_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'update_controller_test.dart' show FakePlay;

void main() {
  for (final banner in [true, false]) {
    testWidgets(
      'Play update flow on ${banner ? "Home" : "Settings"} at large text',
      (tester) async {
        final play = FakePlay();
        addTearDown(play.events.close);
        final c = ProviderContainer(
          overrides: [
            updateServiceProvider.overrideWithValue(play),
            installedVersionProvider.overrideWith((_) async => '1.9.0'),
          ],
        );
        addTearDown(c.dispose);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: c,
            child: MaterialApp(
              home: Scaffold(
                body: MediaQuery(
                  data: const MediaQueryData(
                    textScaler: TextScaler.linear(1.6),
                  ),
                  child: SizedBox(
                    width: 320,
                    child: banner ? const UpdateBanner() : const UpdateTile(),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        if (!banner) expect(find.text('Version 1.9.0'), findsOneWidget);
        await c.read(updateControllerProvider.notifier).check();
        await tester.pumpAndSettle();
        await tester.tap(find.text('Update with Google Play'));
        play.prompt.complete(const UpdateState(UpdateStatus.pending));
        await tester.pump();
        await tester.pump();
        double? progress() => tester
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .value;
        expect(progress(), isNull);
        play.events.add(
          const UpdateState(
            UpdateStatus.downloading,
            bytes: 4500000,
            total: 10000000,
          ),
        );
        await tester.pump();
        expect(progress(), .45);
        expect(find.text('Downloading 45% · 4.5 of 10.0 MB'), findsOneWidget);
        play.events.add(const UpdateState(UpdateStatus.ready));
        await tester.pumpAndSettle();
        expect(find.byType(LinearProgressIndicator), findsNothing);
        await tester.tap(find.text('Restart Al-Matn Hub to install'));
        expect(play.restarts, 1);
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets('no false Home notice when Play is unavailable', (tester) async {
    final play = FakePlay()..offline = true;
    addTearDown(play.events.close);
    final c = ProviderContainer(
      overrides: [updateServiceProvider.overrideWithValue(play)],
    );
    addTearDown(c.dispose);
    await c.read(updateControllerProvider.notifier).check();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: const MaterialApp(home: UpdateBanner()),
      ),
    );
    expect(find.byType(UpdateTile), findsNothing);
  });
}
