import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/location_sync.dart';

/// First-run choice: detect the location by GPS, or pick a city by hand.
/// Location permission is requested only after "Use my location" is tapped.
Future<void> showLocationSetupSheet(BuildContext context, WidgetRef ref) {
  final primary = Theme.of(context).colorScheme.primary;
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: Icon(Icons.my_location_rounded, color: primary),
            title: const Text('Use my location'),
            onTap: () async {
              Navigator.of(sheetContext).pop();
              final outcome = await ref
                  .read(locationSyncProvider)
                  .sync(userInitiated: true);
              if (!context.mounted) return;
              final message = syncMessage(outcome, userInitiated: true);
              if (message != null) {
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(SnackBar(content: Text(message)));
              }
              if (outcome is SyncTurnedOff || outcome is SyncFailed) {
                context.push('/settings/city');
              }
            },
          ),
          ListTile(
            leading: Icon(Icons.location_city_rounded, color: primary),
            title: const Text('Choose city'),
            onTap: () {
              Navigator.of(sheetContext).pop();
              context.push('/settings/city');
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}
