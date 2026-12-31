import 'package:flutter_test/flutter_test.dart';
import 'package:rainwater_calculator/models/prerequisite_link.dart';
import 'package:rainwater_calculator/models/skill.dart';
import 'package:rainwater_calculator/services/learning_sequence.dart';

void main() {
  const skills = [
    Skill(id: 'target', name: 'Machine learning'),
    Skill(id: 'math', name: 'Mathematics'),
    Skill(id: 'code', name: 'Coding'),
    Skill(id: 'unrelated', name: 'Unrelated skill'),
  ];
  const links = [
    PrerequisiteLink(skillId: 'target', prerequisiteId: 'math'),
    PrerequisiteLink(skillId: 'target', prerequisiteId: 'code'),
  ];

  test('returns only target and its prerequisites in dependency order', () {
    final sequence = learningSequenceForTarget(
      targetSkillId: 'target',
      skills: skills,
      prerequisiteLinks: links,
    );

    expect(sequence.map((skill) => skill.id), ['code', 'math', 'target']);
  });

  test('includes transitive prerequisites before their dependents', () {
    const transitiveLinks = [
      PrerequisiteLink(skillId: 'target', prerequisiteId: 'math'),
      PrerequisiteLink(skillId: 'math', prerequisiteId: 'code'),
    ];

    final sequence = learningSequenceForTarget(
      targetSkillId: 'target',
      skills: skills,
      prerequisiteLinks: transitiveLinks,
    );

    expect(sequence.map((skill) => skill.id), ['code', 'math', 'target']);
  });

  test('rejects unknown target skills', () {
    expect(
      () => learningSequenceForTarget(
        targetSkillId: 'missing',
        skills: skills,
        prerequisiteLinks: links,
      ),
      throwsArgumentError,
    );
  });

  test('detects cycles in stored prerequisite data', () {
    const circularLinks = [
      PrerequisiteLink(skillId: 'target', prerequisiteId: 'math'),
      PrerequisiteLink(skillId: 'math', prerequisiteId: 'target'),
    ];

    expect(
      () => learningSequenceForTarget(
        targetSkillId: 'target',
        skills: skills,
        prerequisiteLinks: circularLinks,
      ),
      throwsStateError,
    );
  });
}
