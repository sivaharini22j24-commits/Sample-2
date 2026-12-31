import '../models/prerequisite_link.dart';

class PrerequisiteValidationException implements Exception {
  const PrerequisiteValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

void validatePrerequisiteLink(
  PrerequisiteLink link,
  Iterable<PrerequisiteLink> existingLinks,
) {
  if (link.skillId == link.prerequisiteId) {
    throw const PrerequisiteValidationException(
      'A skill cannot be its own prerequisite.',
    );
  }

  final prerequisitesBySkill = <String, List<String>>{};
  for (final existingLink in existingLinks) {
    prerequisitesBySkill
        .putIfAbsent(existingLink.skillId, () => [])
        .add(existingLink.prerequisiteId);
  }

  final pending = <String>[link.prerequisiteId];
  final visited = <String>{};

  while (pending.isNotEmpty) {
    final current = pending.removeLast();
    if (current == link.skillId) {
      throw const PrerequisiteValidationException(
        'This prerequisite would create a circular dependency.',
      );
    }

    if (visited.add(current)) {
      pending.addAll(prerequisitesBySkill[current] ?? const <String>[]);
    }
  }
}
