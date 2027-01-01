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
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Text(
                'Prayer times for your city',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            ListTile(
              leading: Icon(Icons.location_city_rounded, color: primary),
              title: const Text('Choose city'),
              subtitle: const Text(
                'Search offline without giving location access.',
              ),
              onTap: () {
                Navigator.of(sheetContext).pop();
                context.push('/settings/city');
              },
            ),
            const Divider(indent: 16, endIndent: 16),
            ListTile(
              leading: Icon(Icons.my_location_rounded, color: primary),
              title: const Text('Use my location'),
              subtitle: const Text(
                'Save your approximate location on this device for prayer times. It refreshes when you open or return to the app. Turn it off in Settings.',
              ),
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
            const SizedBox(height: 16),
          ],
        ),
      ),
    ),
  );
}
