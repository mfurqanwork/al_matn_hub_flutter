import 'package:al_matn_hub_flutter/features/settings/presentation/screens/settings_screen.dart';
import 'package:al_matn_hub_flutter/features/updates/data/update_service.dart';
import 'package:al_matn_hub_flutter/features/updates/domain/update_controller.dart';
import 'package:al_matn_hub_flutter/features/updates/presentation/update_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'update_controller_test.dart' show FakeUpdateService, release;

Future<ProviderContainer> pump(
  WidgetTester tester,
  Widget child,
  FakeUpdateService service,
) async {
  final c = ProviderContainer(
    overrides: [updateServiceProvider.overrideWithValue(service)],
  );
  addTearDown(c.dispose);
  // Settings is a long list; give it room so the App section is built.
  await tester.binding.setSurfaceSize(const Size(800, 3000));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: MaterialApp(home: Scaffold(body: child)),
    ),
  );
  await tester.pumpAndSettle();
  return c;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Settings shows the version and an available update', (
    tester,
  ) async {
    final fake = FakeUpdateService(remote: release('1.1.0'));
    final c = await pump(tester, const SettingsScreen(), fake);
    expect(find.text('App'), findsOneWidget);
    expect(find.text('Version 1.0.0'), findsOneWidget);
    expect(find.text('Tap to check for updates'), findsOneWidget);

    await tester.tap(find.text('Version 1.0.0'));
    await tester.pumpAndSettle();
    expect(
      find.text('Version 1.1.0 is available — tap to update'),
      findsOneWidget,
    );

    await tester.tap(find.text('Version 1.0.0'));
    await tester.pump();
    expect(fake.installCalls, 1);
    expect(c.read(updateControllerProvider), isA<UpdateDownloading>());
    expect(find.text('Downloading 0% · 0.0 of 149.0 MB'), findsOneWidget);
    await fake.progress!.close();
  });

  testWidgets('Settings shows a progress bar while downloading', (
    tester,
  ) async {
    final fake = FakeUpdateService(remote: release('1.1.0'));
    final c = await pump(tester, const SettingsScreen(), fake);
    await c.read(updateControllerProvider.notifier).check();
    await tester.pumpAndSettle();
    expect(find.byType(LinearProgressIndicator), findsNothing);

    await tester.tap(find.text('Version 1.0.0'));
    await tester.pump();
    fake.progress!.add(const InstallDownloading(45));
    await tester.pump();
    expect(find.text('Downloading 45% · 67.0 of 149.0 MB'), findsOneWidget);
    final bar = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(bar.value, 0.45);

    fake.progress!.add(const InstallStarted());
    await tester.pump();
    await tester.pump();
    expect(find.byType(LinearProgressIndicator), findsNothing);
    await fake.progress!.close();
  });

  testWidgets('Settings shows only the version where updates are off', (
    tester,
  ) async {
    await pump(
      tester,
      const SettingsScreen(),
      FakeUpdateService(supported: false),
    );
    expect(find.text('Version 1.0.0'), findsOneWidget);
    expect(find.text('Tap to check for updates'), findsNothing);
  });

  testWidgets('the Home banner appears only when an update is available', (
    tester,
  ) async {
    final fake = FakeUpdateService(remote: release('1.0.0'));
    final c = await pump(tester, const UpdateBanner(), fake);
    expect(find.textContaining('Update available'), findsNothing);

    fake.remote = release('1.2.0');
    await c.read(updateControllerProvider.notifier).check();
    await tester.pumpAndSettle();
    expect(find.text('Update available · Version 1.2.0'), findsOneWidget);
    expect(find.text('Tap to download and install'), findsOneWidget);

    await tester.tap(find.text('Update available · Version 1.2.0'));
    await tester.pump();
    expect(fake.installCalls, 1);
    expect(find.text('Downloading 0% · 0.0 of 149.0 MB'), findsOneWidget);
    await fake.progress!.close();
  });

  testWidgets('a failed download from Home stays on Home with a retry', (
    tester,
  ) async {
    final fake = FakeUpdateService(remote: release('1.2.0'));
    final c = await pump(tester, const UpdateBanner(), fake);
    await c.read(updateControllerProvider.notifier).check();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Update available · Version 1.2.0'));
    await tester.pump();
    fake.progress!.add(const InstallFailed('Download failed'));
    await fake.progress!.close();
    await tester.pumpAndSettle();

    expect(find.text('Update available · Version 1.2.0'), findsOneWidget);
    expect(find.text('Download failed — tap to try again'), findsOneWidget);
    await tester.tap(find.text('Update available · Version 1.2.0'));
    await tester.pump();
    expect(fake.installCalls, 2);
    await fake.progress!.close();
  });
}
