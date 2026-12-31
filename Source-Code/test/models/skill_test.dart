import 'package:flutter_test/flutter_test.dart';
import 'package:rainwater_calculator/models/prerequisite_link.dart';
import 'package:rainwater_calculator/models/skill.dart';

void main() {
  test('Skill maps SQLite values including understood state', () {
    const skill = Skill(
      id: 'dart-basics',
      name: 'Dart basics',
      category: 'Programming',
      level: 'Beginner',
      notes: 'Start with types and functions.',
      understood: true,
    );

    expect(skill.toMap(), {
      'id': 'dart-basics',
      'name': 'Dart basics',
      'category': 'Programming',
      'level': 'Beginner',
      'notes': 'Start with types and functions.',
      'understood': 1,
    });
    expect(Skill.fromMap(skill.toMap()).understood, isTrue);
  });

  test('PrerequisiteLink maps its SQLite column names', () {
    const link = PrerequisiteLink(
      skillId: 'flutter',
      prerequisiteId: 'dart-basics',
    );

    expect(
      PrerequisiteLink.fromMap(link.toMap()).skillId,
      'flutter',
    );
    expect(
      PrerequisiteLink.fromMap(link.toMap()).prerequisiteId,
      'dart-basics',
    );
  });
}
