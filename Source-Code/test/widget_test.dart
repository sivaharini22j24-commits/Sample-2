import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rainwater_calculator/main.dart';

void main() {
  testWidgets('Skill map shell uses Material 3', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: SkillPrerequisiteApp(),
      ),
    );
    await tester.pump();

    expect(find.text('Skill Map'), findsOneWidget);
    expect(
      Theme.of(tester.element(find.text('Skill Map'))).useMaterial3,
      isTrue,
    );
  });
}
