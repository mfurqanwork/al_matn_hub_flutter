import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/update_service.dart';
import 'update_logic.dart';

sealed class UpdateState {
  const UpdateState();
}

/// Not Android, or a debug build: the updater is hidden.
final class UpdateUnsupported extends UpdateState {
  const UpdateUnsupported();
}

final class UpdateIdle extends UpdateState {
  const UpdateIdle();
}

final class UpdateChecking extends UpdateState {
  const UpdateChecking();
}

final class UpdateUpToDate extends UpdateState {
  const UpdateUpToDate();
}

final class UpdateAvailable extends UpdateState {
  const UpdateAvailable(this.release);
  final Release release;
}

final class UpdateDownloading extends UpdateState {
  const UpdateDownloading(this.release, this.percent);
  final Release release;
  final int percent;
}

/// Android's install screen is open; the user confirms there.
final class UpdateInstalling extends UpdateState {
  const UpdateInstalling(this.release);
  final Release release;
}

final class UpdateFailed extends UpdateState {
  const UpdateFailed(this.message, {this.release});
  final String message;

  /// The release that failed to download or install, so it can be retried
  /// directly; null when the check itself failed.
  final Release? release;
}

/// The installed app's version name, e.g. `1.0.0`.
final installedVersionProvider = FutureProvider<String>(
  (ref) => ref.watch(updateServiceProvider).installedVersion(),
);

class UpdateController extends Notifier<UpdateState> {
  UpdateService get _service => ref.read(updateServiceProvider);

  @override
  UpdateState build() => ref.watch(updateServiceProvider).supported
      ? const UpdateIdle()
      : const UpdateUnsupported();

  bool get _busy => state is UpdateChecking || state is UpdateDownloading;

  Future<void> check() async {
    if (state is UpdateUnsupported || _busy) return;
    state = const UpdateChecking();
    try {
      final installed = await ref.read(installedVersionProvider.future);
      final release = await _service.latest();
      state = release.apkUrl != null && isNewer(release.version, installed)
          ? UpdateAvailable(release)
          : const UpdateUpToDate();
    } catch (_) {
      state = const UpdateFailed("Couldn't check for updates");
    }
  }

  /// Downloads and installs the available release, or retries a failed one.
  /// Does nothing otherwise, so a second tap while downloading is ignored.
  Future<void> install() async {
    final release = switch (state) {
      UpdateAvailable(:final release) => release,
      UpdateFailed(:final release?) => release,
      _ => null,
    };
    if (release == null) return;
    state = UpdateDownloading(release, 0);
    try {
      await for (final progress in _service.install(release)) {
        state = switch (progress) {
          InstallDownloading(:final percent) => UpdateDownloading(
            release,
            percent,
          ),
          InstallStarted() => UpdateInstalling(release),
          InstallFailed(:final message) => UpdateFailed(
            message,
            release: release,
          ),
        };
      }
      // The download stopped without reaching the installer.
      if (state is UpdateDownloading) {
        state = UpdateFailed('Download failed', release: release);
      }
    } catch (_) {
      state = UpdateFailed('Update failed', release: release);
    }
  }

  /// The app is back in front. If Android's installer was showing, it was
  /// closed without installing (a successful install restarts the app), so
  /// offer the update again.
  void resumed() {
    final current = state;
    if (current is UpdateInstalling) state = UpdateAvailable(current.release);
  }
}

final updateControllerProvider =
    NotifierProvider<UpdateController, UpdateState>(UpdateController.new);
