import 'dart:async';
import 'package:al_matn_hub_flutter/features/updates/data/update_service.dart';
import 'package:al_matn_hub_flutter/features/updates/domain/update_controller.dart';
import 'package:al_matn_hub_flutter/features/updates/domain/update_logic.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class FakePlay implements UpdateService {
  @override
  bool supported = true;
  final events = StreamController<UpdateState>.broadcast(sync: true);
  @override
  Stream<UpdateState> get changes => events.stream;
  UpdateStatus response = UpdateStatus.available;
  bool offline = false;
  int starts = 0, checks = 0, restarts = 0, opens = 0;
  final prompt = Completer<UpdateState>();
  @override
  Future<UpdateState> check() async {
    checks++;
    if (offline) throw Exception();
    return UpdateState(response);
  }

  @override
  Future<UpdateState> start() {
    starts++;
    return prompt.future;
  }

  @override
  Future<UpdateState> complete() async {
    restarts++;
    if (offline) throw Exception();
    return const UpdateState(UpdateStatus.installing);
  }

  @override
  Future<void> openStore() async {
    opens++;
  }
}

void main() {
  late FakePlay play;
  late ProviderContainer container;
  UpdateController controller() =>
      container.read(updateControllerProvider.notifier);
  UpdateStatus status() => container.read(updateControllerProvider).status;
  setUp(() {
    play = FakePlay();
    container = ProviderContainer(
      overrides: [updateServiceProvider.overrideWithValue(play)],
    );
    addTearDown(play.events.close);
    addTearDown(container.dispose);
  });
  test('unsupported platform never queries Play', () async {
    play.supported = false;
    await controller().check();
    await controller().resumed();
    expect(status(), UpdateStatus.unsupported);
    expect(play.checks, 0);
  });
  test(
    'coalesces checks and ignores repeat taps and resume during consent',
    () async {
      await Future.wait([controller().check(), controller().check()]);
      expect(play.checks, 1);
      final first = controller().act();
      await controller().act();
      await controller().resumed();
      expect(play.starts, 1);
      expect(play.checks, 1);
      play.prompt.complete(const UpdateState(UpdateStatus.available));
      await first;
      expect(status(), UpdateStatus.available);
    },
  );
  test('an early listener event wins over a late prompt result', () async {
    await controller().check();
    final consent = controller().act();
    play.events.add(const UpdateState(UpdateStatus.downloading));
    play.prompt.complete(const UpdateState(UpdateStatus.pending));
    await consent;
    expect(status(), UpdateStatus.downloading);
    await controller().act();
    expect(play.starts, 1);
    play.events.add(const UpdateState(UpdateStatus.ready));
    expect(play.restarts, 0);
    await controller().act();
    expect(play.restarts, 1);
    expect(status(), UpdateStatus.installing);
  });
  test(
    'restore a ready download after resume and retry a failed restart',
    () async {
      play.response = UpdateStatus.ready;
      await controller().resumed();
      play.offline = true;
      await controller().act();
      expect(status(), UpdateStatus.ready);
      play.offline = false;
      await controller().act();
      expect(play.restarts, 2);
    },
  );
  test('failed Play checks are distinct from no update', () async {
    play.offline = true;
    await controller().check();
    expect(status(), UpdateStatus.unavailable);
    play.offline = false;
    play.response = UpdateStatus.current;
    await controller().act();
    expect(status(), UpdateStatus.current);
  });
  test(
    'ineligible installs and non-flexible updates use the store listing',
    () async {
      for (final s in [UpdateStatus.storeOnly, UpdateStatus.storeUpdate]) {
        play.response = s;
        await controller().check();
        await controller().act();
      }
      expect(play.opens, 2);
      expect(play.starts, 0);
    },
  );
}
