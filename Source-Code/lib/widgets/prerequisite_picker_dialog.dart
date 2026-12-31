import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/prerequisite_link.dart';
import '../models/skill.dart';
import '../providers/skill_detail_provider.dart';
import '../providers/skill_list_provider.dart';
import '../providers/skill_map_provider.dart';
import '../providers/skill_repository_provider.dart';
import '../services/prerequisite_validator.dart';

class PrerequisitePickerDialog extends ConsumerStatefulWidget {
  const PrerequisitePickerDialog({
    required this.skillId,
    required this.initialPrerequisiteIds,
    super.key,
  });

  final String skillId;
  final Set<String> initialPrerequisiteIds;

  @override
  ConsumerState<PrerequisitePickerDialog> createState() =>
      _PrerequisitePickerDialogState();
}

class _PrerequisitePickerDialogState
    extends ConsumerState<PrerequisitePickerDialog> {
  late final TextEditingController _searchController;
  late final Set<String> _selectedPrerequisiteIds;
  String? _errorMessage;
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _selectedPrerequisiteIds = Set.of(widget.initialPrerequisiteIds);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _setPrerequisite(Skill prerequisite, bool selected) async {
    setState(() {
      _isUpdating = true;
      _errorMessage = null;
    });

    try {
      final repository = await ref.read(skillRepositoryProvider.future);
      final link = PrerequisiteLink(
        skillId: widget.skillId,
        prerequisiteId: prerequisite.id,
      );
      if (selected) {
        await repository.addPrerequisiteLink(link);
      } else {
        await repository.removePrerequisiteLink(link);
      }

      if (!mounted) {
        return;
      }
      setState(() {
        if (selected) {
          _selectedPrerequisiteIds.add(prerequisite.id);
        } else {
          _selectedPrerequisiteIds.remove(prerequisite.id);
        }
        _isUpdating = false;
      });
      ref.invalidate(skillDetailProvider(widget.skillId));
      ref.invalidate(skillMapProvider);
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isUpdating = false;
        _errorMessage = error is PrerequisiteValidationException
            ? error.message
            : 'Could not update prerequisites: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final skills = ref.watch(skillListProvider);
    final colorScheme = Theme.of(context).colorScheme;

    return PopScope(
      canPop: !_isUpdating,
      child: AlertDialog(
        title: const Text('Manage prerequisites'),
        content: SizedBox(
          width: 480,
          height: 480,
          child: Column(
            children: [
              TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Search skills',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _errorMessage!,
                    style: TextStyle(color: colorScheme.error),
                  ),
                ),
              ],
              if (_isUpdating) const LinearProgressIndicator(),
              const SizedBox(height: 8),
              Expanded(
                child: skills.when(
                  data: (items) {
                    final query = _searchController.text.trim().toLowerCase();
                    final matches = items.where((skill) {
                      if (skill.id == widget.skillId) {
                        return false;
                      }
                      if (query.isEmpty) {
                        return true;
                      }
                      final searchableText =
                          '${skill.name} ${skill.category ?? ''} ${skill.level ?? ''}'
                              .toLowerCase();
                      return searchableText.contains(query);
                    }).toList(growable: false);

                    if (matches.isEmpty) {
                      return Center(
                        child: Text(
                          query.isEmpty
                              ? 'Add another skill before linking prerequisites.'
                              : 'No skills match your search.',
                          textAlign: TextAlign.center,
                        ),
                      );
                    }

                    return ListView.builder(
                      itemCount: matches.length,
                      itemBuilder: (context, index) {
                        final skill = matches[index];
                        return CheckboxListTile(
                          value: _selectedPrerequisiteIds.contains(skill.id),
                          onChanged: _isUpdating
                              ? null
                              : (selected) => _setPrerequisite(
                                    skill,
                                    selected ?? false,
                                  ),
                          title: Text(skill.name),
                          subtitle: _skillMetadata(skill),
                          controlAffinity: ListTileControlAffinity.leading,
                        );
                      },
                    );
                  },
                  error: (error, stackTrace) => Center(
                    child: SelectableText(
                      'Could not load skills: $error',
                      textAlign: TextAlign.center,
                    ),
                  ),
                  loading: () => const Center(
                    child: CircularProgressIndicator.adaptive(),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isUpdating ? null : () => Navigator.of(context).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Widget? _skillMetadata(Skill skill) {
    final values = [skill.category, skill.level]
        .whereType<String>()
        .where((value) => value.trim().isNotEmpty);
    final metadata = values.join(' • ');
    return metadata.isEmpty ? null : Text(metadata);
  }
}
