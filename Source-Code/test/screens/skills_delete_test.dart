import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/main.dart';
import 'package:rainwater_calculator/models/deleted_skill.dart';
import 'package:rainwater_calculator/models/prerequisite_link.dart';
import 'package:rainwater_calculator/models/skill.dart';
import 'package:rainwater_calculator/models/skill_detail.dart';
import 'package:rainwater_calculator/providers/app_preferences_provider.dart';
import 'package:rainwater_calculator/providers/skill_repository_provider.dart';
import 'package:rainwater_calculator/repositories/skill_repository.dart';

class _MemorySkillRepository implements SkillRepository {
  _MemorySkillRepository({
    required List<Skill> skills,
    required List<PrerequisiteLink> links,
  }) : _skills = List.of(skills),
       links = List.of(links);

  final List<Skill> _skills;
  final List<PrerequisiteLink> links;

  @override
  Future<List<Skill>> getSkills() async => List.of(_skills);

  @override
  Future<Skill?> getSkill(String id) async {
    for (final skill in _skills) {
      if (skill.id == id) {
        return skill;
      }
    }
    return null;
  }

  @override
  Future<SkillDetail?> getSkillDetail(String id) async {
    final skill = await getSkill(id);
    if (skill == null) {
      return null;
    }

    final prerequisites = <Skill>[];
    final dependents = <Skill>[];
    for (final link in links) {
      if (link.skillId == id) {
        final prerequisite = await getSkill(link.prerequisiteId);
        if (prerequisite != null) prerequisites.add(prerequisite);
      }
      if (link.prerequisiteId == id) {
        final dependent = await getSkill(link.skillId);
        if (dependent != null) dependents.add(dependent);
      }
    }
    return SkillDetail(
      skill: skill,
      prerequisites: prerequisites,
      dependents: dependents,
    );
  }

  @override
  Future<void> createSkill(Skill skill) async {
    _skills.add(skill);
  }

  @override
  Future<bool> updateSkill(Skill skill) async {
    final index = _skills.indexWhere((item) => item.id == skill.id);
    if (index < 0) {
      return false;
    }
    _skills[index] = skill;
    return true;
  }

  @override
  Future<bool> deleteSkill(String id) async {
    return await deleteSkillWithLinks(id) != null;
  }

  @override
  Future<DeletedSkill?> deleteSkillWithLinks(String id) async {
    final index = _skills.indexWhere((skill) => skill.id == id);
    if (index < 0) {
      return null;
    }

    final skill = _skills.removeAt(index);
    final deletedLinks = links
        .where((link) => link.skillId == id || link.prerequisiteId == id)
        .toList();
    links.removeWhere(
      (link) => link.skillId == id || link.prerequisiteId == id,
    );
    return DeletedSkill(skill: skill, links: deletedLinks);
  }

  @override
  Future<void> restoreDeletedSkill(DeletedSkill deletedSkill) async {
    _skills.add(deletedSkill.skill);
    links.addAll(deletedSkill.links);
  }

  @override
  Future<List<PrerequisiteLink>> getPrerequisiteLinksForSkill(
    String skillId,
  ) async {
    return links.where((link) => link.skillId == skillId).toList();
  }

  @override
  Future<List<PrerequisiteLink>> getAllPrerequisiteLinks() async {
    return List.of(links);
  }

  @override
  Future<void> clearAllSkills() async {
    _skills.clear();
    links.clear();
  }

  @override
  Future<List<Skill>> getLearningSequence(String targetSkillId) async {
    throw UnimplementedError();
  }

  @override
  Future<bool> addPrerequisiteLink(PrerequisiteLink link) async {
    if (links.any(
      (existing) =>
          existing.skillId == link.skillId &&
          existing.prerequisiteId == link.prerequisiteId,
    )) {
      return false;
    }
    links.add(link);
    return true;
  }

  @override
  Future<bool> removePrerequisiteLink(PrerequisiteLink link) async {
    return links.remove(link);
  }
}

void main() {
  testWidgets(
    'swipe delete can undo and restore prerequisite links',
    (tester) async {
      final repository = _MemorySkillRepository(
        skills: const [
          Skill(id: 'dart', name: 'Dart'),
          Skill(id: 'flutter', name: 'Flutter'),
          Skill(id: 'algorithms', name: 'Algorithms'),
          Skill(id: 'programming', name: 'Programming'),
        ],
        links: const [
          PrerequisiteLink(skillId: 'flutter', prerequisiteId: 'dart'),
          PrerequisiteLink(skillId: 'algorithms', prerequisiteId: 'dart'),
          PrerequisiteLink(skillId: 'dart', prerequisiteId: 'programming'),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            skillRepositoryProvider.overrideWith((ref) async => repository),
          ],
          child: const SkillPrerequisiteApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.drag(
        find.byKey(const ValueKey('dart')),
        const Offset(-500, 0),
      );
      await tester.pumpAndSettle();

      expect(find.text('Dart'), findsNothing);
      expect(repository.links, isEmpty);
      expect(find.text('Dart deleted.'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();

      expect(find.text('Dart'), findsOneWidget);
      expect(repository.links, hasLength(3));
      expect(
        repository.links
            .map((link) => '${link.skillId}:${link.prerequisiteId}'),
        containsAll([
          'flutter:dart',
          'algorithms:dart',
          'dart:programming',
        ]),
      );
    },
  );

  testWidgets(
    'marking a skill understood refreshes list, map, path and details',
    (tester) async {
      final repository = _MemorySkillRepository(
        skills: const [
          Skill(id: 'basics', name: 'Basics'),
          Skill(id: 'flutter', name: 'Flutter'),
        ],
        links: const [
          PrerequisiteLink(skillId: 'flutter', prerequisiteId: 'basics'),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            skillRepositoryProvider.overrideWith((ref) async => repository),
          ],
          child: const SkillPrerequisiteApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Basics'));
      await tester.pumpAndSettle();
      expect(find.text('Ready'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Mark as understood').first);
      await tester.pumpAndSettle();
      expect((await repository.getSkill('basics'))?.understood, isTrue);
      expect(find.text('Understood'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);

      await tester.tap(find.text('Map').last);
      await tester.pumpAndSettle();
      expect(find.text('Understood'), findsOneWidget);

      await tester.tap(find.text('Path').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Flutter').last);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Mark as learning'), findsOneWidget);

      await tester.tap(find.text('Skills').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Basics'));
      await tester.pumpAndSettle();
      expect(find.text('Understood'), findsOneWidget);
      expect(find.byTooltip('Mark as learning'), findsOneWidget);
    },
  );

  testWidgets(
    'warns before marking a Locked skill understood and allows confirmation',
    (tester) async {
      final repository = _MemorySkillRepository(
        skills: const [
          Skill(id: 'basics', name: 'Basics'),
          Skill(id: 'flutter', name: 'Flutter'),
        ],
        links: const [
          PrerequisiteLink(skillId: 'flutter', prerequisiteId: 'basics'),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            skillRepositoryProvider.overrideWith((ref) async => repository),
          ],
          child: const SkillPrerequisiteApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Mark as understood').last);
      await tester.pumpAndSettle();

      expect(find.text('Prerequisites not understood'), findsOneWidget);
      expect(
        find.textContaining(
          'one or more prerequisites are not marked understood',
        ),
        findsOneWidget,
      );
      expect((await repository.getSkill('flutter'))?.understood, isFalse);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect((await repository.getSkill('flutter'))?.understood, isFalse);

      await tester.tap(find.byTooltip('Mark as understood').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mark anyway'));
      await tester.pumpAndSettle();

      expect((await repository.getSkill('flutter'))?.understood, isTrue);
    },
  );

  testWidgets(
    'sample roadmap adds skills and links once',
    (tester) async {
      final repository = _MemorySkillRepository(
        skills: const [],
        links: const [],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            skillRepositoryProvider.overrideWith((ref) async => repository),
          ],
          child: const SkillPrerequisiteApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Settings').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Load sample roadmap'));
      await tester.pumpAndSettle();

      expect(await repository.getSkills(), hasLength(5));
      expect(repository.links, hasLength(5));

      await tester.tap(find.text('Load sample roadmap'));
      await tester.pumpAndSettle();
      expect(repository.links, hasLength(5));
      expect(find.text('Sample roadmap is already loaded.'), findsOneWidget);
    },
  );

  testWidgets(
    'map nodes announce status and prerequisite relationships',
    (tester) async {
      final semantics = tester.ensureSemantics();
      addTearDown(semantics.dispose);
      final repository = _MemorySkillRepository(
        skills: const [
          Skill(id: 'basics', name: 'Basics'),
          Skill(id: 'flutter', name: 'Flutter'),
        ],
        links: const [
          PrerequisiteLink(skillId: 'flutter', prerequisiteId: 'basics'),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            skillRepositoryProvider.overrideWith((ref) async => repository),
          ],
          child: const SkillPrerequisiteApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Map').last);
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsLabel(
          'Basics. Ready. Prerequisites: none. Unlocks: Flutter.',
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          'Flutter. Locked. Prerequisites: Basics. Unlocks: none.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'reset removes all skill data after confirmation',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        appThemeModePreferenceKey: 'dark',
        appReduceMotionPreferenceKey: true,
      });
      final preferences = await SharedPreferences.getInstance();
      final repository = _MemorySkillRepository(
        skills: const [
          Skill(id: 'basics', name: 'Basics'),
          Skill(id: 'flutter', name: 'Flutter'),
        ],
        links: const [
          PrerequisiteLink(skillId: 'flutter', prerequisiteId: 'basics'),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            skillRepositoryProvider.overrideWith((ref) async => repository),
            sharedPreferencesProvider.overrideWithValue(preferences),
          ],
          child: const SkillPrerequisiteApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Settings').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reset all skill data'));
      await tester.pumpAndSettle();
      expect(find.text('Reset all skill data?'), findsOneWidget);

      await tester.tap(find.text('Reset data'));
      await tester.pumpAndSettle();
      expect(await repository.getSkills(), isEmpty);
      expect(repository.links, isEmpty);
      expect(
        find.text('Skill data reset. Saved preferences were kept.'),
        findsOneWidget,
      );
      expect(preferences.getString(appThemeModePreferenceKey), 'dark');
      expect(preferences.getBool(appReduceMotionPreferenceKey), isTrue);
    },
  );
}
