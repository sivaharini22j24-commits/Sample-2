import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

final skillDatabaseProvider = FutureProvider<Database>((ref) async {
  final databasePath = path.join(
    await getDatabasesPath(),
    'skill_prerequisite_map.db',
  );
  final database = await openDatabase(
    databasePath,
    version: 1,
    onConfigure: (database) async {
      await database.execute('PRAGMA foreign_keys = ON');
    },
    onCreate: (database, version) async {
      await database.execute('''
        CREATE TABLE skills (
          id TEXT PRIMARY KEY,
          title TEXT NOT NULL CHECK (length(trim(title)) > 0),
          description TEXT,
          is_understood INTEGER NOT NULL DEFAULT 0
            CHECK (is_understood IN (0, 1))
        )
      ''');
      await database.execute('''
        CREATE TABLE skill_prerequisites (
          skill_id TEXT NOT NULL,
          prerequisite_id TEXT NOT NULL,
          PRIMARY KEY (skill_id, prerequisite_id),
          CHECK (skill_id <> prerequisite_id),
          FOREIGN KEY (skill_id) REFERENCES skills (id) ON DELETE CASCADE,
          FOREIGN KEY (prerequisite_id) REFERENCES skills (id) ON DELETE CASCADE
        )
      ''');
    },
  );
  ref.onDispose(() => unawaited(database.close()));
  return database;
});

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
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF365DA8),
    );

    return MaterialApp(
      title: 'Skill Prerequisite Map',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: colorScheme,
        useMaterial3: true,
      ),
      home: const SkillMapHomePage(),
    );
  }
}

class SkillMapHomePage extends ConsumerWidget {
  const SkillMapHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final database = ref.watch(skillDatabaseProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Skill Map'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.account_tree_outlined,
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
      ),
    );
  }
}
