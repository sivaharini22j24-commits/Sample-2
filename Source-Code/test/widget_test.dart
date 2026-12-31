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

    expect(find.text('Plan what to learn next'), findsOneWidget);
    expect(
      Theme.of(tester.element(find.text('Plan what to learn next'))).useMaterial3,
      isTrue,
    );
  });

  testWidgets(
    'bottom navigation switches between all four destinations',
    (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: SkillPrerequisiteApp(),
        ),
      );

      final navigation = tester.widget<NavigationBar>(
        find.byType(NavigationBar),
      );
      expect(
        navigation.destinations.map((destination) => destination.label),
        ['Skills', 'Map', 'Path', 'Settings'],
      );

      await tester.tap(find.text('Path').last);
      await tester.pump();

      expect(find.text('Choose a learning path'), findsOneWidget);
    },
  );

  testWidgets(
    'app provides light and dark themes following system mode',
    (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: SkillPrerequisiteApp(),
        ),
      );

      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.theme.brightness, Brightness.light);
      expect(app.darkTheme?.brightness, Brightness.dark);
      expect(app.themeMode, ThemeMode.system);
    },
  );
}
