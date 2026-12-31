import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphview/GraphView.dart';

import 'package:rainwater_calculator/models/prerequisite_link.dart';
import 'package:rainwater_calculator/models/skill.dart';
import 'package:rainwater_calculator/models/skill_detail.dart';
import 'package:rainwater_calculator/models/skill_map_data.dart';
import 'package:rainwater_calculator/providers/skill_detail_provider.dart';
import 'package:rainwater_calculator/providers/skill_map_provider.dart';
import 'package:rainwater_calculator/screens/skill_map_screen.dart';

Widget _mapApp(SkillMapData data, {SkillDetail? detail}) {
  return ProviderScope(
    overrides: [
      skillMapProvider.overrideWith((ref) async => data),
      if (detail != null)
        skillDetailProvider(detail.skill.id).overrideWith(
          (ref) async => detail,
        ),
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
          detail: SkillDetail(
            skill: const Skill(id: 'flutter', name: 'Flutter'),
            prerequisites: const [
              Skill(id: 'basics', name: 'Programming basics'),
            ],
            dependents: const [],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Programming basics'), findsOneWidget);
      expect(find.text('Flutter'), findsOneWidget);
      expect(
        find.text(
          'Drag to pan and pinch to zoom. Arrows point from a prerequisite to '
          'the skill it unlocks.',
        ),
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

      await tester.tap(find.text('Flutter'));
      await tester.pumpAndSettle();
      expect(find.text('Skill details'), findsOneWidget);
      expect(find.text('Prerequisites'), findsOneWidget);
    },
  );

  testWidgets(
    'graph supports pan and pinch zoom',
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

      final viewerFinder = find.byType(InteractiveViewer);
      expect(viewerFinder, findsOneWidget);
      final viewer = tester.widget<InteractiveViewer>(viewerFinder);
      expect(viewer.panEnabled, isTrue);
      expect(viewer.scaleEnabled, isTrue);

      final transformationController = viewer.transformationController!;
      final initialX = transformationController.value.storage[12];
      final viewerRect = tester.getRect(viewerFinder);
      await tester.dragFrom(
        viewerRect.topLeft + const Offset(16, 16),
        const Offset(72, 48),
      );
      await tester.pumpAndSettle();
      expect(
        transformationController.value.storage[12],
        isNot(initialX),
      );

      final initialScale = transformationController.value.getMaxScaleOnAxis();
      final firstTouch = viewerRect.topLeft + const Offset(24, 24);
      final secondTouch = viewerRect.topLeft + const Offset(48, 24);
      final firstGesture = await tester.startGesture(firstTouch, pointer: 1);
      final secondGesture = await tester.startGesture(secondTouch, pointer: 2);
      await firstGesture.moveBy(const Offset(-12, 0));
      await secondGesture.moveBy(const Offset(12, 0));
      await tester.pumpAndSettle();
      expect(
        transformationController.value.getMaxScaleOnAxis(),
        greaterThan(initialScale),
      );

      await firstGesture.up();
      await secondGesture.up();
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
