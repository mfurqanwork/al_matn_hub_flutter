import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// The app bar of the Hasanat pages, as Settings writes its own: logo and
/// Amiri title on the left, a close button on the right.
AppBar hasanatAppBar(BuildContext context, String title) => AppBar(
  title: Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Image.asset('assets/icons/logo.png', width: 28, height: 28),
      const SizedBox(width: 8),
      Flexible(
        child: Text(
          title,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontFamily: 'Amiri',
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    ],
  ),
  centerTitle: false,
  automaticallyImplyLeading: false,
  titleSpacing: 20,
  actions: [
    IconButton(
      tooltip: 'Close',
      icon: const Icon(Icons.close, color: Colors.black, size: 24),
      onPressed: () => context.canPop() ? context.pop() : context.go('/home'),
    ),
    const SizedBox(width: 8),
  ],
  backgroundColor: Colors.white,
  foregroundColor: const Color(0xFF1A1A1A),
  elevation: 0,
);
