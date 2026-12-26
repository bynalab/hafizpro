# Architecture: DRY & separation of concerns

Backlog to align the codebase with [code-style-guide.md](../code-style-guide.md). **Production stack today:** Hive, GetIt, Material, Riverpod (reader pilot), imperative `Navigator`. **Planned:** auto_route (Phase F, incremental).

**Do not big-bang rename** `lib/` **in one PR.** Use `git mv`, small PRs, and `flutter analyze` + `flutter test` after each phase.

---

## Decisions (locked)

- [x] **Surah + Juz reader** → `lib/features/quran/reader/` (shared reader code; not `features/juz/`)
- [x] **Riverpod pilot** → reader feature + `ProviderScope` in `main.dart`; GetIt for services
- [x] **Code style guides** → [code-style-guide.md](../code-style-guide.md) and [flutter-rules.md](../flutter-rules.md) updated to match production
- [x] **Navigation** → adopt **auto_route** in phases (Phase F); no big-bang replacement of all `Navigator` calls

**Suggested order:** A → B → **F pilot** (home → reader) → C/D/E as needed → F widen.

---

## Phase A — Riverpod pilot (reader) — started

| Task | Status |
|------|--------|
| Add `flutter_riverpod`; wrap app in `ProviderScope` | Done |
| `lib/features/quran/reader/providers/reader_service_providers.dart` | Done (GetIt bridge + `quranReaderViewModelProvider`) |
| [x] Migrate `quran_view.dart` to `ConsumerStatefulWidget` + reader providers | Done |
| [x] Wire `juz_quran_view.dart` to reader service providers (`ConsumerStatefulWidget`) | Done |
| [ ] Shared reader notifier + dedupe with surah (Phase B) | Next |
| [ ] Move shared reader widgets under `features/quran/reader/presentation/widgets/` | With migrations |

**Pilot pattern:** services from GetIt → thin `Provider`s; per-screen state → `Provider.autoDispose.family` or notifiers.

---

## Phase B — DRY: Quran / Juz reader (high value)

**Goal:** One place for reader behavior; shrink `quran_view.dart` and `juz_quran_view.dart` (~1k lines each).

| Task | Acceptance criteria |
|------|---------------------|
| [ ] Inventory shared behavior | Playing index, `AudioCenter`, `BottomAudioControls`, share, scroll-to-ayah |
| [ ] Extract **shared presentation widgets** | Under `features/quran/reader/presentation/widgets/` |
| [ ] **Reader notifier/controller** (Riverpod) | Replaces duplicated `StatefulWidget` logic; both screens consume it |
| [ ] Refactor **surah** screen | Smaller `quran_view` (or move to `reader/presentation/screens/`) |
| [ ] Refactor **juz** screen | Reuses same reader module |
| [ ] Tests | `flutter test` green; unit tests for reader notifier |

**QA checklist (minimum):**

- [ ] Play/pause, seek, repeat range, reciter change
- [ ] Scroll to ayah / resume position
- [ ] Share verse from surah and juz flows
- [ ] Background audio + return to app

---

## Phase C — `core/` and `shared/` (low risk moves)

| Task | Acceptance criteria |
|------|---------------------|
| [ ] Move `lib/locator.dart` → `lib/core/di/locator.dart` | Imports updated |
| [ ] Group constants | `util/app_colors.dart`, etc. → `core/constants/` or `theme/` |
| [ ] Move `lib/widget/` → `lib/shared/widgets/` | Imports updated |
| [ ] Optional: `lib/app.dart` from `main.dart` | Entry stays thin |

---

## Phase D — Other features (incremental `git mv`)

| Feature | Target |
|---------|--------|
| [ ] Adhkar | `features/adhkar/presentation/` |
| [ ] Settings | `features/settings/presentation/` |
| [ ] Bookmark | `features/bookmark/presentation/` |
| [ ] Main menu / dashboard | `features/home/presentation/` |
| [ ] Quran data / lists | `features/quran/data/`, `features/quran/presentation/` (non-reader) |

Reader-only code stays under **`features/quran/reader/`**.

---

## Phase E — Data layer SoC (as touched)

| Task | Acceptance criteria |
|------|---------------------|
| [ ] **Quran repository** | Hides `AyahService` / sources from presentation |
| [ ] **Progress / bookmarks repository** | Shared storage access |
| [ ] GetIt registration in `core/di/` | Repos registered once |

---

## Phase F — auto_route (incremental)

**Goal:** Typed routes, single navigation graph, easier deep links / restore-last-read — without blocking reader or Riverpod work.

**When to start:** After **Phase B** reader surfaces live under `features/quran/reader/` (or pilot in parallel with **Phase D** home moves only).

### F1 — Pilot (one PR + codegen in CI)

| Task | Acceptance criteria |
|------|---------------------|
| [ ] Add `auto_route` + `auto_route_generator` (dev); `build_runner` step documented | `dart run build_runner build` produces `app_router.gr.dart` |
| [ ] `lib/routes/app_router.dart` (or `core/routes/`) | Root `AppRouter`, `MaterialApp.router` wired in `main` / `app.dart` |
| [ ] **3–5 routes only** | e.g. splash → home shell → surah reader → juz reader (typed args: `surahNumber`, `juzNumber`, optional `initialAyah`) |
| [ ] Replace **only** call sites on those paths | No repo-wide `Navigator` sweep in F1 |
| [ ] `flutter analyze` + manual QA | Same flows as before for pilot paths |

### F2 — Widen (ongoing)

| Task | Acceptance criteria |
|------|---------------------|
| [ ] Migrate settings, adhkar, bookmarks as each feature moves to `features/` | `context.router.push(...)` with typed routes |
| [ ] Centralize **deep links / last-read restore** | Single router API for “open surah/ayah” |
| [ ] Optional **guards** | Onboarding completed, notification → route |
| [ ] Deprecate raw `MaterialPageRoute` in touched files | New code uses generated routes only |

### F3 — Style guides

| Task | Acceptance criteria |
|------|---------------------|
| [ ] Update [code-style-guide.md](../code-style-guide.md) navigation section | Lists auto_route as production after F1 ships |
| [ ] Update [flutter-rules.md](../flutter-rules.md) | Navigator examples → `auto_route` for new screens |

**Risks:** overlaps Riverpod scope disposal (reader `autoDispose` + pop); test route args at pilot boundaries.

**Estimate:** F1 = 1–2 PRs; F2 = many small PRs alongside Phase D.

---

## Definition of done (program)

- [x] Style guides reflect production stack and `features/quran/reader/`
- [ ] Reader surah + juz on shared Riverpod module + widgets
- [ ] `core/di/` + `shared/widgets/` when Phase C complete
- [ ] `flutter analyze` and `flutter test` pass on `main`
- [ ] Reader QA sign-off after Phase B on device
- [ ] Phase F1: typed routes for home → reader pilot; `MaterialApp.router` in use for those paths

---

## References

- Reader providers: `lib/features/quran/reader/providers/reader_service_providers.dart`
- Legacy screens: `lib/quran/quran_view.dart`, `lib/juz/juz_quran_view.dart`
- Legacy view model: `lib/quran/quran_viewmodel.dart`
- DI: `lib/locator.dart`
- Navigation (legacy): widespread `Navigator` / `MaterialPageRoute` under `lib/`
- Future routes: `lib/routes/app_router.dart` (Phase F)