import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/city_repository.dart';
import '../../domain/location_sync.dart';
import '../../domain/prayer_settings.dart';

class CityPickerScreen extends ConsumerStatefulWidget {
  const CityPickerScreen({super.key});

  @override
  ConsumerState<CityPickerScreen> createState() => _CityPickerScreenState();
}

class _CityPickerScreenState extends ConsumerState<CityPickerScreen> {
  String _query = '';

  Future<void> _useCurrentLocation() async {
    final outcome = await ref
        .read(locationSyncProvider)
        .sync(userInitiated: true);
    if (!mounted) return;
    final message = syncMessage(outcome, userInitiated: true);
    if (message != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
    if (outcome is SyncUpdated || outcome is SyncUnchanged) {
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _choose(CityRepository repo, City city) async {
    await ref
        .read(prayerSettingsProvider.notifier)
        .chooseCity(repo.toLocation(city));
    if (mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final repoAsync = ref.watch(cityRepositoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/icons/logo.png', width: 28, height: 28),
            const SizedBox(width: 8),
            Text(
              'Choose City',
              style: theme.textTheme.titleLarge?.copyWith(
                fontFamily: 'Amiri',
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        centerTitle: false,
        automaticallyImplyLeading: false,
        titleSpacing: 20,
        actions: [
          IconButton(
            icon: const Icon(Icons.close, color: Colors.black, size: 24),
            onPressed: () => context.pop(),
          ),
          const SizedBox(width: 8),
        ],
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1A1A1A),
        elevation: 0,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: TextField(
              autofocus: false,
              decoration: InputDecoration(
                hintText: 'Search city...',
                hintStyle: TextStyle(color: Colors.grey.shade400),
                prefixIcon: Padding(
                  padding: const EdgeInsets.all(14.0),
                  child: Image.asset(
                    'assets/icons/ic_search.png',
                    width: 24,
                    height: 24,
                  ),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.grey.shade100,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
              ),
              onChanged: (q) => setState(() => _query = q),
            ),
          ),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20),
            leading: Icon(
              Icons.my_location_rounded,
              color: theme.colorScheme.primary,
            ),
            title: Text(
              'Use my current location',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.primary,
              ),
            ),
            onTap: _useCurrentLocation,
          ),
          const Divider(height: 1),
          Expanded(
            child: repoAsync.when(
              loading: () => Center(
                child: CircularProgressIndicator(
                  color: theme.colorScheme.primary,
                ),
              ),
              error: (e, _) => Center(
                child: Text(
                  "Couldn't load the city list",
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              ),
              data: (repo) {
                final results = repo.search(_query);
                if (results.isEmpty) {
                  return Center(
                    child: Text(
                      'No cities found',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  );
                }
                return ListView.builder(
                  itemCount: results.length,
                  itemBuilder: (context, i) {
                    final city = results[i];
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                      ),
                      title: Text(city.name),
                      subtitle: Text(repo.countryName(city.countryCode)),
                      onTap: () => _choose(repo, city),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
