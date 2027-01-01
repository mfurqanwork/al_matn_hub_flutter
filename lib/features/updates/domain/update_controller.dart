import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/update_service.dart';
import 'update_logic.dart';

/// Install events can arrive before Play returns a consent or check result.
/// Give live events priority over any older request.
class UpdateController extends Notifier<UpdateState> {
  int _revision = 0;
  bool _checking = false;
  UpdateService get _service => ref.read(updateServiceProvider);

  @override
  UpdateState build() {
    final service = ref.watch(updateServiceProvider);
    if (!service.supported) return const UpdateState(UpdateStatus.unsupported);
    final subscription = service.changes.listen((event) {
      _revision++;
      state = event;
    });
    ref.onDispose(subscription.cancel);
    return const UpdateState(UpdateStatus.idle);
  }

  Future<void> _run(
    Future<UpdateState> Function() action, {
    required UpdateStatus fallback,
  }) async {
    final ticket = ++_revision;
    try {
      final result = await action();
      if (ref.mounted && ticket == _revision) state = result;
    } catch (_) {
      if (ref.mounted && ticket == _revision) state = UpdateState(fallback);
    }
  }

  Future<void> check({bool silent = false}) async {
    if (_checking ||
        const {
          UpdateStatus.unsupported,
          UpdateStatus.prompting,
          UpdateStatus.installing,
        }.contains(state.status)) {
      return;
    }
    _checking = true;
    final previous = state.status;
    if (!silent) state = const UpdateState(UpdateStatus.checking);
    try {
      await _run(
        _service.check,
        fallback: silent && previous == UpdateStatus.ready
            ? UpdateStatus.ready
            : UpdateStatus.unavailable,
      );
    } finally {
      _checking = false;
    }
  }

  Future<void> resumed() => check(silent: true);

  Future<void> act() async {
    switch (state.status) {
      case UpdateStatus.available:
      case UpdateStatus.failed:
        state = const UpdateState(UpdateStatus.prompting);
        await _run(_service.start, fallback: UpdateStatus.failed);
      case UpdateStatus.ready:
        state = const UpdateState(UpdateStatus.installing);
        await _run(_service.complete, fallback: UpdateStatus.ready);
      case UpdateStatus.storeOnly:
      case UpdateStatus.storeUpdate:
        try {
          await _service.openStore();
        } catch (_) {
          if (ref.mounted) state = const UpdateState(UpdateStatus.unavailable);
        }
      case UpdateStatus.idle:
      case UpdateStatus.current:
      case UpdateStatus.unavailable:
        await check();
      default:
        return;
    }
  }
}

final updateControllerProvider =
    NotifierProvider<UpdateController, UpdateState>(UpdateController.new);
