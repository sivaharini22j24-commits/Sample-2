import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/skill.dart';
import '../providers/skill_progress_controller_provider.dart';
import '../services/skill_status.dart';

class SkillUnderstandingButton extends ConsumerStatefulWidget {
  const SkillUnderstandingButton({
    required this.skill,
    required this.status,
    super.key,
  });

  final Skill skill;
  final SkillStatus status;

  @override
  ConsumerState<SkillUnderstandingButton> createState() =>
      _SkillUnderstandingButtonState();
}

class _SkillUnderstandingButtonState
    extends ConsumerState<SkillUnderstandingButton> {
  bool _isUpdating = false;

  Future<void> _toggleUnderstanding() async {
    if (!widget.skill.understood && widget.status == SkillStatus.locked) {
      final shouldContinue = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Prerequisites not understood'),
          content: Text(
            '${widget.skill.name} is Locked because one or more prerequisites '
            'are not marked understood. You can mark it anyway, but your '
            'learning progress may be less accurate.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Mark anyway'),
            ),
          ],
        ),
      );
      if (!mounted || shouldContinue != true) {
        return;
      }
    }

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
