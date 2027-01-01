enum UpdateStatus {
  unsupported,
  idle,
  checking,
  current,
  unavailable,
  storeOnly,
  storeUpdate,
  available,
  prompting,
  pending,
  downloading,
  ready,
  installing,
  failed,
}

class UpdateState {
  const UpdateState(this.status, {this.bytes = 0, this.total = 0});
  final UpdateStatus status;
  final int bytes;
  final int total;

  factory UpdateState.fromPlay(Map<Object?, Object?> data) => UpdateState(
    UpdateStatus.values.byName(data['status'] as String),
    bytes: data['bytes'] as int? ?? 0,
    total: data['total'] as int? ?? 0,
  );

  double? get fraction => total > 0 ? (bytes / total).clamp(0.0, 1.0) : null;

  String get downloadLabel {
    String mb(int n) => (n / 1000000).toStringAsFixed(1);
    final ratio = fraction;
    if (ratio == null) return 'Downloading · ${mb(bytes)} MB';
    return 'Downloading ${(100 * ratio).floor()}% · ${mb(bytes.clamp(0, total))} of ${mb(total)} MB';
  }
}
