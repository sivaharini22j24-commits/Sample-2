import 'prerequisite_link.dart';
import 'skill.dart';

class DeletedSkill {
  DeletedSkill({
    required this.skill,
    required Iterable<PrerequisiteLink> links,
  }) : links = List.unmodifiable(links);

  final Skill skill;
  final List<PrerequisiteLink> links;
}
