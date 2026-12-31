import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graphview/GraphView.dart';

import '../models/skill.dart';
import '../models/skill_map_data.dart';
import '../providers/skill_map_provider.dart';
import 'skill_detail_screen.dart';

class SkillMapScreen extends ConsumerStatefulWidget {
  const SkillMapScreen({
    this.isActive = true,
    super.key,
  });

  final bool isActive;

  @override
  ConsumerState<SkillMapScreen> createState() => _SkillMapScreenState();
}

class _SkillMapScreenState extends ConsumerState<SkillMapScreen> {
  final GraphViewController _controller = GraphViewController();

  @override
  Widget build(BuildContext context) {
    if (!widget.isActive) {
      return const SizedBox.shrink();
    }

    final map = ref.watch(skillMapProvider);
    return map.when(
      data: (data) => data.skills.isEmpty
          ? const _EmptySkillMap()
          : _SkillGraph(
              data: data,
              controller: _controller,
            ),
      error: (error, stackTrace) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: SelectableText(
            'Could not load the skill map: $error',
            textAlign: TextAlign.center,
          ),
        ),
      ),
      loading: () => const Center(
        child: CircularProgressIndicator.adaptive(),
      ),
    );
  }
}

class _EmptySkillMap extends StatelessWidget {
  const _EmptySkillMap();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.account_tree_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              'No skills to map yet',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            const Text(
              'Add skills and connect prerequisites to build your map.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _SkillGraph extends StatelessWidget {
  const _SkillGraph({
    required this.data,
    required this.controller,
  });

  final SkillMapData data;
  final GraphViewController controller;

  @override
  Widget build(BuildContext context) {
    final graph = Graph();
    final nodesBySkillId = <String, Node>{};
    for (final skill in data.skills) {
      final node = Node.Id(skill.id);
      nodesBySkillId[skill.id] = node;
      graph.addNode(node);
    }

    for (final link in data.links) {
      final prerequisite = nodesBySkillId[link.prerequisiteId];
      final dependent = nodesBySkillId[link.skillId];
      if (prerequisite == null || dependent == null) {
        throw StateError(
          'The prerequisite map contains a link to a missing skill.',
        );
      }
      graph.addEdge(prerequisite, dependent);
    }

    final skillById = {for (final skill in data.skills) skill.id: skill};
    final configuration = SugiyamaConfiguration()
      ..orientation = SugiyamaConfiguration.ORIENTATION_TOP_BOTTOM
      ..nodeSeparation = 32
      ..levelSeparation = 64;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Drag to pan and pinch to zoom. Arrows point from a '
                  'prerequisite to the skill it unlocks.',
                ),
              ),
              IconButton(
                tooltip: 'Fit map',
                onPressed: controller.zoomToFit,
                icon: const Icon(Icons.fit_screen),
              ),
            ],
          ),
        ),
        Expanded(
          child: GraphView.builder(
            graph: graph,
            algorithm: SugiyamaAlgorithm(configuration),
            controller: controller,
            autoZoomToFit: true,
            builder: (node) {
              final skillId = node.key?.value.toString();
              final skill = skillById[skillId];
              if (skill == null) {
                throw StateError('The map contains a node without a skill.');
              }
              return _SkillMapNode(skill: skill);
            },
          ),
        ),
      ],
    );
  }
}

class _SkillMapNode extends StatelessWidget {
  const _SkillMapNode({required this.skill});

  final Skill skill;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final metadata = [skill.category, skill.level]
        .whereType<String>()
        .where((value) => value.trim().isNotEmpty)
        .join(' • ');

    return SizedBox(
      width: 200,
      child: Card(
        color: skill.understood ? colorScheme.secondaryContainer : null,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (context) => SkillDetailScreen(skillId: skill.id),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  skill.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (metadata.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    metadata,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      skill.understood
                          ? Icons.check_circle_outline
                          : Icons.school_outlined,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(skill.understood ? 'Understood' : 'Learning'),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
