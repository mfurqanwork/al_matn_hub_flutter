import 'package:flutter/material.dart';

import '../../domain/dua_models.dart';

/// Reads a list of duas one page at a time. Built out in the reader task.
class DuaReaderScreen extends StatelessWidget {
  const DuaReaderScreen({super.key, required this.source, this.initialDuaId});

  final DuaListSource source;

  /// Opens on this dua when it is in the list (`?dua=<id>`).
  final String? initialDuaId;

  @override
  Widget build(BuildContext context) => const Scaffold();
}
