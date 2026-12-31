import 'package:flutter/material.dart';

import '../services/skill_progress_summary.dart';

class SkillProgressOverview extends StatelessWidget {
  const SkillProgressOverview({
    required this.summary,
    super.key,
  });

  final SkillProgressSummary summary;

  @override
  Widget build(BuildContext context) {
    final overall = summary.overall;

    return Card(
      child: ExpansionTile(
        title: Row(
          children: [
            const Expanded(child: Text('Overall progress')),
            Text('${overall.percentage}%'),
          ],
        ),
        subtitle: Text(
          '${overall.understoodCount} of ${overall.totalCount} skills understood',
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: LinearProgressIndicator(
              value: overall.fraction,
              semanticsLabel: 'Overall skill progress',
              semanticsValue: '${overall.percentage} percent',
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Per-category progress'),
            ),
          ),
          for (final category in summary.categories)
            _CategoryProgressRow(category: category),
        ],
      ),
    );
  }
}

class _CategoryProgressRow extends StatelessWidget {
  const _CategoryProgressRow({required this.category});

  final SkillCategoryProgress category;

  @override
  Widget build(BuildContext context) {
    final stats = category.stats;

    return Padding(
      key: ValueKey('category-progress-${category.label}'),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(category.label)),
              Text(
                '${stats.percentage}% '
                '(${stats.understoodCount}/${stats.totalCount})',
              ),
            ],
          ),
          const SizedBox(height: 6),
          LinearProgressIndicator(
            value: stats.fraction,
            semanticsLabel: '${category.label} progress',
            semanticsValue: '${stats.percentage} percent',
          ),
        ],
      ),
    );
  }
}
