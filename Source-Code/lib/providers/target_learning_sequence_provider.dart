import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/skill.dart';
import '../services/learning_sequence.dart';
import 'skill_map_provider.dart';

final targetLearningSequenceProvider =
    FutureProvider.family<List<Skill>, String>((ref, targetSkillId) async {
  final mapData = await ref.watch(skillMapProvider.future);
  return learningSequenceForTarget(
    targetSkillId: targetSkillId,
    skills: mapData.skills,
    prerequisiteLinks: mapData.links,
  );
});
