import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rainwater_calculator/services/skill_status.dart';
import 'package:rainwater_calculator/widgets/skill_status_badge.dart';

void main() {
  testWidgets('status labels use distinct theme-aware colors', (tester) async {
    final colorScheme = ColorScheme.fromSeed(seedColor: Colors.teal);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: true, colorScheme: colorScheme),
        home: Scaffold(
          body: Wrap(
            children: const [
              SkillStatusBadge(status: SkillStatus.locked),
              SkillStatusBadge(status: SkillStatus.ready),
              SkillStatusBadge(status: SkillStatus.understood),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Locked'), findsOneWidget);
    expect(find.text('Ready'), findsOneWidget);
    expect(find.text('Understood'), findsOneWidget);

    final chips = tester.widgetList<Chip>(find.byType(Chip)).toList();
    expect(
      chips.map((chip) => chip.backgroundColor).toList(),
      [
        colorScheme.surfaceContainerHighest,
        colorScheme.primaryContainer,
        colorScheme.secondaryContainer,
      ],
    );
  });
}
