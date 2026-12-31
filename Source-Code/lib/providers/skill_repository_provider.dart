import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../repositories/skill_repository.dart';
import '../repositories/sqflite_skill_repository.dart';
import 'skill_database_provider.dart';

final skillRepositoryProvider = FutureProvider<SkillRepository>((ref) async {
  final database = await ref.watch(skillDatabaseProvider.future);
  return SqfliteSkillRepository(database);
});
