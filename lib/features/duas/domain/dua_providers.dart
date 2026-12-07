import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/dua_repository.dart';
import 'dua_models.dart';

final duaRepositoryProvider = Provider<DuaRepository>(
  (ref) => const DuaRepository(),
);

/// The whole book, loaded once.
final duaBookProvider = FutureProvider<DuaBook>(
  (ref) => ref.watch(duaRepositoryProvider).load(),
);
