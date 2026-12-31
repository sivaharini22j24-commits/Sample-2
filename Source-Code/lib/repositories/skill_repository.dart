import '../models/prerequisite_link.dart';
import '../models/skill.dart';

abstract interface class SkillRepository {
  Future<List<Skill>> getSkills();

  Future<Skill?> getSkill(String id);

  Future<void> createSkill(Skill skill);

  Future<bool> updateSkill(Skill skill);

  Future<bool> deleteSkill(String id);

  Future<List<PrerequisiteLink>> getPrerequisiteLinksForSkill(String skillId);

  /// Returns false when this prerequisite link already exists.
  Future<bool> addPrerequisiteLink(PrerequisiteLink link);

  Future<bool> removePrerequisiteLink(PrerequisiteLink link);
}
