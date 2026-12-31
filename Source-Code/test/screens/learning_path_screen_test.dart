import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rainwater_calculator/models/prerequisite_link.dart';
import 'package:rainwater_calculator/models/skill.dart';
import 'package:rainwater_calculator/models/skill_map_data.dart';
import 'package:rainwater_calculator/providers/skill_map_provider.dart';
import 'package:rainwater_calculator/screens/learning_path_screen.dart';

Widget _pathApp(SkillMapData data) {
  return ProviderScope(
    overrides: [
      skillMapProvider.overrideWith((ref) async => data),
    ],
    child: const MaterialApp(
      home: Scaffold(body: LearningPathScreen()),
    ),
  );
}

void main() {
  testWidgets(
    'target selection shows numbered prerequisite-first steps',
    (tester) async {
      await tester.pumpWidget(
        _pathApp(
          SkillMapData(
            skills: const [
              Skill(id: 'flutter', name: 'Flutter'),
              Skill(id: 'dart', name: 'Dart'),
              Skill(id: 'basics', name: 'Basics', understood: true),
              Skill(id: 'unrelated', name: 'Unrelated'),
            ],
            links: const [
              PrerequisiteLink(skillId: 'dart', prerequisiteId: 'basics'),
              PrerequisiteLink(skillId: 'flutter', prerequisiteId: 'dart'),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Choose a learning path'), findsOneWidget);
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Flutter').last);
      await tester.pumpAndSettle();

      expect(find.text('1'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('Basics'), findsOneWidget);
      expect(find.text('Dart'), findsOneWidget);
      expect(find.text('Understood'), findsOneWidget);
      expect(find.text('Ready'), findsOneWidget);
      expect(find.text('Locked'), findsOneWidget);
      expect(find.text('Unrelated'), findsNothing);
      expect(
        tester.getTopLeft(find.text('Basics')).dy,
        lessThan(tester.getTopLeft(find.text('Dart')).dy),
      );
      expect(
        tester.getTopLeft(find.text('Dart')).dy,
        lessThan(tester.getTopLeft(find.text('Flutter').last).dy),
      );
      expect(find.byTooltip('Mark as learning'), findsOneWidget);
    },
  );

  testWidgets(
    'empty skill data explains how to start a learning path',
    (tester) async {
      await tester.pumpWidget(
        _pathApp(SkillMapData(skills: const [], links: const [])),
      );
      await tester.pumpAndSettle();

      expect(find.text('Choose a learning path'), findsOneWidget);
      expect(
        find.text('Add a skill before creating a learning path.'),
        findsOneWidget,
      );
      expect(find.byType(DropdownButtonFormField<String>), findsNothing);
    },
  );
}
