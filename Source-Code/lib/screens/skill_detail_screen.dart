import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/skill.dart';
import '../models/skill_detail.dart';
import '../providers/skill_detail_provider.dart';
import '../widgets/prerequisite_picker_dialog.dart';
import '../widgets/skill_form_dialog.dart';
import '../widgets/skill_understanding_button.dart';

class SkillDetailScreen extends ConsumerWidget {
  const SkillDetailScreen({
    required this.skillId,
    super.key,
  });

  final String skillId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(skillDetailProvider(skillId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Skill details'),
        actions: detail.when<List<Widget>>(
          data: (value) => value == null
              ? const []
              : [
                  SkillUnderstandingButton(skill: value.skill),
                  IconButton(
                    tooltip: 'Edit skill',
                    onPressed: () => _editSkill(context, value.skill),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                ],
          error: (error, stackTrace) => const [],
          loading: () => const [],
        ),
      ),
      body: detail.when(
        data: (value) => value == null
            ? const Center(child: Text('This skill could not be found.'))
            : _SkillDetailContent(detail: value),
        error: (error, stackTrace) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: SelectableText(
              'Could not load skill details: $error',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        loading: () => const Center(
          child: CircularProgressIndicator.adaptive(),
        ),
      ),
    );
  }

  Future<void> _editSkill(BuildContext context, Skill skill) async {
    await showDialog<void>(
      context: context,
      builder: (context) => SkillFormDialog(skill: skill),
    );
  }
}

class _SkillDetailContent extends StatelessWidget {
  const _SkillDetailContent({required this.detail});

  final SkillDetail detail;

  @override
  Widget build(BuildContext context) {
    final skill = detail.skill;
    final metadata = [skill.category, skill.level]
        .whereType<String>()
        .where((value) => value.trim().isNotEmpty)
        .join(' • ');
    final notes = skill.notes?.trim();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      skill.name,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    if (metadata.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        metadata,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ],
                    if (notes != null && notes.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text(notes),
                    ],
                    const SizedBox(height: 16),
                    Chip(
                      avatar: Icon(
                        skill.understood
                            ? Icons.check_circle_outline
                            : Icons.school_outlined,
                        size: 18,
                      ),
                      label: Text(
                        skill.understood ? 'Understood' : 'Learning',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.tonalIcon(
                onPressed: () => _managePrerequisites(context, detail),
                icon: const Icon(Icons.link),
                label: const Text('Manage prerequisites'),
              ),
            ),
            const SizedBox(height: 20),
            _SkillRelationshipSection(
              title: 'Prerequisites',
              emptyMessage: 'No prerequisites linked.',
              icon: Icons.arrow_downward,
              skills: detail.prerequisites,
            ),
            const SizedBox(height: 20),
            _SkillRelationshipSection(
              title: 'Skills that depend on this',
              emptyMessage: 'No skills depend on this yet.',
              icon: Icons.arrow_upward,
              skills: detail.dependents,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _managePrerequisites(
    BuildContext context,
    SkillDetail detail,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (context) => PrerequisitePickerDialog(
        skillId: detail.skill.id,
        initialPrerequisiteIds: {
          for (final prerequisite in detail.prerequisites) prerequisite.id,
        },
      ),
    );
  }
}

class _SkillRelationshipSection extends StatelessWidget {
  const _SkillRelationshipSection({
    required this.title,
    required this.emptyMessage,
    required this.icon,
    required this.skills,
  });

  final String title;
  final String emptyMessage;
  final IconData icon;
  final List<Skill> skills;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        if (skills.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(emptyMessage),
          )
        else
          for (final skill in skills)
            Card(
              child: ListTile(
                leading: Icon(icon),
                title: Text(skill.name),
                subtitle: skill.category == null
                    ? null
                    : Text(skill.category!),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (context) =>
                          SkillDetailScreen(skillId: skill.id),
                    ),
                  );
                },
              ),
            ),
      ],
    );
  }
}
