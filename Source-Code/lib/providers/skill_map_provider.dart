import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/skill_map_data.dart';
import 'skill_list_provider.dart';
import 'skill_repository_provider.dart';

final skillMapProvider = FutureProvider<SkillMapData>((ref) async {
  final skills = await ref.watch(skillListProvider.future);
  if (skills.isEmpty) {
    return SkillMapData(skills: skills, links: const []);
  }

  final repository = await ref.watch(skillRepositoryProvider.future);
  final linksBySkill = await Future.wait(
    skills.map(
      (skill) => repository.getPrerequisiteLinksForSkill(skill.id),
    ),
  );
  final links = linksBySkill.expand((skillLinks) => skillLinks);
  final skillIds = skills.map((skill) => skill.id).toSet();
  for (final link in links) {
    if (!skillIds.contains(link.skillId) ||
        !skillIds.contains(link.prerequisiteId)) {
      throw StateError(
        'The prerequisite map contains a link to a missing skill.',
      );
    }
  }

  return SkillMapData(skills: skills, links: links);
});
