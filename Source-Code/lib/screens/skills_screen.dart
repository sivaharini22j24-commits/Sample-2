import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/deleted_skill.dart';
import '../models/skill.dart';
import '../providers/skill_detail_provider.dart';
import '../providers/skill_list_provider.dart';
import '../providers/skill_map_provider.dart';
import '../providers/skill_repository_provider.dart';
import '../services/skill_progress_summary.dart';
import '../services/skill_status.dart';
import 'skill_detail_screen.dart';
import '../widgets/skill_card.dart';
import '../widgets/skill_form_dialog.dart';
import '../widgets/skill_progress_overview.dart';

class SkillsScreen extends ConsumerStatefulWidget {
  const SkillsScreen({super.key});

  @override
  ConsumerState<SkillsScreen> createState() => _SkillsScreenState();
}

class _SkillsScreenState extends ConsumerState<SkillsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedCategory;
  bool _selectedUncategorized = false;
  SkillStatus? _selectedStatus;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
          final progressSummary = skillProgressSummaryFor(items);
          final categories = items
              .map((skill) => skill.category?.trim())
              .whereType<String>()
              .where((category) => category.isNotEmpty)
              .toSet()
              .toList()
            ..sort(
              (left, right) {
                final comparison =
                    left.toLowerCase().compareTo(right.toLowerCase());
                return comparison == 0
                    ? left.compareTo(right)
                    : comparison;
              },
            );
          final requestedCategory = _selectedCategory;
          final selectedCategory = requestedCategory != null &&
                  categories.contains(requestedCategory)
              ? requestedCategory
              : null;
          final hasUncategorizedSkills = items.any((skill) {
            final category = skill.category?.trim();
            return category == null || category.isEmpty;
          });
          final selectedUncategorized =
              _selectedUncategorized && hasUncategorizedSkills;
          final selectedCategoryValue = selectedUncategorized
              ? 'uncategorized'
              : selectedCategory == null
                  ? 'all'
                  : 'category:$selectedCategory';
          final query = _searchQuery.trim().toLowerCase();
          final filteredSkills = items.where((skill) {
            final category = skill.category?.trim();
            if (selectedUncategorized &&
                category != null &&
                category.isNotEmpty) {
              return false;
            }
            if (selectedCategory != null && category != selectedCategory) {
              return false;
            }
            if (_selectedStatus != null &&
                statusResolver.statusFor(skill) != _selectedStatus) {
              return false;
            }
            if (query.isNotEmpty) {
              final searchableText = [
                skill.name,
                skill.category,
                skill.level,
                skill.notes,
              ].whereType<String>().join(' ').toLowerCase();
              if (!searchableText.contains(query)) {
                return false;
              }
            }
            return true;
          }).toList();
          final suggestedSkill =
              statusResolver.suggestNextReadySkill(filteredSkills);
          final suggestionOffset = suggestedSkill == null ? 0 : 1;
          final noMatches = filteredSkills.isEmpty;
          final itemCount =
              3 + (noMatches ? 1 : filteredSkills.length + suggestionOffset);

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: itemCount,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return TextField(
                      key: const ValueKey('skill-search'),
                      controller: _searchController,
                      decoration: const InputDecoration(
                        labelText: 'Search skills',
                        prefixIcon: Icon(Icons.search),
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (value) {
                        setState(() {
                          _searchQuery = value;
                        });
                      },
                    );
                  }
                  if (index == 1) {
                    return Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            key: ValueKey(
                              'category-filter-$selectedCategoryValue',
                            ),
                            initialValue: selectedCategoryValue,
                            decoration: const InputDecoration(
                              labelText: 'Category',
                              border: OutlineInputBorder(),
                            ),
                            isExpanded: true,
                            items: [
                              const DropdownMenuItem<String>(
                                value: 'all',
                                child: Text('All categories'),
                              ),
                              if (hasUncategorizedSkills)
                                const DropdownMenuItem<String>(
                                  value: 'uncategorized',
                                  child: Text('Uncategorized (no category)'),
                                ),
                              for (final category in categories)
                                DropdownMenuItem<String>(
                                  value: 'category:$category',
                                  child: Text(
                                    category,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: (value) {
                              setState(() {
                                if (value == 'uncategorized') {
                                  _selectedCategory = null;
                                  _selectedUncategorized = true;
                                } else if (value == null || value == 'all') {
                                  _selectedCategory = null;
                                  _selectedUncategorized = false;
                                } else {
                                  _selectedCategory =
                                      value.substring('category:'.length);
                                  _selectedUncategorized = false;
                                }
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            key: ValueKey(
                              'status-${_selectedStatus?.name ?? 'all'}',
                            ),
                            initialValue: _selectedStatus?.name ?? 'all',
                            decoration: const InputDecoration(
                              labelText: 'Status',
                              border: OutlineInputBorder(),
                            ),
                            isExpanded: true,
                            items: [
                              const DropdownMenuItem<String>(
                                value: 'all',
                                child: Text('All statuses'),
                              ),
                              for (final status in SkillStatus.values)
                                DropdownMenuItem<String>(
                                  value: status.name,
                                  child: Text(_statusLabel(status)),
                                ),
                            ],
                            onChanged: (value) {
                              setState(() {
                                _selectedStatus = switch (value) {
                                  'locked' => SkillStatus.locked,
                                  'ready' => SkillStatus.ready,
                                  'understood' => SkillStatus.understood,
                                  _ => null,
                                };
                              });
                            },
                          ),
                        ),
                      ],
                    );
                  }
                  if (index == 2) {
                    return SkillProgressOverview(summary: progressSummary);
                  }
                  if (noMatches) {
                    return _NoMatchingSkills(onClear: _clearFilters);
                  }
                  final resultIndex = index - 3;
                  if (suggestedSkill != null && resultIndex == 0) {
                    return _NextSkillSuggestion(
                      skill: suggestedSkill,
                      onTap: () => _showSkillDetail(
                        context,
                        suggestedSkill.id,
                      ),
                    );
                  }
                  final skill = filteredSkills[resultIndex - suggestionOffset];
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
                  );
                },
              ),
            ),
          );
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

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _searchQuery = '';
      _selectedCategory = null;
      _selectedUncategorized = false;
      _selectedStatus = null;
    });
  }

  String _statusLabel(SkillStatus status) {
    return switch (status) {
      SkillStatus.locked => 'Locked',
      SkillStatus.ready => 'Ready',
      SkillStatus.understood => 'Understood',
    };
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

class _NoMatchingSkills extends StatelessWidget {
  const _NoMatchingSkills({required this.onClear});

  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('No skills match your search or filters.'),
          TextButton(
            onPressed: onClear,
            child: const Text('Clear search and filters'),
          ),
        ],
      ),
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
