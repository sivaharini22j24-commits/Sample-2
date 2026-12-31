class Skill {
  const Skill({
    required this.id,
    required this.name,
    this.category,
    this.level,
    this.notes,
    this.understood = false,
  });

  final String id;
  final String name;
  final String? category;
  final String? level;
  final String? notes;
  final bool understood;

  factory Skill.fromMap(Map<String, Object?> map) {
    return Skill(
      id: map['id'] as String,
      name: map['name'] as String,
      category: map['category'] as String?,
      level: map['level'] as String?,
      notes: map['notes'] as String?,
      understood: map['understood'] == 1,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'level': level,
      'notes': notes,
      'understood': understood ? 1 : 0,
    };
  }
}
