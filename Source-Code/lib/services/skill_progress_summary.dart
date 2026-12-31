import '../models/skill.dart';

class SkillProgressStats {
  const SkillProgressStats({
    required this.understoodCount,
    required this.totalCount,
  });

  final int understoodCount;
  final int totalCount;

  double get fraction =>
      totalCount == 0 ? 0.0 : understoodCount / totalCount;

  int get percentage => (fraction * 100).round();
}

class SkillCategoryProgress {
  const SkillCategoryProgress({
    required this.category,
    required this.stats,
  });

  final String? category;
  final SkillProgressStats stats;

  String get label => category ?? 'Uncategorized (no category)';
}

class SkillProgressSummary {
  const SkillProgressSummary({
    required this.overall,
    required this.categories,
  });

  final SkillProgressStats overall;
  final List<SkillCategoryProgress> categories;
}

SkillProgressSummary skillProgressSummaryFor(Iterable<Skill> skills) {
  var totalCount = 0;
  var understoodCount = 0;
  final categoryCounts = <String?, _ProgressCounts>{};

  for (final skill in skills) {
    totalCount++;
    if (skill.understood) {
      understoodCount++;
    }

    final category = skill.category?.trim();
    final categoryName = category == null || category.isEmpty ? null : category;
    final counts =
        categoryCounts.putIfAbsent(categoryName, _ProgressCounts.new);
    counts.totalCount++;
    if (skill.understood) {
      counts.understoodCount++;
    }
  }

  final categories = [
    for (final entry in categoryCounts.entries)
      SkillCategoryProgress(
        category: entry.key,
        stats: SkillProgressStats(
          understoodCount: entry.value.understoodCount,
          totalCount: entry.value.totalCount,
        ),
      ),
  ]..sort((left, right) {
      final nameComparison =
          left.label.toLowerCase().compareTo(right.label.toLowerCase());
      return nameComparison == 0
          ? left.label.compareTo(right.label)
          : nameComparison;
    });

  return SkillProgressSummary(
    overall: SkillProgressStats(
      understoodCount: understoodCount,
      totalCount: totalCount,
    ),
    categories: categories,
  );
}

class _ProgressCounts {
  int understoodCount = 0;
  int totalCount = 0;
}
