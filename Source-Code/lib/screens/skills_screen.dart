import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/deleted_skill.dart';
import '../models/skill.dart';
import '../providers/skill_detail_provider.dart';
import '../providers/skill_list_provider.dart';
import '../providers/skill_map_provider.dart';
import '../providers/skill_repository_provider.dart';
import '../services/skill_status.dart';
import 'skill_detail_screen.dart';
import '../widgets/skill_card.dart';
import '../widgets/skill_form_dialog.dart';

class SkillsScreen extends ConsumerWidget {
  const SkillsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final skillMap = ref.watch(skillMapProvider);

    return Scaffold(
      body: skillMap.when(
        data: (mapData) {
          final items = mapData.skills;
          if (items.isEmpty) {
            return const _EmptySkillsState();
          }
          final statusResolver = SkillStatusResolver(
            skills: items,
            links: mapData.links,
          );
          final suggestedSkill = statusResolver.suggestNextReadySkill(items);
          final suggestionOffset = suggestedSkill == null ? 0 : 1;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: items.length + suggestionOffset,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  if (suggestedSkill != null && index == 0) {
                    return _NextSkillSuggestion(
                      skill: suggestedSkill,
                      onTap: () => _showSkillDetail(
                        context,
                        suggestedSkill.id,
                      ),
                    );
                  }
                  final skill = items[index - suggestionOffset];
                  DeletedSkill? deletedSkill;

                  return Dismissible(
                    key: ValueKey(skill.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.errorContainer,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.delete_outline,
                            color: Theme.of(context)
                                .colorScheme
                                .onErrorContainer,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Delete',
                            style: TextStyle(
                              color:
                                  Theme.of(context).colorScheme.onErrorContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                    confirmDismiss: (direction) async {
                      try {
                        final repository =
                            await ref.read(skillRepositoryProvider.future);
                        deletedSkill =
                            await repository.deleteSkillWithLinks(skill.id);
                        if (deletedSkill == null) {
                          ref.invalidate(skillListProvider);
                          _showMessage(
                            context,
                            'This skill was already deleted. Refresh the list.',
                          );
                          return false;
                        }
                        return true;
                      } catch (error) {
                        _showMessage(context, 'Could not delete skill: $error');
                        return false;
                      }
                    },
                    onDismissed: (direction) {
                      ref.invalidate(skillListProvider);
                      final deleted = deletedSkill;
                      if (deleted == null) {
                        _showMessage(
                          context,
                          'Could not save this skill for undo.',
                        );
                        return;
                      }
                      ref.invalidate(skillDetailProvider(deleted.skill.id));
                      _showUndoMessage(context, ref, deleted);
                    },
                    child: SkillCard(
                      skill: skill,
                      status: statusResolver.statusFor(skill),
                      onTap: () => _showSkillDetail(context, skill.id),
                    ),
                  ),
                },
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

  Future<void> _showSkillDetail(BuildContext context, String skillId) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => SkillDetailScreen(skillId: skillId),
      ),
    );
  }

  void _showUndoMessage(
    BuildContext context,
    WidgetRef ref,
    DeletedSkill deletedSkill,
  ) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      SnackBar(
        content: Text('${deletedSkill.skill.name} deleted.'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () async {
            try {
              final repository = await ref.read(skillRepositoryProvider.future);
              await repository.restoreDeletedSkill(deletedSkill);
              ref.invalidate(skillListProvider);
              ref.invalidate(skillDetailProvider(deletedSkill.skill.id));
              messenger.hideCurrentSnackBar();
              messenger.showSnackBar(
                const SnackBar(
                  content: Text('Skill and prerequisite links restored.'),
                ),
              );
            } catch (error) {
              messenger.showSnackBar(
                SnackBar(content: Text('Could not restore skill: $error')),
              );
            }
          },
        ),
      ),
    );
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}

class _NextSkillSuggestion extends StatelessWidget {
  const _NextSkillSuggestion({
    required this.skill,
    required this.onTap,
  });

  final Skill skill;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      color: colorScheme.primaryContainer,
      child: ListTile(
        leading: Icon(
          Icons.lightbulb_outline,
          color: colorScheme.onPrimaryContainer,
        ),
        title: const Text('Suggested next skill'),
        subtitle: Text(
          '${skill.name} is Ready to learn; all prerequisites are understood.',
        ),
        trailing: Icon(
          Icons.arrow_forward,
          color: colorScheme.onPrimaryContainer,
        ),
        onTap: onTap,
      ),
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
