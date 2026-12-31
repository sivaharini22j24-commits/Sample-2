import 'prerequisite_link.dart';
import 'skill.dart';

class SkillMapData {
  SkillMapData({
    required Iterable<Skill> skills,
    required Iterable<PrerequisiteLink> links,
  }) : skills = List.unmodifiable(skills),
       links = List.unmodifiable(links);

  final List<Skill> skills;
  final List<PrerequisiteLink> links;
}
