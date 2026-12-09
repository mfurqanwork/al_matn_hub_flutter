import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/city_repository.dart';
import '../../domain/location_sync.dart';
import '../../domain/prayer_settings.dart';
import '../../../../core/theme/app_palette.dart';

class CityPickerScreen extends ConsumerStatefulWidget {
  const CityPickerScreen({super.key});

  @override
  ConsumerState<CityPickerScreen> createState() => _CityPickerScreenState();
}

class _CityPickerScreenState extends ConsumerState<CityPickerScreen> {
  String _query = '';

  /// True while a city is being saved or GPS is working. Further taps are
  /// ignored so two quick taps can't close the page below too.
  bool _busy = false;
  bool _locating = false;

  Future<void> _useCurrentLocation() async {
    if (_busy) return;
    setState(() => _busy = _locating = true);
    final LocationSyncOutcome outcome;
    try {
      outcome = await ref.read(locationSyncProvider).sync(userInitiated: true);
    } finally {
      if (mounted) setState(() => _busy = _locating = false);
    }
    if (!mounted) return;
    final message = syncMessage(outcome, userInitiated: true);
    if (message != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
    if (outcome is SyncUpdated || outcome is SyncUnchanged) {
      _busy = true;
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _choose(CityRepository repo, City city) async {
    if (_busy) return;
    _busy = true;
    try {
      await ref
          .read(prayerSettingsProvider.notifier)
          .chooseCity(repo.toLocation(city));
    } catch (_) {
      _busy = false;
      rethrow;
    }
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
            icon: Icon(Icons.close, color: context.palette.ink, size: 24),
            onPressed: () => context.pop(),
          ),
          const SizedBox(width: 8),
        ],
        backgroundColor: context.palette.card,
        foregroundColor: context.palette.ink,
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
                fillColor: context.palette.fill,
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
            trailing: _locating
                ? SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: theme.colorScheme.primary,
                    ),
                  )
                : null,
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
                  style: TextStyle(color: context.palette.mutedInk),
                ),
              ),
              data: (repo) {
                final results = repo.search(_query);
                if (results.isEmpty) {
                  return Center(
                    child: Text(
                      'No cities found',
                      style: TextStyle(color: context.palette.mutedInk),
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
