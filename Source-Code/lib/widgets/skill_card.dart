import 'package:flutter/material.dart';

import '../models/skill.dart';
import '../services/skill_status.dart';
import 'skill_status_badge.dart';
import 'skill_understanding_button.dart';

class SkillCard extends StatelessWidget {
  const SkillCard({
    required this.skill,
    required this.status,
    required this.onTap,
    super.key,
  });

  final Skill skill;
  final SkillStatus status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final metadata = [skill.category, skill.level]
        .where((value) => value != null && value.trim().isNotEmpty)
        .join(' • ');
    final notes = skill.notes?.trim();

    return Card(
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 8,
        ),
        leading: CircleAvatar(
          backgroundColor: colorScheme.primaryContainer,
          foregroundColor: colorScheme.onPrimaryContainer,
          child: Text(skill.name.trim().substring(0, 1).toUpperCase()),
        ),
        title: Text(
          skill.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: metadata.isEmpty && (notes == null || notes.isEmpty)
            ? null
            : Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (metadata.isNotEmpty) Text(metadata),
                    if (notes != null && notes.isNotEmpty)
                      Text(
                        notes,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SkillStatusBadge(status: status),
            SkillUnderstandingButton(skill: skill, status: status),
          ],
        ),
      ),
    );
  }
}
