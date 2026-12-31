import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/skill.dart';
import 'skill_detail_provider.dart';
import 'skill_list_provider.dart';
import 'skill_map_provider.dart';
import 'skill_repository_provider.dart';

final skillProgressControllerProvider =
    Provider<SkillProgressController>((ref) {
  return SkillProgressController(ref);
});

class SkillProgressController {
  const SkillProgressController(this._ref);

  final Ref _ref;

  Future<void> setUnderstood(Skill skill, bool understood) async {
    if (skill.understood == understood) {
      return;
    }

    final repository = await _ref.read(skillRepositoryProvider.future);
    final updated = await repository.updateSkill(
      Skill(
        id: skill.id,
        name: skill.name,
        category: skill.category,
        level: skill.level,
        notes: skill.notes,
        understood: understood,
      ),
    );
    if (!updated) {
      throw StateError('Skill "${skill.name}" no longer exists.');
    }

    _ref.invalidate(skillListProvider);
    _ref.invalidate(skillMapProvider);
    _ref.invalidate(skillDetailProvider);
  }
}
