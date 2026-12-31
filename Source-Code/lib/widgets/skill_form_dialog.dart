import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/skill.dart';
import '../providers/skill_detail_provider.dart';
import '../providers/skill_list_provider.dart';
import '../providers/skill_repository_provider.dart';

class SkillFormDialog extends ConsumerStatefulWidget {
  const SkillFormDialog({
    this.skill,
    super.key,
  });

  final Skill? skill;

  @override
  ConsumerState<SkillFormDialog> createState() => _SkillFormDialogState();
}

class _SkillFormDialogState extends ConsumerState<SkillFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _categoryController;
  late final TextEditingController _levelController;
  late final TextEditingController _notesController;
  String? _saveError;
  bool _isSaving = false;

  bool get _isEditing => widget.skill != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.skill?.name ?? '');
    _categoryController =
        TextEditingController(text: widget.skill?.category ?? '');
    _levelController = TextEditingController(text: widget.skill?.level ?? '');
    _notesController = TextEditingController(text: widget.skill?.notes ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _categoryController.dispose();
    _levelController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
      _saveError = null;
    });

    try {
      final repository = await ref.read(skillRepositoryProvider.future);
      final skill = Skill(
        id: widget.skill?.id ?? _newSkillId(),
        name: _nameController.text.trim(),
        category: _optionalValue(_categoryController),
        level: _optionalValue(_levelController),
        notes: _optionalValue(_notesController),
        understood: widget.skill?.understood ?? false,
      );

      if (_isEditing) {
        final updated = await repository.updateSkill(skill);
        if (!updated) {
          throw StateError('This skill no longer exists. Reload and try again.');
        }
      } else {
        await repository.createSkill(skill);
      }

      if (!mounted) {
        return;
      }
      ref.invalidate(skillListProvider);
      final editedSkill = widget.skill;
      if (editedSkill != null) {
        ref.invalidate(skillDetailProvider(editedSkill.id));
      }
      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isSaving = false;
        _saveError = 'Could not save skill: $error';
      });
    }
  }

  String? _optionalValue(TextEditingController controller) {
    final value = controller.text.trim();
    return value.isEmpty ? null : value;
  }

  String _newSkillId() {
    final time = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final random = Random.secure();
    final suffix = List.generate(
      8,
      (_) => random.nextInt(16).toRadixString(16),
    ).join();
    return '$time-$suffix';
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEditing ? 'Edit skill' : 'Add skill'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_saveError != null) ...[
                  Text(
                    _saveError!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                  const SizedBox(height: 12),
                ],
                TextFormField(
                  controller: _nameController,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  maxLength: 100,
                  decoration: const InputDecoration(
                    labelText: 'Skill name *',
                    hintText: 'For example, Dart basics',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter a skill name.';
                    }
                    return null;
                  },
                ),
                TextFormField(
                  controller: _categoryController,
                  textCapitalization: TextCapitalization.words,
                  maxLength: 60,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    hintText: 'For example, Programming',
                  ),
                ),
                TextFormField(
                  controller: _levelController,
                  textCapitalization: TextCapitalization.words,
                  maxLength: 40,
                  decoration: const InputDecoration(
                    labelText: 'Level',
                    hintText: 'For example, Beginner',
                  ),
                ),
                TextFormField(
                  controller: _notesController,
                  textCapitalization: TextCapitalization.sentences,
                  minLines: 2,
                  maxLines: 4,
                  maxLength: 500,
                  decoration: const InputDecoration(
                    labelText: 'Notes',
                    alignLabelWithHint: true,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          child: Text(_isSaving ? 'Saving...' : 'Save'),
        ),
      ],
    );
  }
}
