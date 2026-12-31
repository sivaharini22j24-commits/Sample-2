import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';

import '../services/skill_database.dart';

final skillDatabaseProvider = FutureProvider<Database>((ref) async {
  final database = await openSkillDatabase();
  ref.onDispose(() => unawaited(database.close()));
  return database;
});
