import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_preferences_provider.dart';
import '../providers/skill_detail_provider.dart';
import '../providers/skill_list_provider.dart';
import '../providers/skill_map_provider.dart';
import '../providers/skill_repository_provider.dart';
import '../services/sample_roadmap.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _isLoadingSample = false;
  bool _isResetting = false;

  bool get _isBusy => _isLoadingSample || _isResetting;

  @override
  Widget build(BuildContext context) {
    final preferences = ref.watch(appPreferencesProvider);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Appearance',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    const Text('Theme and motion preferences are saved here.'),
                    const SizedBox(height: 20),
                    Text('Theme', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<ThemeMode>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment<ThemeMode>(
                            value: ThemeMode.system,
                            label: Text('System'),
                          ),
                          ButtonSegment<ThemeMode>(
                            value: ThemeMode.light,
                            label: Text('Light'),
                          ),
                          ButtonSegment<ThemeMode>(
                            value: ThemeMode.dark,
                            label: Text('Dark'),
                          ),
                        ],
                        selected: {preferences.themeMode},
                        onSelectionChanged: (selected) {
                          unawaited(_saveThemeMode(selected.single));
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Reduce motion'),
                      subtitle: const Text(
                        'Reduce animated transitions and movement.',
                      ),
                      value: preferences.reduceMotion,
                      onChanged: _isBusy
                          ? null
                          : (value) => unawaited(_saveReduceMotion(value)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sample roadmap',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Add a programming-to-Flutter example without '
                      'replacing your existing skills.',
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _isBusy
                          ? null
                          : () => unawaited(_loadSampleRoadmap()),
                      icon: _isLoadingSample
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.account_tree_outlined),
                      label: const Text('Load sample roadmap'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Data management',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Reset removes all skills and prerequisite links. '
                      'Saved theme and motion preferences are kept.',
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _isBusy
                          ? null
                          : () => unawaited(_confirmReset()),
                      icon: const Icon(Icons.delete_forever_outlined),
                      label: const Text('Reset all skill data'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveThemeMode(ThemeMode mode) async {
    try {
      await ref.read(appPreferencesProvider.notifier).setThemeMode(mode);
    } catch (error) {
      _showMessage('Could not save theme preference: $error');
    }
  }

  Future<void> _saveReduceMotion(bool reduceMotion) async {
    try {
      await ref
          .read(appPreferencesProvider.notifier)
          .setReduceMotion(reduceMotion);
    } catch (error) {
      _showMessage('Could not save motion preference: $error');
    }
  }

  Future<void> _loadSampleRoadmap() async {
    setState(() {
      _isLoadingSample = true;
    });

    try {
      final repository = await ref.read(skillRepositoryProvider.future);
      final added = await loadSampleRoadmap(repository);
      ref.invalidate(skillListProvider);
      ref.invalidate(skillMapProvider);
      ref.invalidate(skillDetailProvider);
      _showMessage(
        added
            ? 'Sample roadmap added.'
            : 'Sample roadmap is already loaded.',
      );
    } catch (error) {
      _showMessage('Could not load sample roadmap: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingSample = false;
        });
      }
    }
  }

  Future<void> _confirmReset() async {
    final shouldReset = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset all skill data?'),
        content: const Text(
          'This permanently removes every saved skill and prerequisite link. '
          'Theme and motion preferences will be kept.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Reset data'),
          ),
        ],
      ),
    );
    if (!mounted || shouldReset != true) {
      return;
    }

    setState(() {
      _isResetting = true;
    });
    try {
      final repository = await ref.read(skillRepositoryProvider.future);
      await repository.clearAllSkills();
      ref.invalidate(skillListProvider);
      ref.invalidate(skillMapProvider);
      ref.invalidate(skillDetailProvider);
      _showMessage('Skill data reset. Saved preferences were kept.');
    } catch (error) {
      _showMessage('Could not reset skill data: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isResetting = false;
        });
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
