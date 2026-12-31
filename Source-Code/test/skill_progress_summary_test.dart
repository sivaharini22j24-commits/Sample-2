import 'package:flutter_test/flutter_test.dart';

import 'package:rainwater_calculator/models/skill.dart';
import 'package:rainwater_calculator/services/skill_progress_summary.dart';

void main() {
  test('summarizes overall and per-category understood progress', () {
    final summary = skillProgressSummaryFor(const [
      Skill(id: 'dart', name: 'Dart', category: 'Programming'),
      Skill(
        id: 'flutter',
        name: 'Flutter',
        category: 'Programming',
        understood: true,
      ),
      Skill(
        id: 'algebra',
        name: 'Algebra',
        category: 'Math',
        understood: true,
      ),
      Skill(id: 'reading', name: 'Reading', category: '  '),
    ]);

    expect(summary.overall.understoodCount, 2);
    expect(summary.overall.totalCount, 4);
    expect(summary.overall.percentage, 50);
    expect(
      summary.categories.map((category) => category.label).toList(),
      ['Math', 'Programming', 'Uncategorized (no category)'],
    );
    expect(
      summary.categories
          .map((category) => category.stats.percentage)
          .toList(),
      [100, 50, 0],
    );
  });

  test('empty skill data has zero progress', () {
    final summary = skillProgressSummaryFor(const []);

    expect(summary.overall.percentage, 0);
    expect(summary.overall.fraction, 0.0);
    expect(summary.categories, isEmpty);
  });

  test('rounds fractional progress to the nearest whole percentage', () {
    final summary = skillProgressSummaryFor(const [
      Skill(id: 'one', name: 'One', understood: true),
      Skill(id: 'two', name: 'Two', understood: true),
      Skill(id: 'three', name: 'Three'),
    ]);

    expect(summary.overall.percentage, 67);
  });
}
