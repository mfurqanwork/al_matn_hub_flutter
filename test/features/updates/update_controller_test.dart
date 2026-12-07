import 'dart:async';

import 'package:al_matn_hub_flutter/features/updates/data/update_service.dart';
import 'package:al_matn_hub_flutter/features/updates/domain/update_controller.dart';
import 'package:al_matn_hub_flutter/features/updates/domain/update_logic.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ota_update/ota_update.dart';

Release release(String version, {bool apk = true}) => Release(
  version: version,
  apkUrl: apk ? 'https://example.test/Al-Matn-Hub-$version.apk' : null,
  apkSize: 156222524,
  sha256: null,
  pageUrl: releasesPage,
);

class FakeUpdateService implements UpdateService {
  FakeUpdateService({
    this.supported = true,
    this.installed = '1.0.0',
    this.remote,
    this.fails = false,
  });

  @override
  final bool supported;
  final String installed;
  Release? remote;
  bool fails;
  int installCalls = 0;
  StreamController<InstallProgress>? progress;

  @override
  Future<String> installedVersion() async => installed;

  @override
  Future<Release> latest() async {
    if (fails) throw Exception('HTTP 403');
    return remote!;
  }

  @override
  Stream<InstallProgress> install(Release release) {
    installCalls++;
    progress = StreamController<InstallProgress>();
    return progress!.stream;
  }
}

ProviderContainer container(FakeUpdateService service) {
  final c = ProviderContainer(
    overrides: [updateServiceProvider.overrideWithValue(service)],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  test('unsupported platforms never check', () async {
    final c = container(FakeUpdateService(supported: false));
    await c.read(updateControllerProvider.notifier).check();
    expect(c.read(updateControllerProvider), isA<UpdateUnsupported>());
  });

  test('a newer release with an APK is available', () async {
    final c = container(FakeUpdateService(remote: release('1.1.0')));
    await c.read(updateControllerProvider.notifier).check();
    final s = c.read(updateControllerProvider);
    expect(s, isA<UpdateAvailable>());
    expect((s as UpdateAvailable).release.version, '1.1.0');
  });

  test('the same version is up to date', () async {
    final c = container(FakeUpdateService(remote: release('1.0.0')));
    await c.read(updateControllerProvider.notifier).check();
    expect(c.read(updateControllerProvider), isA<UpdateUpToDate>());
  });

  test('a newer release without an APK is up to date', () async {
    final c = container(
      FakeUpdateService(remote: release('1.1.0', apk: false)),
    );
    await c.read(updateControllerProvider.notifier).check();
    expect(c.read(updateControllerProvider), isA<UpdateUpToDate>());
  });

  test('a failed check says so', () async {
    final c = container(FakeUpdateService(fails: true));
    await c.read(updateControllerProvider.notifier).check();
    final s = c.read(updateControllerProvider);
    expect((s as UpdateFailed).message, "Couldn't check for updates");
  });

  test('install follows download progress to the installer', () async {
    final fake = FakeUpdateService(remote: release('1.1.0'));
    final c = container(fake);
    final notifier = c.read(updateControllerProvider.notifier);
    await notifier.check();
    final done = notifier.install();
    await Future<void>.delayed(Duration.zero);

    fake.progress!.add(const InstallDownloading(10));
    await Future<void>.delayed(Duration.zero);
    expect((c.read(updateControllerProvider) as UpdateDownloading).percent, 10);

    fake.progress!.add(const InstallDownloading(60));
    await Future<void>.delayed(Duration.zero);
    expect((c.read(updateControllerProvider) as UpdateDownloading).percent, 60);

    fake.progress!.add(const InstallStarted());
    await fake.progress!.close();
    await done;
    expect(c.read(updateControllerProvider), isA<UpdateInstalling>());
  });

  test('a second tap while downloading starts nothing new', () async {
    final fake = FakeUpdateService(remote: release('1.1.0'));
    final c = container(fake);
    final notifier = c.read(updateControllerProvider.notifier);
    await notifier.check();
    unawaited(notifier.install());
    await Future<void>.delayed(Duration.zero);
    unawaited(notifier.install());
    await notifier.check();
    await Future<void>.delayed(Duration.zero);
    expect(fake.installCalls, 1);
    expect(c.read(updateControllerProvider), isA<UpdateDownloading>());
    await fake.progress!.close();
  });

  test('a failed download shows its message', () async {
    final fake = FakeUpdateService(remote: release('1.1.0'));
    final c = container(fake);
    final notifier = c.read(updateControllerProvider.notifier);
    await notifier.check();
    final done = notifier.install();
    await Future<void>.delayed(Duration.zero);
    fake.progress!.add(const InstallFailed('Download failed'));
    await fake.progress!.close();
    await done;
    expect(
      (c.read(updateControllerProvider) as UpdateFailed).message,
      'Download failed',
    );
  });

  group('installProgressFor', () {
    test('download progress carries its percentage', () {
      final p = installProgressFor(OtaStatus.DOWNLOADING, '42');
      expect((p as InstallDownloading).percent, 42);
    });
    test('refused install permission points to Settings', () {
      final p = installProgressFor(
        OtaStatus.PERMISSION_NOT_GRANTED_ERROR,
        null,
      );
      expect(
        (p as InstallFailed).message,
        'Allow installs from Al Matn Hub in Settings',
      );
    });
    test('a checksum mismatch is a failed download', () {
      final p = installProgressFor(OtaStatus.CHECKSUM_ERROR, 'bad');
      expect((p as InstallFailed).message, 'Download failed');
    });
    test('a repeated start is ignored', () {
      expect(installProgressFor(OtaStatus.ALREADY_RUNNING_ERROR, null), isNull);
    });
    test('handing over to the installer', () {
      expect(
        installProgressFor(OtaStatus.INSTALLING, null),
        isA<InstallStarted>(),
      );
    });
  });

  test(
    'every update downloads to the same file, so old APKs never pile up',
    () {
      expect(updateApkFileName, 'update.apk');
    },
  );

  test('a failed download can be retried without checking again', () async {
    final fake = FakeUpdateService(remote: release('1.1.0'));
    final c = container(fake);
    final notifier = c.read(updateControllerProvider.notifier);
    await notifier.check();
    final first = notifier.install();
    await Future<void>.delayed(Duration.zero);
    fake.progress!.add(const InstallFailed('Download failed'));
    await fake.progress!.close();
    await first;
    final failed = c.read(updateControllerProvider) as UpdateFailed;
    expect(failed.release?.version, '1.1.0');

    final retry = notifier.install();
    await Future<void>.delayed(Duration.zero);
    expect(fake.installCalls, 2);
    expect(c.read(updateControllerProvider), isA<UpdateDownloading>());
    await fake.progress!.close();
    await retry;
  });

  test('a download stream that ends early fails instead of hanging', () async {
    final fake = FakeUpdateService(remote: release('1.1.0'));
    final c = container(fake);
    final notifier = c.read(updateControllerProvider.notifier);
    await notifier.check();
    final done = notifier.install();
    await Future<void>.delayed(Duration.zero);
    fake.progress!.add(const InstallDownloading(30));
    await fake.progress!.close();
    await done;
    final s = c.read(updateControllerProvider) as UpdateFailed;
    expect(s.message, 'Download failed');
    expect(s.release?.version, '1.1.0');
  });

  test(
    'coming back from a cancelled installer offers the update again',
    () async {
      final fake = FakeUpdateService(remote: release('1.1.0'));
      final c = container(fake);
      final notifier = c.read(updateControllerProvider.notifier);
      await notifier.check();
      final done = notifier.install();
      await Future<void>.delayed(Duration.zero);
      fake.progress!.add(const InstallStarted());
      await fake.progress!.close();
      await done;
      expect(c.read(updateControllerProvider), isA<UpdateInstalling>());

      notifier.resumed();
      final s = c.read(updateControllerProvider);
      expect((s as UpdateAvailable).release.version, '1.1.0');
    },
  );

  test('resuming at any other time changes nothing', () async {
    final c = container(FakeUpdateService(remote: release('1.0.0')));
    final notifier = c.read(updateControllerProvider.notifier);
    await notifier.check();
    notifier.resumed();
    expect(c.read(updateControllerProvider), isA<UpdateUpToDate>());
  });
}
