# Skill Prerequisite Map — Simple Architecture

## Goal

Build a small Flutter app for creating skills, connecting prerequisite skills,
seeing a sensible learning order, and marking skills as understood. Keep the
first version local-first and avoid introducing a backend or a large state
management framework.

## Architecture

Use a thin UI, Riverpod for app state, and a database service/repository
boundary:

1. **Screens and widgets** render the map, forms, and learning sequence. They
   forward user actions to Riverpod notifiers/providers and display state.
2. **Models** represent skills and prerequisite links and own their
   SQLite-map conversion.
3. **Database service/provider** opens the local SQLite database. Keep SQL and
   schema migrations out of widgets; feature operations can later be exposed
   through a repository without changing the UI.
4. **Graph utilities** reject self-links and cycles and derive the learning
   sequence for a selected target. Run link validation inside the insert
   transaction so concurrent writes cannot invalidate the check.

```text
lib/
├── main.dart
├── app.dart
├── models/
│   ├── skill.dart
│   ├── skill_detail.dart
│   ├── skill_map_data.dart
│   ├── deleted_skill.dart
│   └── prerequisite_link.dart
├── providers/
│   ├── app_preferences_provider.dart
│   ├── skill_database_provider.dart
│   ├── skill_list_provider.dart
│   ├── skill_map_provider.dart
│   ├── skill_progress_controller_provider.dart
│   ├── target_learning_sequence_provider.dart
│   ├── skill_detail_provider.dart
│   └── skill_repository_provider.dart
├── repositories/
│   ├── skill_repository.dart
│   └── sqflite_skill_repository.dart
├── services/
│   ├── skill_database.dart
│   ├── learning_sequence.dart
│   ├── sample_roadmap.dart
│   ├── skill_progress_summary.dart
│   ├── skill_status.dart
│   └── prerequisite_validator.dart
├── screens/
│   ├── learning_path_screen.dart
│   ├── skill_map_screen.dart
│   ├── skill_detail_screen.dart
│   ├── settings_screen.dart
│   └── skills_screen.dart
└── widgets/
    ├── skill_card.dart
    ├── skill_form_dialog.dart
    ├── skill_understanding_button.dart
    ├── skill_progress_overview.dart
    ├── skill_status_badge.dart
    └── prerequisite_picker_dialog.dart
```

Keep graph layout in the screen layer and learning-sequence logic in the
service layer, separate from database SQL.

## Core model and behavior

Represent each skill with:

```text
Skill
  id: String
  name: String
  category: String?
  level: String?
  notes: String?
  understood: bool

PrerequisiteLink
  skillId: String
  prerequisiteId: String
```

- **Add skills:** Require a non-empty name, generate a stable unique ID, and
  start with no prerequisites and `understood = false`.
- **Link prerequisites:** Store links from a skill to the skills it depends on.
  Do not allow self-links or links that would create a cycle; show a clear
  validation message and leave the existing map unchanged.
- **View learning sequence:** Use a topological sort so prerequisites appear
  before dependent skills. When several skills are ready at the same time,
  order them by case-insensitive name, then ID. Include only the selected
  target and its transitive prerequisites; exclude unrelated skills. Show
  understood status.
- **Mark understood:** Toggle understanding on an individual skill without
  changing its prerequisite links. Understanding a skill does not implicitly
  mark its prerequisites understood.
- **Progress status:** A skill is **Understood** when its flag is set, **Ready**
  when it is not understood and all direct prerequisites are understood, and
  otherwise **Locked**. Use the same theme-aware label and color on each view.
- **Search and filters:** Search skill names, categories, levels, and notes;
  combine the query with category and derived-status filters on the Skills list.
  Include uncategorized skills as a category filter option.
- **Progress statistics:** Show understood skills as a percentage of all skills
  and of each category, independent of active filters; count blank categories
  separately as **Uncategorized (no category)** and round percentages to the
  nearest whole number.
- **Next-skill guidance:** Suggest the first Ready skill alphabetically by
  case-insensitive name, then ID, on the Skills screen. Tapping the suggestion
  opens its details.
- **Locked-skill warning:** Ask for confirmation before marking a Locked skill
  understood; allow the user to explicitly continue anyway.
- **Settings:** Persist theme mode and reduced-motion preference locally.
  Reset removes all skills and links but preserves preferences; loading the
  sample roadmap adds its fixed-ID skills and links without replacing user data.
- **Empty and invalid states:** Explain how to add the first skill, and surface
  load/save failures rather than silently displaying or saving incomplete data.

## UI flow

Use a bottom navigation bar with **Skills**, **Map**, **Path**, and
**Settings** destinations. The Skills destination lists saved skills as cards
and shows a friendly empty state when the list is empty; it will also own the
**Add skill** action. Its add/edit dialog requires a non-empty skill name and
captures category, level, and notes. Map shows prerequisite relationships;
Path shows the target-specific learning sequence; Settings holds app
preferences. Each skill card shows category, level, notes, and understanding
state. Skills can be marked understood from the list, detail, and Path
screens; list, map, path, and detail data reload after a successful update.
The Skills screen summarizes overall and expandable per-category progress.
Settings saves appearance and reduced-motion preferences and offers a
non-destructive sample-roadmap loader and a confirmed data reset.
The map loads all prerequisite links in one repository query and isolates graph
painting from the rest of the screen. Swiped skills also expose a dismiss action
to assistive technology and can be restored with Undo.

The Map destination uses graphview's layered Sugiyama layout, draws an
arrow from each prerequisite to the skill it unlocks, supports pan and zoom,
and opens skill details when a node is tapped. Screen-reader labels include
each node's status, prerequisites, and unlocked skills. Path allows a target
skill to be selected and displays its target-specific sequence as numbered
steps.
Opening a card shows its prerequisites and the skills that depend on
it, with empty states for either relationship. A searchable prerequisite
picker excludes the current skill and supports linking and unlinking while the
repository rejects circular dependencies. The sequence screen shows the
topologically ordered skills and lets users mark each understood.
Skills can be swiped away; Undo restores the deleted skill and every
prerequisite link attached to it.

This keeps the map and list views backed by the same skill and prerequisite
records, so editing relationships updates both views without duplicating
persistence logic.

## Android release

The Android launcher icon sources and release signing setup are kept in the
project; signing secrets stay local and ignored by Git. See
[release.md](./release.md) for keystore creation, APK build, and signature
verification steps.

## Persistence

Persist skills in a `skills` table and dependency edges in a
`skill_prerequisites` table. Keep foreign keys enabled, reject self-links, and
perform cycle checks in app logic (foreign keys alone cannot prevent graph
cycles). The repository validates self-links and transitive cycles before
inserting and returns a user-readable validation exception. The current schema
includes a versioned migration from the initial
`title`/`description`/`is_understood` columns and preserves prerequisite links.
Use `SqfliteSkillRepository` for CRUD and prerequisite-link operations. The
composite primary key prevents duplicate links; adding an existing link is an
idempotent no-op reported as `false`. Foreign-key violations remain visible to
callers, and deleting a skill cascades to its prerequisite links. Before a
swipe-delete, the repository snapshots those links transactionally so Undo can
restore the skill and links together.

## Suggested tests

- Unit tests: reject self-links and cycles; order prerequisites before
  dependents; handle multiple independent skills deterministically.
- Controller tests: add a skill, change its prerequisites, toggle understood,
  and preserve state when invalid links are rejected.
- Repository tests: round-trip skills including prerequisite IDs and
  understanding state.
- Widget tests: cover the skill list, form validation, detail relationships,
  swipe-delete undo, search and filters, progress percentages, and the learning
  sequence.

## Implementation order

1. Add skill and prerequisite-link models with SQLite mapping.
2. Implement cycle-safe prerequisite updates and target-specific topological
   learning order.
3. Add Riverpod state and the skill list/add/edit flow.
4. Add the learning sequence and understood toggle.
5. Cover graph rules, migration, persistence, and primary user flows with tests.
