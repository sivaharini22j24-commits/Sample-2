import '../models/prerequisite_link.dart';
import '../models/skill.dart';
import '../repositories/skill_repository.dart';

const sampleRoadmapSkills = [
  Skill(
    id: 'sample-programming-basics',
    name: 'Programming basics',
    category: 'Programming',
    level: 'Beginner',
    notes: 'Variables, conditions, and functions.',
    understood: true,
  ),
  Skill(
    id: 'sample-dart-foundations',
    name: 'Dart foundations',
    category: 'Dart',
    level: 'Beginner',
    notes: 'Types, collections, and functions.',
  ),
  Skill(
    id: 'sample-flutter-widgets',
    name: 'Flutter widgets',
    category: 'Flutter',
    level: 'Beginner',
    notes: 'Compose interfaces from widgets.',
  ),
  Skill(
    id: 'sample-async-programming',
    name: 'Asynchronous programming',
    category: 'Dart',
    level: 'Intermediate',
    notes: 'Futures, async, and await.',
  ),
  Skill(
    id: 'sample-riverpod-state',
    name: 'Riverpod state management',
    category: 'Flutter',
    level: 'Intermediate',
    notes: 'Share and update application state.',
  ),
];

const sampleRoadmapLinks = [
  PrerequisiteLink(
    skillId: 'sample-dart-foundations',
    prerequisiteId: 'sample-programming-basics',
  ),
  PrerequisiteLink(
    skillId: 'sample-flutter-widgets',
    prerequisiteId: 'sample-dart-foundations',
  ),
  PrerequisiteLink(
    skillId: 'sample-async-programming',
    prerequisiteId: 'sample-dart-foundations',
  ),
  PrerequisiteLink(
    skillId: 'sample-riverpod-state',
    prerequisiteId: 'sample-flutter-widgets',
  ),
  PrerequisiteLink(
    skillId: 'sample-riverpod-state',
    prerequisiteId: 'sample-async-programming',
  ),
];

Future<bool> loadSampleRoadmap(SkillRepository repository) async {
  final existingById = <String, Skill?>{};
  for (final sampleSkill in sampleRoadmapSkills) {
    final existing = await repository.getSkill(sampleSkill.id);
    if (existing != null && existing.name != sampleSkill.name) {
      throw StateError(
        'A different skill already uses sample ID "${sampleSkill.id}".',
      );
    }
    existingById[sampleSkill.id] = existing;
  }

  var changed = false;
  for (final sampleSkill in sampleRoadmapSkills) {
    if (existingById[sampleSkill.id] == null) {
      await repository.createSkill(sampleSkill);
      changed = true;
    }
  }
  for (final link in sampleRoadmapLinks) {
    if (await repository.addPrerequisiteLink(link)) {
      changed = true;
    }
  }

  return changed;
}
