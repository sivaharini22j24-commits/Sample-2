import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rainwater_calculator/models/prerequisite_link.dart';
import 'package:rainwater_calculator/models/skill.dart';
import 'package:rainwater_calculator/providers/skill_repository_provider.dart';
import 'package:rainwater_calculator/repositories/skill_repository.dart';
import 'package:rainwater_calculator/services/prerequisite_validator.dart';
import 'package:rainwater_calculator/widgets/prerequisite_picker_dialog.dart';

class _PickerRepository implements SkillRepository {
  _PickerRepository({
    required this.skills,
    required List<PrerequisiteLink> links,
  }) : links = List.of(links);

  final List<Skill> skills;
  final List<PrerequisiteLink> links;

  @override
  Future<List<Skill>> getSkills() async => skills;

  @override
  Future<bool> addPrerequisiteLink(PrerequisiteLink link) async {
    final exists = links.any(
      (existing) =>
          existing.skillId == link.skillId &&
          existing.prerequisiteId == link.prerequisiteId,
    );
    if (exists) {
      return false;
    }

    validatePrerequisiteLink(link, links);
    links.add(link);
    return true;
  }

  @override
  Future<bool> removePrerequisiteLink(PrerequisiteLink link) async {
    final index = links.indexWhere(
      (existing) =>
          existing.skillId == link.skillId &&
          existing.prerequisiteId == link.prerequisiteId,
    );
    if (index < 0) {
      return false;
    }
    links.removeAt(index);
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _pickerApp(_PickerRepository repository) {
  return ProviderScope(
    overrides: [
      skillRepositoryProvider.overrideWith((ref) async => repository),
    ],
    child: const MaterialApp(
      home: PrerequisitePickerDialog(
        skillId: 'dart',
        initialPrerequisiteIds: {},
      ),
    ),
  );
}

void main() {
  testWidgets(
    'search filters candidates and selections link or unlink',
    (tester) async {
      final repository = _PickerRepository(
        skills: const [
          Skill(id: 'dart', name: 'Dart'),
          Skill(id: 'flutter', name: 'Flutter'),
          Skill(id: 'logic', name: 'Logic'),
        ],
        links: const [],
      );

      await tester.pumpWidget(_pickerApp(repository));
      await tester.pumpAndSettle();

      expect(find.text('Dart'), findsNothing);
      await tester.enterText(find.byType(TextField), 'flut');
      await tester.pump();
      expect(find.text('Flutter'), findsOneWidget);
      expect(find.text('Logic'), findsNothing);

      await tester.tap(find.text('Flutter'));
      await tester.pumpAndSettle();
      expect(
        repository.links
            .map((link) => '${link.skillId}:${link.prerequisiteId}'),
        ['dart:flutter'],
      );

      await tester.tap(find.text('Flutter'));
      await tester.pumpAndSettle();
      expect(repository.links, isEmpty);
    },
  );

  testWidgets(
    'cycle rejection is shown in the picker',
    (tester) async {
      final repository = _PickerRepository(
        skills: const [
          Skill(id: 'dart', name: 'Dart'),
          Skill(id: 'flutter', name: 'Flutter'),
        ],
        links: const [
          PrerequisiteLink(skillId: 'flutter', prerequisiteId: 'dart'),
        ],
      );

      await tester.pumpWidget(_pickerApp(repository));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Flutter'));
      await tester.pumpAndSettle();

      expect(
        find.text('This prerequisite would create a circular dependency.'),
        findsOneWidget,
      );
      expect(repository.links, hasLength(1));
    },
  );
}
