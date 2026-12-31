import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/skill.dart';
import '../providers/skill_progress_controller_provider.dart';

class SkillUnderstandingButton extends ConsumerStatefulWidget {
  const SkillUnderstandingButton({
    required this.skill,
    super.key,
  });

  final Skill skill;

  @override
  ConsumerState<SkillUnderstandingButton> createState() =>
      _SkillUnderstandingButtonState();
}

class _SkillUnderstandingButtonState
    extends ConsumerState<SkillUnderstandingButton> {
  bool _isUpdating = false;

  Future<void> _toggleUnderstanding() async {
    setState(() {
      _isUpdating = true;
    });

    try {
      await ref
          .read(skillProgressControllerProvider)
          .setUnderstood(widget.skill, !widget.skill.understood);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update skill progress: $error')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUpdating = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final understood = widget.skill.understood;
    return IconButton(
      tooltip: understood ? 'Mark as learning' : 'Mark as understood',
      onPressed: _isUpdating ? null : _toggleUnderstanding,
      icon: _isUpdating
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(
              understood
                  ? Icons.undo_outlined
                  : Icons.check_circle_outline,
            ),
    );
  }
}
