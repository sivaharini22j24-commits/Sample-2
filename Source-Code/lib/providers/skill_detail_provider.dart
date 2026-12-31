import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/skill_detail.dart';
import 'skill_repository_provider.dart';

final skillDetailProvider =
    FutureProvider.family<SkillDetail?, String>((ref, skillId) async {
  final repository = await ref.watch(skillRepositoryProvider.future);
  return repository.getSkillDetail(skillId);
});
