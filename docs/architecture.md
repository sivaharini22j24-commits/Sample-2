# Skill Prerequisite Map — Simple Architecture

## Goal

Build a small Flutter app for creating skills, connecting prerequisite skills,
seeing a sensible learning order, and marking skills as understood. Keep the
first version local-first and avoid introducing a backend or a large state
management framework.

## Architecture

Use a feature-first structure with a thin UI, one feature controller, and a
repository boundary:

1. **Screens and widgets** render the map, forms, and learning sequence. They
   forward user actions to the controller and display its state.
2. **SkillMapController** owns the in-memory skill list and exposes operations
   such as adding a skill, updating prerequisite links, and marking a skill
   understood. Use Flutter's `ChangeNotifier` for this small app.
3. **SkillRepository** loads and saves skills. Start with a
   `SharedPreferencesSkillRepository` that stores a JSON-encoded list; the UI
   and controller should not depend directly on `SharedPreferences`.
4. **Graph utilities** validate prerequisite changes and derive the learning
   sequence. Keep graph logic independent of Flutter widgets and persistence.

```text
lib/
├── main.dart
├── app.dart
├── core/
│   └── graph/
│       └── learning_order.dart
└── features/
    └── skills/
        ├── data/
        │   ├── skill_repository.dart
        │   └── shared_preferences_skill_repository.dart
        ├── domain/
        │   └── skill.dart
        ├── presentation/
        │   ├── skill_map_controller.dart
        │   ├── screens/
        │   │   ├── skill_map_screen.dart
        │   │   └── learning_sequence_screen.dart
        │   └── widgets/
        │       ├── skill_card.dart
        │       ├── skill_form.dart
        │       └── prerequisite_picker.dart
        └── graph/
            └── prerequisite_graph.dart
```

`prerequisite_graph.dart` can stay within the skills feature: it validates
links and provides the graph input used by `learning_order.dart`. If the app
stays very small, combine these two files rather than adding abstractions
prematurely.

## Core model and behavior

Represent each skill with:

```text
Skill
  id: String
  title: String
  description: String?
  prerequisiteIds: List<String>
  isUnderstood: bool
```

- **Add skills:** Require a non-empty title, generate a stable unique ID, and
  start with no prerequisites and `isUnderstood = false`.
- **Link prerequisites:** Store links from a skill to the skills it depends on.
  Do not allow self-links or links that would create a cycle; show a clear
  validation message and leave the existing map unchanged.
- **View learning sequence:** Use a topological sort so prerequisites appear
  before dependent skills. Use a consistent tie-breaker (for example, title)
  when several skills are ready at the same time. Show understood status and
  keep unrelated skills in the sequence.
- **Mark understood:** Toggle understanding on an individual skill without
  changing its prerequisite links. Understanding a skill does not implicitly
  mark its prerequisites understood.
- **Empty and invalid states:** Explain how to add the first skill, and surface
  load/save failures rather than silently displaying or saving incomplete data.

## UI flow

Provide a simple map/list screen with an **Add skill** action and a
**Learning sequence** destination. Each skill item shows its prerequisite
names and understanding state. The add/edit form includes a multi-select
prerequisite picker that excludes the skill itself. The sequence screen shows
the topologically ordered skills and lets users mark each understood.

This list-based presentation keeps the first version easy to use and test.
Drawn graph visualization, search, and filtering can be added later without
changing the stored model.

## Persistence

Persist the complete skill list as versionable JSON through the repository.
`SharedPreferences` is appropriate for a small, single-device prototype and
is already a dependency in this repository. Keep serialization in the data
layer. If the dataset grows or needs robust querying, migrate the repository
implementation to a local database without changing the UI/controller
contract.

## Suggested tests

- Unit tests: reject self-links and cycles; order prerequisites before
  dependents; handle multiple independent skills deterministically.
- Controller tests: add a skill, change its prerequisites, toggle understood,
  and preserve state when invalid links are rejected.
- Repository tests: round-trip skills including prerequisite IDs and
  understanding state.
- Widget tests: create a skill, choose prerequisites, and mark it understood
  from the learning sequence.

## Implementation order

1. Add the `Skill` model, repository contract, and local JSON persistence.
2. Implement cycle-safe prerequisite updates and learning-order calculation.
3. Add the controller and the skill list/add/edit flow.
4. Add the learning sequence and understood toggle.
5. Cover graph rules, persistence, and primary user flows with tests.
