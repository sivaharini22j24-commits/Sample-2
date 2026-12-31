class PrerequisiteLink {
  const PrerequisiteLink({
    required this.skillId,
    required this.prerequisiteId,
  });

  final String skillId;
  final String prerequisiteId;

  factory PrerequisiteLink.fromMap(Map<String, Object?> map) {
    return PrerequisiteLink(
      skillId: map['skill_id'] as String,
      prerequisiteId: map['prerequisite_id'] as String,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'skill_id': skillId,
      'prerequisite_id': prerequisiteId,
    };
  }
}
