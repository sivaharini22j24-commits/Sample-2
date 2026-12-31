import '../models/prerequisite_link.dart';
import '../models/skill.dart';

enum SkillStatus {
  locked,
  ready,
  understood,
}

SkillStatus skillStatusFor(Skill skill, Iterable<Skill> prerequisites) {
  if (skill.understood) {
    return SkillStatus.understood;
  }
  if (prerequisites.any((prerequisite) => !prerequisite.understood)) {
    return SkillStatus.locked;
  }
  return SkillStatus.ready;
}

class SkillStatusResolver {
  SkillStatusResolver({
    required Iterable<Skill> skills,
    required Iterable<PrerequisiteLink> links,
  }) : _skillsById = {for (final skill in skills) skill.id: skill} {
    for (final link in links) {
      if (!_skillsById.containsKey(link.skillId) ||
          !_skillsById.containsKey(link.prerequisiteId)) {
        throw StateError('A prerequisite link references a missing skill.');
      }
      _prerequisiteIdsBySkill
          .putIfAbsent(link.skillId, () => [])
          .add(link.prerequisiteId);
    }
  }

  final Map<String, Skill> _skillsById;
  final Map<String, List<String>> _prerequisiteIdsBySkill = {};

  SkillStatus statusFor(Skill skill) {
    if (!_skillsById.containsKey(skill.id)) {
      throw StateError('Skill "${skill.id}" is not part of this skill map.');
    }
    final prerequisites = [
      for (final prerequisiteId
          in _prerequisiteIdsBySkill[skill.id] ?? const <String>[])
        _skillsById[prerequisiteId]!,
    ];
    return skillStatusFor(skill, prerequisites);
  }

  Skill? suggestNextReadySkill(Iterable<Skill> skills) {
    final readySkills = [
      for (final skill in skills)
        if (statusFor(skill) == SkillStatus.ready) skill,
    ]..sort((left, right) {
        final nameComparison =
            left.name.toLowerCase().compareTo(right.name.toLowerCase());
        return nameComparison == 0
            ? left.id.compareTo(right.id)
            : nameComparison;
      });

    return readySkills.isEmpty ? null : readySkills.first;
  }
}
