import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/widgets/settings_tile.dart';
import '../../data/habit_providers.dart';
import '../../data/hasanat_providers.dart';
import '../../data/reward_backup.dart';
import '../../data/reward_providers.dart';
import '../../../../core/widgets/app_icon.dart';

class RewardSettings extends ConsumerStatefulWidget {
  const RewardSettings({super.key});
  @override
  ConsumerState<RewardSettings> createState() => _RewardSettingsState();
}

class _RewardSettingsState extends ConsumerState<RewardSettings> {
  static const channel = MethodChannel('almatnhub/hasanat_backup');
  bool busy = false;

  void message(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> toggle(bool enabled) async {
    try {
      await ref
          .read(rewardStoreProvider)
          .update((r) => r.copy(celebrate: enabled));
    } catch (_) {
      message('Could not save this setting.');
    }
  }

  Future<void> backup() async {
    if (busy) return;
    final restore = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset('assets/rewards/backup.svg', width: 52),
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'This unencrypted file includes private reading history, goals, Noor activity and achievements. Keep it in a private folder on your device.',
              ),
            ),
            ListTile(
              leading: const AppIcon(AppIcons.save),
              title: const Text('Save backup'),
              onTap: () => Navigator.pop(context, false),
            ),
            ListTile(
              leading: const AppIcon(AppIcons.history),
              title: const Text('Restore on a fresh install'),
              onTap: () => Navigator.pop(context, true),
            ),
          ],
        ),
      ),
    );
    if (!mounted || restore == null) return;
    setState(() => busy = true);
    try {
      final store = ref.read(rewardStoreProvider);
      final box = ref.read(rewardBoxProvider)!;
      final deeds = ref.read(deedStoreProvider);
      final history = await ref.read(deedsProvider.future);
      if (!mounted) return;
      final goals = await ref.read(habitGoalsProvider.future);
      if (!mounted) return;
      await ref.read(settleRewardsProvider.future);
      if (!restore) {
        final data = RewardBackup(history, store.current, goals).encode();
        final saved = await channel.invokeMethod<bool>('save', data);
        if (saved == true) message('Hasanat backup saved.');
        return;
      }
      if (history.isNotEmpty || store.current.orders.isNotEmpty) {
        message(
          'Restore is available on a fresh install to protect your existing history.',
        );
        return;
      }
      final data = await channel.invokeMethod<String>('open');
      if (!mounted || data == null) return;
      final snapshot = RewardBackup.decode(data);
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Restore Hasanat?'),
          content: Text(
            'Restore ${snapshot.deeds.length} deeds, ${snapshot.rewards.orders.length} purchases, your profile and daily goal from this file?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Restore'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      final navigator = Navigator.of(context, rootNavigator: true);
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const PopScope(
          canPop: false,
          child: AlertDialog(
            content: Row(
              children: [
                CircularProgressIndicator(),
                SizedBox(width: 16),
                Expanded(child: Text('Restoring Hasanat...')),
              ],
            ),
          ),
        ),
      );
      try {
        await store.idle;
        if (deeds.all().isNotEmpty || box.containsKey('restore')) {
          throw StateError('History changed');
        }
        await box.put('restore', data);
        await finishRestore(box, deeds, prefs);
        if (!mounted) return;
        ref.invalidate(deedsProvider);
        ref.invalidate(habitGoalsProvider);
        ref.invalidate(rewardStoreProvider);
        message('Hasanat backup restored.');
      } finally {
        if (navigator.mounted) navigator.pop();
      }
    } on FormatException {
      message('This file is not a valid Hasanat backup.');
    } catch (_) {
      message(
        'Could not complete the backup operation. Check your file and available storage.',
      );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final on = ref.watch(rewardsProvider).celebrate;
    return Column(
      children: [
        const SizedBox(height: 8),
        SettingsTile(
          icon: AppIcons.star,
          title: 'Achievement celebrations',
          value: 'A quiet note when you earn a badge',
          trailing: Switch.adaptive(value: on, onChanged: toggle),
          onTap: () => toggle(!on),
        ),
        if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) ...[
          const SizedBox(height: 8),
          SettingsTile(
            icon: AppIcons.folder,
            title: 'Hasanat backup',
            value: busy ? 'Working…' : 'Save or restore a local file',
            onTap: busy ? null : backup,
          ),
        ],
      ],
    );
  }
}
