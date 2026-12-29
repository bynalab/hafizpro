# Architecture tasks

Aligning the codebase with [code-style-guide.md](../code-style-guide.md) in small steps.

**Last checked against the code:** 2026-12-29, branch `feature/architecture-riverpod-reader`

| Step | Status |
|------|--------|
| 1. Ship the current branch | **Now** |
| 2. Routes for the remaining screens | Next |
| 3. Feature folders | Later |
| 4. `core/` and `shared/` folders | Later |
| 5. Repositories | Later |
| Riverpod readers, shared reader code, auto_route pilot | Code done, waiting on step 1 |

---

## 1. Now: ship the current branch

Do these in order. Step 2 work can start on branches stacked on this one.

- [x] **Device QA** (checklist below), passed 2026-12-29
- [x] **Format the code** so the CI format check passes
- [x] **Fix the style guides** so they describe `auto_route`
- [x] **Reading-progress rule:** in smart mode, sessions of 1–2 verses count. A verse needs 1.5 seconds on screen, and the session needs 2 verses or 5 seconds
- [x] **Commit and open a PR into `dev`:** [#71](https://github.com/bynalab/hafizpro/pull/71)
- [ ] **Merge into `dev`** after device QA. GitHub CI is blocked by account billing, so run `dart format .`, `flutter analyze` and `flutter test` locally until that's fixed

### Device QA

The earlier reader QA was done before the readers moved to the shared widgets, `JuzReaderViewModel` and auto_route, so it needs repeating.

Navigation:

- [x] Launch: splash fades into home; a fresh install goes through onboarding to home
- [x] Surah reader: next, previous, then back (top-bar button, system back, iOS swipe)
- [x] Juz reader: next, previous, then back
- [x] Bookmark → reader → next surah → back lands on bookmarks
- [x] Test by surah and test by juz: tap the verse, reader opens at that verse, back returns to the test
- [x] No flash between screens

Reader:

- [x] Play, pause, seek, repeat range, change reciter
- [x] Audio runs from one surah into the next with the reader open
- [x] Background audio, then return to the app
- [x] Change tracking mode and reader layout while a reader is open
- [x] Resume banner works in list, verse-focus and mushaf layouts
- [x] Share a verse from the surah and juz readers

---

## 2. Next: routes for the remaining screens

Readers, splash, onboarding, home, bookmarks and the test screens use auto_route. The unticked screens still open with `Navigator` + `MaterialPageRoute`. One group per PR:

- [x] **Bookmarks** (branch `feature/bookmarks-route`, stacked on the step 1 PR). The dashboard now refreshes when you come back from an auto_route screen
- [x] **Tests:** test by surah, test by juz, surah list, juz list, ayah finder (branch `feature/test-routes`, stacked on the bookmarks PR)
- [ ] **Settings and downloads**, including the links in `lib/util/app_messenger.dart`
- [ ] **Adhkar:** list and detail
- [ ] **Reading insights and Takbeer**

Then:

- [ ] One entry point for "open surah/ayah" from deep links and last read
- [ ] Optional: route guard for onboarding

Dialogs and bottom sheets stay on `Navigator`.

**Clean up first**, so unused code isn't migrated. Nothing in `lib` uses these; confirm they aren't planned before deleting:

- [ ] `LastReadCard`, `SurahListWidget`, `JuzListWidget`, `TestMenuCard`, `SearchableDropdown`, `LinkButton`
- [ ] The `read` mode of `SurahListScreen`
- [ ] `TakbeerCard` is commented out on the dashboard: keep it if it's seasonal

---

## 3. Later: feature folders

Use `git mv`, one feature per PR. Combine with step 2 when it's the same feature.

- [ ] Bookmarks → `features/bookmark/`
- [ ] Settings → `features/settings/`
- [ ] Adhkar → `features/adhkar/`
- [ ] Home and dashboard → `features/home/`
- [ ] Other Quran code → `features/quran/`, including `quran_viewmodel.dart` into `reader/`

While in those files, turn `_build...()` methods into widgets (style guide rule). Most are in `takbeer_screen.dart` and `bottom_audio_controls.dart`.

Optional: split the list bodies out of the two reader screens (767 and 791 lines).

---

## 4. Later: `core/` and `shared/`

Moves only, no behaviour change.

- [ ] `lib/locator.dart` → `lib/core/di/locator.dart`
- [ ] `lib/widget/` → `lib/shared/widgets/`
- [ ] Colors and constants → `lib/core/`
- [ ] Optional: move the app widget from `main.dart` to `app.dart`

---

## 5. Later: repositories

- [ ] Quran repository, so screens don't call ayah/surah services directly
- [ ] Progress and bookmarks repository, so screens don't call storage directly

---

## Done

Checked in the code. `flutter analyze` is clean and all 62 tests pass. Not merged yet.

**Riverpod readers**

- [x] `ProviderScope` in `main.dart`; `AudioCenter` is owned by Riverpod, not GetIt
- [x] Surah and juz readers get their view models from providers

**Shared reader code**

- [x] Both readers live in `lib/features/quran/reader/`
- [x] Shared top bar, scaffold, layout coordinator, settings refresh and bottom audio controls
- [x] `JuzReaderViewModel` handles juz playback and scrolling
- [x] Tests for the layout coordinator and juz view model; old `widget_test` and `ayah_services_test` fixed

**auto_route pilot**

- [x] Routes for splash, onboarding, home, surah reader and juz reader
- [x] Every screen that opens a reader uses `pushSurahReader` / `pushJuzReader`
- [x] Fixed: back button freeze, and next/previous showing the old surah or juz
- [x] Tests for next/previous and back in `test/routes/reader_navigation_test.dart`

---

## Rules we agreed on

- **Small PRs.** No big-bang renames. Before each PR: `dart format .`, `flutter analyze`, `flutter test`.
- **Imports:** import screens directly, no re-export files.
- **Services** stay in GetIt. **Screen state** uses `Provider.autoDispose.family`.
- **View models:** create with `ref.read`, not `ref.watch`, and cache in `initState`. Never use `ref` in `dispose`.
- **Routes:** pass ids (`surahNumber`), not objects. Reader routes need `usesPathAsKey: true`, otherwise next/previous keeps the old screen.
- **Loaded verses:** `widget.surah` in the reader is metadata only. Use `viewModel.surah` for ayahs and `numberOfAyahs` for counts.
- **After changing a route:** run `dart run build_runner build` and commit `app_router.gr.dart`, because CI doesn't generate it.

## Where things are

| What | Path |
|------|------|
| Reader screens and widgets | `lib/features/quran/reader/presentation/` |
| Reader providers | `lib/features/quran/reader/providers/reader_service_providers.dart` |
| Surah view model | `lib/quran/quran_viewmodel.dart` |
| Audio provider | `lib/providers/audio_providers.dart` |
| Routes | `lib/routes/app_router.dart` |
| Reader navigation helpers | `lib/routes/reader_navigation.dart` |
| Service registration | `lib/locator.dart` |
