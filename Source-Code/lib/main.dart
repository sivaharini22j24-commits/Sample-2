import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers/skill_database_provider.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(
    const ProviderScope(
      child: SkillPrerequisiteApp(),
    ),
  );
}

class SkillPrerequisiteApp extends StatelessWidget {
  const SkillPrerequisiteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Skill Prerequisite Map',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: const SkillMapHomePage(),
    );
  }
}

class SkillMapHomePage extends StatefulWidget {
  const SkillMapHomePage({super.key});

  @override
  State<SkillMapHomePage> createState() => _SkillMapHomePageState();
}

class _SkillMapHomePageState extends State<SkillMapHomePage> {
  static const _titles = ['Skills', 'Map', 'Path', 'Settings'];
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_selectedIndex]),
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: const [
          _SkillsTab(),
          _FeatureTab(
            icon: Icons.account_tree_outlined,
            title: 'Build your skill map',
            message:
                'Your map will take shape as you connect skills and prerequisites.',
          ),
          _FeatureTab(
            icon: Icons.route_outlined,
            title: 'Choose a learning path',
            message:
                'Select a target skill to see the steps and prerequisites to learn first.',
          ),
          _FeatureTab(
            icon: Icons.settings_outlined,
            title: 'Settings',
            message: 'Light or dark appearance follows your device setting.',
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.school_outlined),
            selectedIcon: Icon(Icons.school),
            label: 'Skills',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_tree_outlined),
            selectedIcon: Icon(Icons.account_tree),
            label: 'Map',
          ),
          NavigationDestination(
            icon: Icon(Icons.route_outlined),
            selectedIcon: Icon(Icons.route),
            label: 'Path',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

class _SkillsTab extends ConsumerWidget {
  const _SkillsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final database = ref.watch(skillDatabaseProvider);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.school_outlined,
                size: 64,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 20),
              Text(
                'Plan what to learn next',
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Add skills, connect prerequisites, and track what you understand.',
                style: Theme.of(context).textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              database.when(
                data: (_) => const Text('Your local skill map is ready.'),
                error: (error, stackTrace) => SelectableText(
                  'Could not open the local skill database: $error',
                  textAlign: TextAlign.center,
                ),
                loading: () => const CircularProgressIndicator.adaptive(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeatureTab extends StatelessWidget {
  const _FeatureTab({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 64,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 20),
              Text(
                title,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                message,
                style: Theme.of(context).textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
