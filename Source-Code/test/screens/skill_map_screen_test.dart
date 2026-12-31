import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphview/GraphView.dart';

import 'package:rainwater_calculator/models/prerequisite_link.dart';
import 'package:rainwater_calculator/models/skill.dart';
import 'package:rainwater_calculator/models/skill_map_data.dart';
import 'package:rainwater_calculator/providers/skill_map_provider.dart';
import 'package:rainwater_calculator/screens/skill_map_screen.dart';

Widget _mapApp(SkillMapData data) {
  return ProviderScope(
    overrides: [
      skillMapProvider.overrideWith((ref) async => data),
    ],
    child: const MaterialApp(
      home: Scaffold(body: SkillMapScreen()),
    ),
  );
}

void main() {
  testWidgets(
    'renders a layered map with prerequisite-to-skill arrows',
    (tester) async {
      await tester.pumpWidget(
        _mapApp(
          SkillMapData(
            skills: const [
              Skill(id: 'basics', name: 'Programming basics'),
              Skill(id: 'flutter', name: 'Flutter'),
            ],
            links: const [
              PrerequisiteLink(
                skillId: 'flutter',
                prerequisiteId: 'basics',
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Programming basics'), findsOneWidget);
      expect(find.text('Flutter'), findsOneWidget);
      expect(
        find.text('Arrows point from a prerequisite to the skill it unlocks.'),
        findsOneWidget,
      );

      final graphView = tester.widget<GraphView>(find.byType(GraphView));
      expect(graphView.graph.edges, hasLength(1));
      expect(graphView.graph.edges.single.source.key?.value, 'basics');
      expect(graphView.graph.edges.single.destination.key?.value, 'flutter');

      final algorithm = graphView.algorithm;
      expect(algorithm, isA<SugiyamaAlgorithm>());
      if (algorithm is SugiyamaAlgorithm) {
        expect(
          algorithm.configuration.orientation,
          SugiyamaConfiguration.ORIENTATION_TOP_BOTTOM,
        );
        expect(algorithm.configuration.addTriangleToEdge, isTrue);
        expect(algorithm.renderer, isA<SugiyamaEdgeRenderer>());
      }
    },
  );

  testWidgets(
    'shows an empty state when no skills exist',
    (tester) async {
      await tester.pumpWidget(
        _mapApp(SkillMapData(skills: const [], links: const [])),
      );
      await tester.pumpAndSettle();

      expect(find.text('No skills to map yet'), findsOneWidget);
      expect(
        find.text('Add skills and connect prerequisites to build your map.'),
        findsOneWidget,
      );
      expect(find.byType(GraphView), findsNothing);
    },
  );
}
