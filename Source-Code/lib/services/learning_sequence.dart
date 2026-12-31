import 'dart:collection';

import '../models/prerequisite_link.dart';
import '../models/skill.dart';

List<Skill> learningSequenceForTarget({
  required String targetSkillId,
  required Iterable<Skill> skills,
  required Iterable<PrerequisiteLink> prerequisiteLinks,
}) {
  final skillsById = {for (final skill in skills) skill.id: skill};
  if (!skillsById.containsKey(targetSkillId)) {
    throw ArgumentError.value(
      targetSkillId,
      'targetSkillId',
      'No skill exists with this ID.',
    );
  }

  final prerequisitesBySkill = <String, Set<String>>{};
  for (final link in prerequisiteLinks) {
    if (!skillsById.containsKey(link.skillId) ||
        !skillsById.containsKey(link.prerequisiteId)) {
      throw StateError('A prerequisite link references a missing skill.');
    }
    prerequisitesBySkill
        .putIfAbsent(link.skillId, () => <String>{})
        .add(link.prerequisiteId);
  }

  final requiredSkillIds = <String>{};
  final pending = <String>[targetSkillId];
  while (pending.isNotEmpty) {
    final skillId = pending.removeLast();
    if (requiredSkillIds.add(skillId)) {
      pending.addAll(prerequisitesBySkill[skillId] ?? const <String>{});
    }
  }

  final prerequisiteCount = <String, int>{};
  final dependentsByPrerequisite = <String, Set<String>>{};
  for (final skillId in requiredSkillIds) {
    final prerequisites = prerequisitesBySkill[skillId] ?? const <String>{};
    prerequisiteCount[skillId] = prerequisites.length;
    for (final prerequisiteId in prerequisites) {
      dependentsByPrerequisite
          .putIfAbsent(prerequisiteId, () => <String>{})
          .add(skillId);
    }
  }

  final ready = SplayTreeSet<Skill>((left, right) {
    final nameComparison =
        left.name.toLowerCase().compareTo(right.name.toLowerCase());
    return nameComparison == 0 ? left.id.compareTo(right.id) : nameComparison;
  });
  for (final entry in prerequisiteCount.entries) {
    if (entry.value == 0) {
      ready.add(skillsById[entry.key]!);
    }
  }

  final sequence = <Skill>[];
  while (ready.isNotEmpty) {
    final skill = ready.first;
    ready.remove(skill);
    sequence.add(skill);

    for (final dependentId
        in dependentsByPrerequisite[skill.id] ?? const <String>{}) {
      final remaining = prerequisiteCount.update(
        dependentId,
        (count) => count - 1,
      );
      if (remaining == 0) {
        ready.add(skillsById[dependentId]!);
      }
    }
  }

  if (sequence.length != requiredSkillIds.length) {
    throw StateError(
      'Cannot create a learning sequence because prerequisites contain a cycle.',
    );
  }

  return sequence;
}
