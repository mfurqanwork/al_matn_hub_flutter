import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:ota_update/ota_update.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../domain/update_logic.dart';

/// How an install is going, as the UI needs it.
sealed class InstallProgress {
  const InstallProgress();
}

final class InstallDownloading extends InstallProgress {
  const InstallDownloading(this.percent);
  final int percent;
}

/// The APK is downloaded and Android's install screen is opening.
final class InstallStarted extends InstallProgress {
  const InstallStarted();
}

final class InstallFailed extends InstallProgress {
  const InstallFailed(this.message);
  final String message;
}

/// Every update downloads to the same file, so each one replaces the last
/// instead of leaving old APKs in app storage.
const updateApkFileName = 'update.apk';

abstract interface class UpdateService {
  /// False on iOS, the web and debug builds: a debug build can't install the
  /// release APK over itself (different signing key).
  bool get supported;

  Future<String> installedVersion();

  /// The latest published GitHub release. Throws when it can't be fetched.
  Future<Release> latest();

  /// Downloads [release]'s APK and opens Android's installer. The stream ends
  /// after [InstallStarted] or [InstallFailed].
  Stream<InstallProgress> install(Release release);
}

class GitHubUpdateService implements UpdateService {
  @override
  bool get supported =>
      !kIsWeb && !kDebugMode && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<String> installedVersion() async =>
      (await PackageInfo.fromPlatform()).version;

  @override
  Future<Release> latest() async {
    final response = await http
        .get(
          Uri.parse(releasesApi),
          headers: const {
            'Accept': 'application/vnd.github+json',
            'User-Agent': 'al-matn-hub-android',
          },
        )
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw Exception('GitHub returned HTTP ${response.statusCode}');
    }
    return parseRelease(response.body);
  }

  @override
  Stream<InstallProgress> install(Release release) async* {
    final events = OtaUpdate().execute(
      release.apkUrl!,
      destinationFilename: updateApkFileName,
      sha256checksum: release.sha256,
    );
    await for (final event in events) {
      final progress = installProgressFor(event.status, event.value);
      if (progress == null) continue;
      yield progress;
      if (progress is! InstallDownloading) return;
    }
  }
}

/// Maps an `ota_update` event to [InstallProgress]; null for events the UI
/// ignores (a repeated start while one is already running).
@visibleForTesting
InstallProgress? installProgressFor(
  OtaStatus status,
  String? value,
) => switch (status) {
  OtaStatus.DOWNLOADING => InstallDownloading(int.tryParse(value ?? '') ?? 0),
  OtaStatus.INSTALLING || OtaStatus.INSTALLATION_DONE => const InstallStarted(),
  OtaStatus.ALREADY_RUNNING_ERROR => null,
  OtaStatus.PERMISSION_NOT_GRANTED_ERROR => const InstallFailed(
    'Allow installs from Al Matn Hub in Settings',
  ),
  OtaStatus.DOWNLOAD_ERROR ||
  OtaStatus.CHECKSUM_ERROR => const InstallFailed('Download failed'),
  OtaStatus.CANCELED => const InstallFailed('Update cancelled'),
  OtaStatus.INSTALLATION_ERROR ||
  OtaStatus.INTERNAL_ERROR => const InstallFailed('Update failed'),
};

final updateServiceProvider = Provider<UpdateService>(
  (ref) => GitHubUpdateService(),
);
