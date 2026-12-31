import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/skill_list_provider.dart';
import '../widgets/skill_card.dart';
import '../widgets/skill_form_dialog.dart';

class SkillsScreen extends ConsumerWidget {
  const SkillsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final skills = ref.watch(skillListProvider);

    return Scaffold(
      body: skills.when(
        data: (items) {
          if (items.isEmpty) {
            return const _EmptySkillsState();
          }

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 8),
                itemBuilder: (context, index) => SkillCard(
                  skill: items[index],
                  onTap: () => _showSkillForm(
                    context,
                    skill: items[index],
                  ),
                ),
              ),
            ),
          ),
        },
        error: (error, stackTrace) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: SelectableText(
              'Could not load skills: $error',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        loading: () => const Center(
          child: CircularProgressIndicator.adaptive(),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showSkillForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Add skill'),
      ),
    );
  }

  Future<void> _showSkillForm(
    BuildContext context, {
    Skill? skill,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (context) => SkillFormDialog(skill: skill),
    );
  }
}

class _EmptySkillsState extends StatelessWidget {
  const _EmptySkillsState();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.school_outlined,
                size: 72,
                color: colorScheme.primary,
              ),
              const SizedBox(height: 20),
              Text(
                'No skills yet',
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Skills you add will appear here. Start with a topic you want to learn.',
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
