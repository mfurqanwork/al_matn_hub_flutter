import 'package:al_matn_hub_flutter/features/updates/domain/update_logic.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('real bytes drive the display even before the first whole percent', () {
    final state = UpdateState.fromPlay({
      'status': 'downloading',
      'bytes': 410000,
      'total': 50000000,
    });
    expect(state.fraction, closeTo(.0082, .0001));
    expect(state.downloadLabel, 'Downloading 0% · 0.4 of 50.0 MB');
  });
  test('unknown length is indeterminate, never a fake percentage', () {
    const state = UpdateState(UpdateStatus.downloading, bytes: 3000000);
    expect(state.fraction, isNull);
    expect(state.downloadLabel, 'Downloading · 3.0 MB');
  });
  test('the bar stays bounded', () {
    expect(
      const UpdateState(
        UpdateStatus.downloading,
        bytes: 101,
        total: 100,
      ).fraction,
      1,
    );
  });
}
