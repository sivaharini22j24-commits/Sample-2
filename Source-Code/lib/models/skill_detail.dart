import 'skill.dart';

class SkillDetail {
  SkillDetail({
    required this.skill,
    required Iterable<Skill> prerequisites,
    required Iterable<Skill> dependents,
  }) : prerequisites = List.unmodifiable(prerequisites),
       dependents = List.unmodifiable(dependents);

  final Skill skill;
  final List<Skill> prerequisites;
  final List<Skill> dependents;
}
