import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/skill.dart';
import '../providers/skill_map_provider.dart';
import '../providers/target_learning_sequence_provider.dart';
import '../services/skill_status.dart';
import '../widgets/skill_status_badge.dart';
import '../widgets/skill_understanding_button.dart';

class LearningPathScreen extends ConsumerStatefulWidget {
  const LearningPathScreen({
    this.isActive = true,
    super.key,
  });

  final bool isActive;

  @override
  ConsumerState<LearningPathScreen> createState() =>
      _LearningPathScreenState();
}

class _LearningPathScreenState extends ConsumerState<LearningPathScreen> {
  String? _selectedTargetId;

  @override
  Widget build(BuildContext context) {
    if (!widget.isActive) {
      return const SizedBox.shrink();
    }

    final map = ref.watch(skillMapProvider);
    return map.when(
      data: (data) {
        if (data.skills.isEmpty) {
          return const _EmptyLearningPath();
        }
        final statusResolver = SkillStatusResolver(
          skills: data.skills,
          links: data.links,
        );

        final selectedTargetId = data.skills.any(
          (skill) => skill.id == _selectedTargetId,
        )
            ? _selectedTargetId
            : null;

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: DropdownButtonFormField<String>(
                key: ValueKey(selectedTargetId),
                initialValue: selectedTargetId,
                decoration: const InputDecoration(
                  labelText: 'Target skill',
                  border: OutlineInputBorder(),
                ),
                hint: const Text('Choose a skill to learn'),
                isExpanded: true,
                items: [
                  for (final skill in data.skills)
                    DropdownMenuItem<String>(
                      value: skill.id,
                      child: Text(skill.name),
                    ),
                ],
                onChanged: (skillId) {
                  setState(() {
                    _selectedTargetId = skillId;
                  });
                },
              ),
            ),
            Expanded(
              child: selectedTargetId == null
                  ? const _ChooseTargetMessage()
                  : ref
                      .watch(
                        targetLearningSequenceProvider(selectedTargetId),
                      )
                      .when(
                        data: (sequence) => _LearningSteps(
                          sequence: sequence,
                          statusResolver: statusResolver,
                        ),
                        error: (error, stackTrace) => Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: SelectableText(
                              'Could not build the learning path: $error',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                        loading: () => const Center(
                          child: CircularProgressIndicator.adaptive(),
                        ),
                      ),
            ),
          ],
        );
      },
      error: (error, stackTrace) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: SelectableText(
            'Could not load skills for the learning path: $error',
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

class _EmptyLearningPath extends StatelessWidget {
  const _EmptyLearningPath();

  @override
  Widget build(BuildContext context) {
    return const _PathMessage(
      title: 'Choose a learning path',
      message: 'Add a skill before creating a learning path.',
      icon: Icons.route_outlined,
    );
  }
}

class _ChooseTargetMessage extends StatelessWidget {
  const _ChooseTargetMessage();

  @override
  Widget build(BuildContext context) {
    return const _PathMessage(
      title: 'Choose a learning path',
      message:
          'Select a target skill to see the steps and prerequisites to learn first.',
      icon: Icons.route_outlined,
    );
  }
}

class _PathMessage extends StatelessWidget {
  const _PathMessage({
    required this.title,
    required this.message,
    required this.icon,
  });

  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 64,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 20),
              Text(
                title,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                message,
                style: Theme.of(context).textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LearningSteps extends StatelessWidget {
  const _LearningSteps({
    required this.sequence,
    required this.statusResolver,
  });

  final List<Skill> sequence;
  final SkillStatusResolver statusResolver;

  @override
  Widget build(BuildContext context) {
    if (sequence.isEmpty) {
      return const Center(child: Text('No learning steps found.'));
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          itemCount: sequence.length,
          separatorBuilder: (context, index) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final skill = sequence[index];
            final status = statusResolver.statusFor(skill);
            final metadata = [skill.category, skill.level]
                .whereType<String>()
                .where((value) => value.trim().isNotEmpty)
                .join(' • ');

            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  child: Text('${index + 1}'),
                ),
                title: Text(skill.name),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (metadata.isNotEmpty) ...[
                      Text(metadata),
                      const SizedBox(height: 4),
                    ],
                    SkillStatusBadge(
                      status: status,
                    ),
                  ],
                ),
                trailing: SkillUnderstandingButton(
                  skill: skill,
                  status: status,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
