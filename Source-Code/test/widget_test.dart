import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rainwater_calculator/main.dart';
import 'package:rainwater_calculator/models/prerequisite_link.dart';
import 'package:rainwater_calculator/models/skill.dart';
import 'package:rainwater_calculator/models/skill_detail.dart';
import 'package:rainwater_calculator/models/skill_map_data.dart';
import 'package:rainwater_calculator/providers/skill_detail_provider.dart';
import 'package:rainwater_calculator/providers/skill_list_provider.dart';
import 'package:rainwater_calculator/providers/skill_map_provider.dart';

Widget _appWithSkills(
  List<Skill> skills, {
  List<PrerequisiteLink> links = const [],
}) {
  return ProviderScope(
    overrides: [
      skillListProvider.overrideWith((ref) async => skills),
      skillMapProvider.overrideWith(
        (ref) async => SkillMapData(skills: skills, links: links),
      ),
    ],
    child: const SkillPrerequisiteApp(),
  );
}

void main() {
  testWidgets(
    'empty skills list explains how to get started',
    (tester) async {
      await tester.pumpWidget(_appWithSkills(const []));
      await tester.pumpAndSettle();

      expect(find.text('No skills yet'), findsOneWidget);
      expect(
        find.text(
          'Skills you add will appear here. Start with a topic you want to learn.',
        ),
        findsOneWidget,
      );
      expect(
        Theme.of(tester.element(find.text('No skills yet'))).useMaterial3,
        isTrue,
      );
    },
  );

  testWidgets(
    'skills render as cards with metadata and understanding state',
    (tester) async {
      await tester.pumpWidget(
        _appWithSkills([
          const Skill(
            id: 'dart',
            name: 'Dart',
            category: 'Programming',
            level: 'Beginner',
            notes: 'Learn types and functions.',
            understood: true,
          ),
        ]),
      );
      await tester.pumpAndSettle();

      expect(find.text('Dart'), findsOneWidget);
      expect(find.text('Programming • Beginner'), findsOneWidget);
      expect(find.text('Learn types and functions.'), findsOneWidget);
      expect(find.text('Understood'), findsOneWidget);
    },
  );

  testWidgets(
    'suggests the first Ready skill by name and skips Locked skills',
    (tester) async {
      await tester.pumpWidget(
        _appWithSkills(
          const [
            Skill(id: 'locked', name: 'Aardvark'),
            Skill(id: 'basics', name: 'Basics'),
            Skill(id: 'zulu', name: 'Zulu'),
            Skill(id: 'alpha', name: 'Alpha'),
          ],
          links: const [
            PrerequisiteLink(
              skillId: 'locked',
              prerequisiteId: 'basics',
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Suggested next skill'), findsOneWidget);
      expect(
        find.text('Alpha is Ready to learn; all prerequisites are understood.'),
        findsOneWidget,
      );
      expect(
        find.text(
          'Aardvark is Ready to learn; all prerequisites are understood.',
        ),
        findsNothing,
      );
    },
  );

  testWidgets(
    'search, category and status filters narrow the skill list',
    (tester) async {
      await tester.pumpWidget(
        _appWithSkills(
          const [
            Skill(id: 'basics', name: 'Basics', category: 'Fundamentals'),
            Skill(id: 'flutter', name: 'Flutter', category: 'Mobile'),
            Skill(
              id: 'flutter-web',
              name: 'Flutter Web',
              category: 'Programming',
            ),
            Skill(
              id: 'completed',
              name: 'Completed Flutter',
              category: 'Programming',
              understood: true,
            ),
            Skill(id: 'uncategorized', name: 'Flutter notes'),
          ],
          links: const [
            PrerequisiteLink(
              skillId: 'flutter',
              prerequisiteId: 'basics',
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('skill-search')),
        'Flutter',
      );
      await tester.pumpAndSettle();
      expect(find.text('Flutter'), findsOneWidget);
      expect(find.text('Flutter Web'), findsOneWidget);
      expect(find.text('Completed Flutter'), findsOneWidget);
      expect(find.text('Flutter notes'), findsOneWidget);

      await tester.tap(find.byType(DropdownButtonFormField<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mobile').last);
      await tester.pumpAndSettle();
      expect(find.text('Flutter'), findsOneWidget);
      expect(find.text('Flutter Web'), findsNothing);
      expect(find.text('Completed Flutter'), findsNothing);

      await tester.tap(find.byType(DropdownButtonFormField<String>).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ready').last);
      await tester.pumpAndSettle();
      expect(
        find.text('No skills match your search or filters.'),
        findsOneWidget,
      );
      expect(find.text('Flutter'), findsNothing);

      await tester.tap(find.byType(DropdownButtonFormField<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Uncategorized (no category)').last);
      await tester.pumpAndSettle();
      expect(find.text('Flutter notes'), findsOneWidget);
      expect(find.text('Flutter'), findsNothing);
    },
  );

  testWidgets(
    'shows overall and expandable per-category progress percentages',
    (tester) async {
      await tester.pumpWidget(
        _appWithSkills(const [
          Skill(id: 'dart', name: 'Dart', category: 'Programming'),
          Skill(
            id: 'flutter',
            name: 'Flutter',
            category: 'Programming',
            understood: true,
          ),
        ]),
      );
      await tester.pumpAndSettle();

      expect(find.text('Overall progress'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);
      expect(find.text('1 of 2 skills understood'), findsOneWidget);

      await tester.tap(find.text('Overall progress'));
      await tester.pumpAndSettle();
      expect(find.text('Per-category progress'), findsOneWidget);
      final programmingProgress = find.byKey(
        const ValueKey('category-progress-Programming'),
      );
      expect(
        find.descendant(
          of: programmingProgress,
          matching: find.text('Programming'),
        ),
        findsOneWidget,
      );
      expect(find.text('50% (1/2)'), findsOneWidget);
    },
  );

  testWidgets(
    'add skill form validates a required name',
    (tester) async {
      await tester.pumpWidget(_appWithSkills(const []));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add skill'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pump();

      expect(find.text('Enter a skill name.'), findsOneWidget);
    },
  );

  testWidgets(
    'skill details show prerequisites and dependents and allow editing',
    (tester) async {
      const skill = Skill(
        id: 'dart',
        name: 'Dart',
        category: 'Programming',
      );
      final detail = SkillDetail(
        skill: skill,
        prerequisites: const [Skill(id: 'basics', name: 'Programming basics')],
        dependents: const [Skill(id: 'flutter', name: 'Flutter')],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            skillListProvider.overrideWith((ref) async => [skill]),
            skillMapProvider.overrideWith(
              (ref) async => SkillMapData(
                skills: [skill],
                links: const [],
              ),
            ),
            skillDetailProvider('dart').overrideWith((ref) async => detail),
          ],
          child: const SkillPrerequisiteApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Dart'));
      await tester.pumpAndSettle();

      expect(find.text('Prerequisites'), findsOneWidget);
      expect(find.text('Programming basics'), findsOneWidget);
      expect(find.text('Skills that depend on this'), findsOneWidget);
      expect(find.text('Flutter'), findsOneWidget);

      await tester.tap(find.byTooltip('Edit skill'));
      await tester.pumpAndSettle();

      expect(find.text('Edit skill'), findsOneWidget);
      final nameField = tester.widget<TextFormField>(
        find.byType(TextFormField).first,
      );
      expect(nameField.controller?.text, 'Dart');
    },
  );

  testWidgets(
    'bottom navigation switches between all four destinations',
    (tester) async {
      await tester.pumpWidget(_appWithSkills(const []));

      final navigation = tester.widget<NavigationBar>(
        find.byType(NavigationBar),
      );
      expect(
        navigation.destinations.map(
          (destination) => (destination as NavigationDestination).label,
        ),
        ['Skills', 'Map', 'Path', 'Settings'],
      );

      await tester.tap(find.text('Map').last);
      await tester.pumpAndSettle();

      expect(find.text('No skills to map yet'), findsOneWidget);

      await tester.tap(find.text('Path').last);
      await tester.pump();

      expect(find.text('Choose a learning path'), findsOneWidget);
    },
  );

  testWidgets(
    'app provides light and dark themes following system mode',
    (tester) async {
      await tester.pumpWidget(_appWithSkills(const []));

      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.theme?.brightness, Brightness.light);
      expect(app.darkTheme?.brightness, Brightness.dark);
      expect(app.themeMode, ThemeMode.system);
    },
  );
}
