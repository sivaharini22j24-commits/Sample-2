import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/skill.dart';
import 'skill_repository_provider.dart';

final skillListProvider = FutureProvider<List<Skill>>((ref) async {
  final repository = await ref.watch(skillRepositoryProvider.future);
  return repository.getSkills();
});
