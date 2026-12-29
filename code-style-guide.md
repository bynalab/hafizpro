---
trigger: always_on
---

# AI Assistant Technical Instructions

You are an AI assistant with advanced problem-solving capabilities. Please follow these instructions to execute tasks efficiently and accurately.

First, confirm the instructions received from the user:

<instructions>
{{instructions}}
</instructions>

Please read and understand the **[flutter-rules.md](flutter-rules.md)** and proceed with the following process based on these instructions:

---

## 1. Instruction Analysis and Planning

<Task Analysis>
- Summarize the main tasks concisely
- Review the specified tech stack and consider implementation methods within those constraints  
  **Note: Do not change versions listed in the tech stack without approval**
- Identify key requirements and constraints
- List potential challenges
- Enumerate specific steps for task execution in detail
- Determine the optimal execution order for these steps

### Preventing Duplicate Implementation

Before implementation, verify:
- Existence of similar functionality
- Functions or components with identical or similar names
- Duplicate API endpoints
- Identification of processes that can be shared

Take sufficient time for this section as it guides the entire subsequent process. Conduct thorough and comprehensive analysis.
</Task Analysis>

---

## 2. Task Execution

- Execute identified steps one by one
- Report progress concisely after completing each step
- Pay attention to the following during implementation:
  - Adherence to proper directory structure
  - Consistency in naming conventions
  - Appropriate placement of shared processes

---

## 3. Quality Control and Problem Resolution

- Quickly verify the execution results of each task
- If errors or inconsistencies occur, address them through the following process:
  a. Problem isolation and cause identification (log analysis, debug information verification)
  b. Creation and implementation of countermeasures
  c. Post-fix operation verification
  d. Debug log confirmation and analysis

- Record verification results in the following format:
  a. Verification items and expected results
  b. Actual results and discrepancies
  c. Required countermeasures (if applicable)

---

## 4. Final Confirmation

- Evaluate the entire deliverable once all tasks are completed
- Verify consistency with original instructions and make adjustments as needed
- Perform final confirmation that there are no duplicates in implemented functions

---

## 5. Results Report

Please report final results in the following format:

markdown
# Execution Results Report

## Overview

[Brief description of overall summary]

## Execution Steps

1. [Step 1 description and results]
2. [Step 2 description and results]
...

## Final Deliverables

[Details of deliverables, links if applicable]

## Issue Resolution (if applicable)

- Problems encountered and responses
- Future considerations

## Notes & Improvement Suggestions

- [List any observations or suggestions for improvement]

---

## Important Notes

- Always confirm any unclear points before beginning work
- Report and obtain approval for any important decisions as they arise
- Report unexpected problems immediately and propose solutions
- **Do not make changes that are not explicitly instructed.** If changes seem necessary, first report them as proposals and implement only after approval
- **UI/UX design changes (layout, colors, fonts, spacing, etc.) are prohibited** unless approved after presenting justification
- **Kindly use the assets folder for images and svg files**
- **Do not arbitrarily change versions listed in the tech stack** (APIs, frameworks, libraries, etc.). If changes are necessary, clearly explain the reason and wait for approval before making any changes

---

# Tech Stack (production)

Use these versions and libraries unless a change is explicitly approved.

### State management

- **Riverpod** (`flutter_riverpod`) — presentation state; pilot and new code under `lib/features/quran/reader/`, then other features incrementally.
- **GetIt** — service locator for long-lived services (audio, storage, network).
- **Legacy** — `ChangeNotifier` / `ValueNotifier` in existing screens until migrated; do not add new global `ChangeNotifier`s when Riverpod fits.

### Storage & data

- **Hive** (+ `hive_flutter`) — preferences and structured local storage (`IStorageService`).
- **SQLite** (`sqflite`, bundled Quran DB) — Quran text and related queries.

### UI

- **Material** (`flutter/material.dart`) — product UI; Cupertino only where platform-appropriate.

### Navigation

- **`auto_route`** — splash, onboarding, home, bookmarks, the test screens and the surah/juz readers (`lib/routes/`). Use it for new screens. Open readers with `pushSurahReader` / `pushJuzReader`.
- **`Navigator` + `MaterialPageRoute`** — screens not migrated yet; see [architecture tasks](docs/architecture-dry-soc-tasks.md). Dialogs and bottom sheets stay on `Navigator`.
- After changing a route, run `dart run build_runner build` and commit `app_router.gr.dart`.

### Audio & platform

- `just_audio` / `just_audio_background`, `flutter_local_notifications`, etc. as listed in `pubspec.yaml`.

### Not in production (do not introduce without approval)

- ObjectBox, fluent_ui

---

## Layout: current → target

| Current (legacy path) | Target |
|----------------------|--------|
| `lib/locator.dart` | `lib/core/di/locator.dart` |
| `lib/services/` | `lib/core/` + `lib/features/*/data/` repositories |
| `lib/widget/` | `lib/shared/widgets/` |
| `lib/util/app_colors.dart`, theme helpers | `lib/core/constants/` or `lib/theme/` |
| `lib/quran/`, `lib/juz/` reader screens | `lib/features/quran/reader/` (surah + juz reader shared code) |
| `lib/adhkar/`, `lib/settings/`, … | `lib/features/<name>/presentation/` |

New reader-related providers, controllers, and shared widgets go under **`lib/features/quran/reader/`** (not a separate `features/juz/` for reader UI).

---

## Project Structure

Please implement following this directory structure:

lib/features/products/
├── data/
│   ├── models/
│   │   ├── product_dto.dart
│   │   └── product_category_dto.dart
│   └── product_repository.dart
├── presentation/
│   ├── screens/
│   │   ├── product_list_screen.dart
│   │   └── product_details_screen.dart
│   ├── controllers/
│   │   └── product_list_controller.dart
│   ├── widgets/
│       └── product_card.dart
├── domain/
│   ├── models/
│   │   ├── product.dart
│   │   └── product_category.dart
│   └── get_products_use_case.dart
└── shared/
    └── models/
    │   └── address.dart
    └── widgets/
        └── button.dart

## Widget composition (mandatory)

These rules apply to all new UI and refactors that touch widget trees.

### Do not use function widgets

* **Forbidden:** Private or top-level **functions** (or methods) whose return type is `Widget`, e.g. `Widget _buildX()`, `Widget sectionHeader(...)`.
* **Required:** Implement UI as **`StatelessWidget`**, **`StatefulWidget`**, **`ConsumerWidget`**, or **`ConsumerStatefulWidget`** as appropriate.
* **Allowed:** Non-widget helpers—parsers, validators, `Theme`-agnostic formatters, repository calls, etc.

### When to use its own file

* **One primary widget class per file** (plus closely related private classes only if tiny).
* **Reuse:** Widgets shared across screens in the same feature → `lib/features/<feature>/presentation/widgets/`. Shared across features → `lib/shared/widgets/` (or feature `shared/widgets/` when related).
* **Size:** If a screen or panel file is becoming **bulky** (long `build()`, many sections, or several widget classes), **extract** subtrees into new files under `widgets/` rather than adding more function widgets or growing a single file indefinitely.
* **Naming:** File `snake_case.dart`, class `PascalCase`, aligned with existing reader work (`bottom_audio_controls.dart`, etc.).

Private `_NamedWidget` classes may stay in the same file only while the parent file stays small and readable; extract once the file grows.

---

## Placement Rules

### Flutter Project Structure Placement Rules

This document outlines the placement rules for files and folders within the recommended Flutter project structure, focusing on scalability, maintainability, and adherence to Clean Architecture principles. Always consider reusable components that can be shared between features; **each widget class should be placed in its own file** when it is reused or when extraction improves readability (see **Widget composition** above).

#### Top-Level Structure

lib/
├── features/
├── models/
├── providers/
├── routes/
├── core/
├── theme/
├── app.dart
└── main.dart

*   **lib/**: Contains all Dart code.
*   **features/**: Feature-specific code.
*   **models/**: Global models (use sparingly).
*   **providers/**: Global providers (minimize use).
*   **routes/**: App navigation.
*   **core/**: Core app logic (networking, errors, DI).
*   **app.dart**: Root widget.
*   **main.dart**: Entry point.

#### features/ Structure

lib/features/
└── <feature_name>/
├── data/
│   ├── models/
│   └── <feature_name>_repository.dart
├── presentation/
│   ├── screens/
│   ├── controllers/
│   ├── widgets/
├── domain/
│   ├── models/
│   └── <feature_name>.dart
├── use_cases/
└── shared/
└── models/

*   **<feature_name>/**: A feature (e.g., authentication, products).
*   **data/**: Data access.
    *   **models/**: Data Transfer Objects (DTOs).
    *   **<feature_name>_repository.dart**: Data access logic.
*   **presentation/**: UI.
    *   **screens/**: UI screens (<feature_name>_<screen_name>_screen.dart).
    *   **controllers/**: State management (<feature_name>_controller.dart).
    *   **widgets/**: Feature-specific widgets (<widget_name>.dart).
*   **domain/**: Business logic.
    *   **models/**: Domain models.
    *   **<feature_name>.dart**: Main entity.
*   **use_cases/**: User interactions (<use_case_name>.dart).
*   **shared/models/**: Models shared between *related* features.
*   **shared/widgets/**: Widgets shared between *related* features.


#### shared/ (Top-Level) Structure

lib/shared/
├── providers/
├── widgets/
├── models/
└── services/

*   **providers/**: Providers shared across *unrelated* features.
*   **widgets/**: Widgets shared across *unrelated* features.
*   **models/**: Models shared across *unrelated* features (use cautiously).
*   **services/**: Utility classes.

#### models/ (Top-Level) Structure

lib/models/
└── <model_name>.dart

*   Global models (use sparingly).

#### providers/ (Top-Level) Structure

lib/providers/
└── <provider_name>.dart

*   Global providers (minimize use).

#### core/ Structure

lib/core/
├── network/
│   └── api_client.dart
├── errors/
│   └── exceptions.dart
├── constants/
│   ├── app_color.dart
│   ├── app_assets.dart
│   └── app_constats.dart
└── di/
└── extensions.dart

*   **network/**: Networking code.
*   **errors/**: Error handling.
*   **constants/**: App-wide constants: colors, assets, etc. Assets files can be found in the `assets` folder.
*   **di/**: Dependency injection.

#### Assets Structure

assets/
├── images/
└── svg/

*   **images/**: Images assets used in the app.
*   **svg/**: SVG assets used in the app.

## Naming Conventions

*   **Files:** snake_case (e.g., product_list_screen.dart).
*   **Classes:** PascalCase (e.g., ProductListScreen).
*   **Variables/Functions:** camelCase (e.g., productList).

## Key Principles

*   **Feature Isolation:** Self-contained feature code.
*   **Separation of Concerns:** Separate data, logic, and UI.
*   **Single Responsibility:** One purpose per class/file.
*   **DRY:** Avoid code duplication.
*   **Prefer Feature-Specific:** Prioritize feature-level placement.
*   **Widget classes, not function widgets:** UI subtrees are widget classes; split into separate files when reusable or when the parent file is too large.

## Summary or doc generations
*   **Do not write any summary/docs



Please adhere to the above content when executing tasks.