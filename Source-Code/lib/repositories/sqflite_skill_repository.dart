import 'package:sqflite/sqflite.dart';

import '../models/deleted_skill.dart';
import '../models/prerequisite_link.dart';
import '../models/skill.dart';
import '../models/skill_detail.dart';
import '../services/learning_sequence.dart';
import '../services/prerequisite_validator.dart';
import 'skill_repository.dart';

class SqfliteSkillRepository implements SkillRepository {
  const SqfliteSkillRepository(this._database);

  final Database _database;

  @override
  Future<List<Skill>> getSkills() async {
    final rows = await _database.query(
      'skills',
      orderBy: 'name COLLATE NOCASE',
    );
    return rows.map(Skill.fromMap).toList(growable: false);
  }

  @override
  Future<Skill?> getSkill(String id) async {
    final rows = await _database.query(
      'skills',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : Skill.fromMap(rows.single);
  }

  @override
  Future<SkillDetail?> getSkillDetail(String id) {
    return _database.transaction((transaction) async {
      final skillRows = await transaction.query(
        'skills',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (skillRows.isEmpty) {
        return null;
      }

      final prerequisiteRows = await transaction.rawQuery(
        '''
        SELECT prerequisite.*
        FROM skills AS prerequisite
        INNER JOIN skill_prerequisites AS link
          ON link.prerequisite_id = prerequisite.id
        WHERE link.skill_id = ?
        ORDER BY prerequisite.name COLLATE NOCASE
        ''',
        [id],
      );
      final dependentRows = await transaction.rawQuery(
        '''
        SELECT dependent.*
        FROM skills AS dependent
        INNER JOIN skill_prerequisites AS link
          ON link.skill_id = dependent.id
        WHERE link.prerequisite_id = ?
        ORDER BY dependent.name COLLATE NOCASE
        ''',
        [id],
      );

      return SkillDetail(
        skill: Skill.fromMap(skillRows.single),
        prerequisites: prerequisiteRows.map(Skill.fromMap),
        dependents: dependentRows.map(Skill.fromMap),
      );
    });
  }

  @override
  Future<void> createSkill(Skill skill) async {
    await _database.insert('skills', skill.toMap());
  }

  @override
  Future<bool> updateSkill(Skill skill) async {
    final updatedRows = await _database.update(
      'skills',
      skill.toMap(),
      where: 'id = ?',
      whereArgs: [skill.id],
    );
    return updatedRows > 0;
  }

  @override
  Future<bool> deleteSkill(String id) async {
    return await deleteSkillWithLinks(id) != null;
  }

  @override
  Future<DeletedSkill?> deleteSkillWithLinks(String id) {
    return _database.transaction((transaction) async {
      final skillRows = await transaction.query(
        'skills',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (skillRows.isEmpty) {
        return null;
      }

      final linkRows = await transaction.query(
        'skill_prerequisites',
        where: 'skill_id = ? OR prerequisite_id = ?',
        whereArgs: [id, id],
      );
      final deletedRows = await transaction.delete(
        'skills',
        where: 'id = ?',
        whereArgs: [id],
      );
      if (deletedRows != 1) {
        throw StateError('Could not delete skill "$id".');
      }

      return DeletedSkill(
        skill: Skill.fromMap(skillRows.single),
        links: linkRows.map(PrerequisiteLink.fromMap),
      );
    });
  }

  @override
  Future<void> restoreDeletedSkill(DeletedSkill deletedSkill) {
    return _database.transaction((transaction) async {
      await transaction.insert('skills', deletedSkill.skill.toMap());
      for (final link in deletedSkill.links) {
        await transaction.insert('skill_prerequisites', link.toMap());
      }
    });
  }

  @override
  Future<List<PrerequisiteLink>> getPrerequisiteLinksForSkill(
    String skillId,
  ) async {
    final rows = await _database.query(
      'skill_prerequisites',
      where: 'skill_id = ?',
      whereArgs: [skillId],
      orderBy: 'prerequisite_id',
    );
    return rows.map(PrerequisiteLink.fromMap).toList(growable: false);
  }

  @override
  Future<List<PrerequisiteLink>> getAllPrerequisiteLinks() async {
    final rows = await _database.query(
      'skill_prerequisites',
      orderBy: 'skill_id, prerequisite_id',
    );
    return rows.map(PrerequisiteLink.fromMap).toList(growable: false);
  }

  @override
  Future<void> clearAllSkills() async {
    await _database.transaction((transaction) async {
      await transaction.delete('skills');
    });
  }

  @override
  Future<List<Skill>> getLearningSequence(String targetSkillId) async {
    return _database.transaction((transaction) async {
      final skillRows = await transaction.query(
        'skills',
        orderBy: 'name COLLATE NOCASE',
      );
      final prerequisiteRows = await transaction.query('skill_prerequisites');

      return learningSequenceForTarget(
        targetSkillId: targetSkillId,
        skills: skillRows.map(Skill.fromMap),
        prerequisiteLinks: prerequisiteRows.map(PrerequisiteLink.fromMap),
      );
    });
  }

  @override
  Future<bool> addPrerequisiteLink(PrerequisiteLink link) async {
    return _database.transaction((transaction) async {
      final existing = await transaction.query(
        'skill_prerequisites',
        columns: ['skill_id'],
        where: 'skill_id = ? AND prerequisite_id = ?',
        whereArgs: [link.skillId, link.prerequisiteId],
        limit: 1,
      );
      if (existing.isNotEmpty) {
        return false;
      }

      final existingRows = await transaction.query('skill_prerequisites');
      validatePrerequisiteLink(
        link,
        existingRows.map(PrerequisiteLink.fromMap),
      );
      await transaction.insert('skill_prerequisites', link.toMap());
      return true;
    });
  }

  @override
  Future<bool> removePrerequisiteLink(PrerequisiteLink link) async {
    final deletedRows = await _database.delete(
      'skill_prerequisites',
      where: 'skill_id = ? AND prerequisite_id = ?',
      whereArgs: [link.skillId, link.prerequisiteId],
    );
    return deletedRows > 0;
  }
}
