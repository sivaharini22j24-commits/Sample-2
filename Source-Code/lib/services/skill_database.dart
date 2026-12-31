import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

Future<Database> openSkillDatabase() async {
  final databasePath = path.join(
    await getDatabasesPath(),
    'skill_prerequisite_map.db',
  );

  return openDatabase(
    databasePath,
    version: 2,
    onConfigure: (database) async {
      await database.execute('PRAGMA foreign_keys = ON');
    },
    onCreate: (database, version) => _createSchema(database),
    onUpgrade: (database, oldVersion, newVersion) async {
      if (oldVersion < 2) {
        await _migrateV1ToV2(database);
      }
    },
  );
}

Future<void> _createSchema(DatabaseExecutor database) async {
  await _createSkillsTable(database);
  await _createPrerequisitesTable(database);
}

Future<void> _createSkillsTable(DatabaseExecutor database) {
  return database.execute('''
    CREATE TABLE skills (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL CHECK (length(trim(name)) > 0),
      category TEXT,
      level TEXT,
      notes TEXT,
      understood INTEGER NOT NULL DEFAULT 0
        CHECK (understood IN (0, 1))
    )
  ''');
}

Future<void> _createPrerequisitesTable(DatabaseExecutor database) {
  return database.execute('''
    CREATE TABLE skill_prerequisites (
      skill_id TEXT NOT NULL,
      prerequisite_id TEXT NOT NULL,
      PRIMARY KEY (skill_id, prerequisite_id),
      CHECK (skill_id <> prerequisite_id),
      FOREIGN KEY (skill_id) REFERENCES skills (id) ON DELETE CASCADE,
      FOREIGN KEY (prerequisite_id) REFERENCES skills (id) ON DELETE CASCADE
    )
  ''');
}

Future<void> _migrateV1ToV2(Database database) async {
  await database.execute('''
    CREATE TEMP TABLE skill_prerequisites_v1 AS
    SELECT skill_id, prerequisite_id FROM skill_prerequisites
  ''');
  await database.execute('DROP TABLE skill_prerequisites');
  await database.execute('ALTER TABLE skills RENAME TO skills_v1');
  await _createSkillsTable(database);
  await database.execute('''
    INSERT INTO skills (id, name, category, level, notes, understood)
    SELECT id, title, NULL, NULL, description, is_understood
    FROM skills_v1
  ''');
  await database.execute('DROP TABLE skills_v1');
  await _createPrerequisitesTable(database);
  await database.execute('''
    INSERT INTO skill_prerequisites (skill_id, prerequisite_id)
    SELECT skill_id, prerequisite_id FROM skill_prerequisites_v1
  ''');
  await database.execute('DROP TABLE skill_prerequisites_v1');
}
