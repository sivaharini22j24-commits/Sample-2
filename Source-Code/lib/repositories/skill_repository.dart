import '../models/deleted_skill.dart';
import '../models/prerequisite_link.dart';
import '../models/skill.dart';
import '../models/skill_detail.dart';

abstract interface class SkillRepository {
  Future<List<Skill>> getSkills();

  Future<Skill?> getSkill(String id);

  /// Returns the skill and the direct skills before and after it in the map.
  Future<SkillDetail?> getSkillDetail(String id);

  Future<void> createSkill(Skill skill);

  Future<bool> updateSkill(Skill skill);

  Future<bool> deleteSkill(String id);

  Future<DeletedSkill?> deleteSkillWithLinks(String id);

  Future<void> restoreDeletedSkill(DeletedSkill deletedSkill);

  Future<List<PrerequisiteLink>> getPrerequisiteLinksForSkill(String skillId);

  Future<List<PrerequisiteLink>> getAllPrerequisiteLinks();

  Future<void> clearAllSkills();

  /// Returns a deterministic learning order for the target and its prerequisites.
  Future<List<Skill>> getLearningSequence(String targetSkillId);

  /// Returns false for a duplicate; throws a readable error for self-links or
  /// cycles.
  Future<bool> addPrerequisiteLink(PrerequisiteLink link);

  Future<bool> removePrerequisiteLink(PrerequisiteLink link);
}
