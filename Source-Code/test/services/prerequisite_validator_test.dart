import 'package:flutter_test/flutter_test.dart';
import 'package:rainwater_calculator/models/prerequisite_link.dart';
import 'package:rainwater_calculator/services/prerequisite_validator.dart';

void main() {
  test('rejects a skill linked as its own prerequisite', () {
    const link = PrerequisiteLink(
      skillId: 'dart',
      prerequisiteId: 'dart',
    );

    expect(
      () => validatePrerequisiteLink(link, const []),
      throwsA(
        isA<PrerequisiteValidationException>().having(
          (error) => error.message,
          'message',
          'A skill cannot be its own prerequisite.',
        ),
      ),
    );
  });

  test('rejects a cycle through multiple prerequisite links', () {
    const existingLinks = [
      PrerequisiteLink(skillId: 'dart', prerequisiteId: 'basics'),
      PrerequisiteLink(skillId: 'basics', prerequisiteId: 'logic'),
    ];
    const link = PrerequisiteLink(
      skillId: 'logic',
      prerequisiteId: 'dart',
    );

    expect(
      () => validatePrerequisiteLink(link, existingLinks),
      throwsA(
        isA<PrerequisiteValidationException>().having(
          (error) => error.message,
          'message',
          'This prerequisite would create a circular dependency.',
        ),
      ),
    );
  });

  test('allows prerequisite links that do not create a cycle', () {
    const existingLinks = [
      PrerequisiteLink(skillId: 'flutter', prerequisiteId: 'dart'),
    ];
    const link = PrerequisiteLink(
      skillId: 'testing',
      prerequisiteId: 'flutter',
    );

    expect(
      () => validatePrerequisiteLink(link, existingLinks),
      returnsNormally,
    );
  });
}
