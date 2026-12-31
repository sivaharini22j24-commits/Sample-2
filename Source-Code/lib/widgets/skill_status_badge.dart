import 'package:flutter/material.dart';

import '../services/skill_status.dart';

class SkillStatusBadge extends StatelessWidget {
  const SkillStatusBadge({
    required this.status,
    super.key,
  });

  final SkillStatus status;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    late final String label;
    late final IconData icon;
    late final Color backgroundColor;
    late final Color foregroundColor;

    switch (status) {
      case SkillStatus.locked:
        label = 'Locked';
        icon = Icons.lock_outline;
        backgroundColor = colorScheme.surfaceContainerHighest;
        foregroundColor = colorScheme.onSurfaceVariant;
        break;
      case SkillStatus.ready:
        label = 'Ready';
        icon = Icons.lock_open_outlined;
        backgroundColor = colorScheme.primaryContainer;
        foregroundColor = colorScheme.onPrimaryContainer;
        break;
      case SkillStatus.understood:
        label = 'Understood';
        icon = Icons.check_circle_outline;
        backgroundColor = colorScheme.secondaryContainer;
        foregroundColor = colorScheme.onSecondaryContainer;
        break;
    }

    return Chip(
      avatar: Icon(icon, size: 18, color: foregroundColor),
      label: Text(
        label,
        style: TextStyle(color: foregroundColor),
      ),
      backgroundColor: backgroundColor,
      visualDensity: VisualDensity.compact,
    );
  }
}
