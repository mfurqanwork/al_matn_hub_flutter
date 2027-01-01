import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../prayer_times/domain/prayer_settings.dart';

/// Bundled so the policy and controls remain available offline.
class PrivacyScreen extends ConsumerStatefulWidget {
  const PrivacyScreen({super.key});

  @override
  ConsumerState<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends ConsumerState<PrivacyScreen> {
  final policy = rootBundle
      .loadString('assets/privacy.json')
      .then((value) => jsonDecode(value) as Map);

  Future<void> clearLocation() async {
    final clear = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear saved location?'),
        content: const Text(
          'This turns off automatic detection. Prayer times and alerts that need a location will pause until you choose a city again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear location'),
          ),
        ],
      ),
    );
    if (clear != true || !mounted) return;
    await ref.read(prayerSettingsProvider.notifier).clearLocation();
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Saved location cleared')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final city = ref.watch(prayerSettingsProvider).value?.location;
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy & data')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: FutureBuilder<Map>(
              future: policy,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const SelectableText(
                    'https://pengopal.com/al-matn-hub/privacy/',
                  );
                }
                final data = snapshot.data;
                if (data == null) {
                  return const Center(child: CircularProgressIndicator());
                }
                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                  children: [
                    Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.privacy_tip_outlined,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Saved prayer location',
                              style: theme.textTheme.titleMedium,
                            ),
                            Text(city?.label ?? 'No location saved'),
                            if (city != null)
                              OutlinedButton(
                                onPressed: clearLocation,
                                child: const Text('Clear saved location'),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Al-Matn Hub privacy policy',
                      style: theme.textTheme.headlineSmall,
                    ),
                    Text(
                      'Updated ${data["date"]}',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 16),
                    Text(data['intro'], style: theme.textTheme.bodyLarge),
                    for (final section in data['sections']) ...[
                      const SizedBox(height: 20),
                      Text(
                        section[0],
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      SelectableText(
                        section[1],
                        style: theme.textTheme.bodyMedium?.copyWith(
                          height: 1.5,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    const SelectableText(
                      'https://pengopal.com/al-matn-hub/privacy/',
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
