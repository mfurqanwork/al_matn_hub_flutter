import 'package:al_matn_hub_flutter/features/prayer_times/domain/location_sync.dart';
import 'package:al_matn_hub_flutter/features/quran/presentation/screens/main_screen.dart';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:al_matn_hub_flutter/core/widgets/app_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NoSync implements LocationSync {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);

  @override
  Future<LocationSyncOutcome> sync({required bool userInitiated}) async =>
      SyncSkipped();
}

/// The asset paths of every SvgPicture on screen.
Iterable<String> svgAssets(WidgetTester tester) => tester
    .widgetList<SvgPicture>(find.byType(SvgPicture))
    .map((p) => p.bytesLoader)
    .whereType<SvgAssetLoader>()
    .map((l) => l.assetName);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('bottom bar shows the duas and hadith svgs', (tester) async {
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        ShellRoute(
          builder: (context, state, child) => MainScreen(child: child),
          routes: [GoRoute(path: '/home', builder: (_, _) => const SizedBox())],
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [locationSyncProvider.overrideWithValue(_NoSync())],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pump();
    final assets = svgAssets(tester);
    expect(assets, contains('assets/icons/duas.svg'));
    expect(assets, contains('assets/icons/hadith.svg'));
  });

  test('each new icon draws visible pixels in flutter_svg', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final assets = [
      for (final icon in AppIcons.values)
        if (icon.asset.endsWith('.svg')) icon.asset,
      'assets/icons/noor.svg',
    ];
    for (final name in assets) {
      final svg = File(name).readAsStringSync();
      final info = await vg.loadPicture(SvgStringLoader(svg), null);
      final recorder = ui.PictureRecorder();
      Canvas(recorder)
        ..scale(64 / info.size.width, 64 / info.size.height)
        ..drawPicture(info.picture);
      final image = await recorder.endRecording().toImage(64, 64);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      var opaque = 0;
      for (var i = 3; i < bytes!.lengthInBytes; i += 4) {
        if (bytes.getUint8(i) > 200) opaque++;
      }
      // At least a fifth of the square is solid colour.
      expect(opaque, greaterThan(64 * 64 ~/ 5), reason: name);
      info.picture.dispose();
    }
  });
}
