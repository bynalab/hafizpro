# Architecture tasks

Aligning the codebase with [code-style-guide.md](../code-style-guide.md) in small steps.

**Last checked against the code:** 2026-12-29, branch `dev`

| Step | Status |
|------|--------|
| 1. Ship the reader branch | Done |
| 2. Finish the routes | Done |
| 3. Feature folders | Done |
| 4. `core/` and `shared/` folders | Done |
| 5. Repositories | Done |

Planned features have their own lists: [next features](next-features-tasks.md), [guided tour](guided-tour-tasks.md) and [big screens](big-screen-tasks.md). Manual tests are in [test-cases.md](test-cases.md).

---

## 1. Done: ship the reader branch

- [x] **Device QA** (checklist below), passed 2026-12-29
- [x] **Format the code** so the CI format check passes
- [x] **Fix the style guides** so they describe `auto_route`
- [x] **Reading-progress rule:** in smart mode, sessions of 1–2 verses count. A verse needs 1.5 seconds on screen, and the session needs 2 verses or 5 seconds
- [x] **Commit and open a PR into `dev`:** [#71](https://github.com/bynalab/hafizpro/pull/71)
- [x] **Merge into `dev`**, 2026-12-29

GitHub CI is blocked by account billing, so run `dart format .`, `flutter analyze` and `flutter test` locally until that's fixed

### Device QA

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

## 2. Done: finish the routes

Every screen now opens with auto_route:

- [x] **Bookmarks** ([#72](https://github.com/bynalab/hafizpro/pull/72)). The dashboard now refreshes when you come back from an auto_route screen
- [x] **Tests:** test by surah, test by juz, surah list, juz list, ayah finder ([#73](https://github.com/bynalab/hafizpro/pull/73))
- [x] **Settings and downloads**, including the links in `lib/util/app_messenger.dart` ([#74](https://github.com/bynalab/hafizpro/pull/74))
- [x] **Adhkar:** list and detail (#74)
- [x] **Reading insights and Takbeer** (#74). `TakbeerCard` stays commented out on the dashboard until Eid
- [x] **Deleted unused widgets:** `LastReadCard`, `SurahListWidget`, `JuzListWidget`, `TestMenuCard`, `SearchableDropdown`, `LinkButton`
- [x] **Removed the unused `read` mode** of `SurahListScreen` ([#75](https://github.com/bynalab/hafizpro/pull/75))

`ShowCase` and the `showcaseview` package stay for the [guided tour](guided-tour-tasks.md).

- [x] **One way to open a surah or verse** ([#76](https://github.com/bynalab/hafizpro/pull/76)). Everything uses `reader_navigation.dart`, bookmarks open with `pushBookmark`, and web links carry the verse: `/surah/2?ayah=5`, `/juz/30?surah=114&ayah=2`. Back from a web link goes home
- [x] **Fixed: surahs didn't load on web**, because the download check needs a folder browsers don't have (#76). Reaches the live web app with the next production release
- [x] **Faster web loading** ([#89](https://github.com/bynalab/hafizpro/pull/89)). The app opens right away and the ayah finder's text downloads in the background. Juz readers download eight surahs at a time: juz 30 went from about 26 to 6 seconds in a local test. Each surah's Arabic text is downloaded once and shared by the readers and the finder
- [x] **No audio downloads on web** ([#90](https://github.com/bynalab/hafizpro/pull/90)), because browsers can't save the files. The Settings row and the "Offline Audio Available!" popup are hidden, `/downloads` goes home, and the no-internet sheet no longer suggests downloading. Phones are unchanged
- [x] **Reading progress fixes** ([#91](https://github.com/bynalab/hafizpro/pull/91)). The message names the furthest verse read instead of "Ayah 0". Resetting progress also clears resume banners. The "mark as read" button is hidden in juz readers, where reading isn't tracked. Repeating a few verses no longer marks everything before them as read
- [x] **Progress saving and Undo** ([#92](https://github.com/bynalab/hafizpro/pull/92)). Verses before the ones read earlier are saved, and so is anything read after tapping "mark as read". Undo also works for automatic saves and after the reader has closed. `AudioCenter` counts finished surahs, including ones played from home
- [x] **Automatic rating request** ([#93](https://github.com/bynalab/hafizpro/pull/93)). `RatingService.requestReviewIfDue` runs on coming back to home and shows the store's own rating card. Rules ([#95](https://github.com/bynalab/hafizpro/pull/95)): a day since first launch, and 1 finished surah, 3 test verses or 20 verses read. Then once a month. Never on web. Juz reading doesn't count, because the juz reader doesn't track progress
- [x] **"Rate Us" opens the store page** ([#94](https://github.com/bynalab/hafizpro/pull/94)) instead of asking for stars first, which Apple and Google don't allow. Hidden on web
- [x] **Links that open the phone app:** `https://app.hafizpro.com/surah/...` and `/juz/...`. `lib/routes/app_links.dart` puts home under the reader and doesn't let a link skip onboarding. Web addresses no longer have a `#`; old ones still work. Before users get it: add the Play signing fingerprint to `web/.well-known/assetlinks.json`, turn on Associated Domains for the Apple app ID, and deploy the web app

Dialogs and bottom sheets stay on `Navigator`.

---

## 3. Done: feature folders

Use `git mv`, one feature per PR. Combine with step 2 when it's the same feature.

- [x] Bookmarks → `features/bookmark/` ([#77](https://github.com/bynalab/hafizpro/pull/77))
- [x] Settings → `features/settings/` (#77)
- [x] Adhkar → `features/adhkar/` (#77)
- [x] Home and dashboard → `features/home/` ([#78](https://github.com/bynalab/hafizpro/pull/78)). `main_menu/widgets.dart` is split into one file per widget: shared ones in `lib/shared/widgets/`, colors in `lib/core/constants/dashboard_palette.dart`
- [x] Takbeer, downloads and ayah finder → their own feature folders (#78)
- [x] Turned the `_build...()` methods in `takbeer_screen.dart` and `download_manager_screen.dart` into widgets ([#79](https://github.com/bynalab/hafizpro/pull/79))
- [x] Other Quran code → `features/quran/`: `reader/`, `lists/` (surah and juz lists) and `test/` (test screens) ([#80](https://github.com/bynalab/hafizpro/pull/80))
- [x] Turned the `_build...()` methods in the Quran code into widgets. No function widgets are left in `lib/` ([#81](https://github.com/bynalab/hafizpro/pull/81))
- [x] Splash and onboarding → `features/onboarding/` ([#82](https://github.com/bynalab/hafizpro/pull/82))
- [x] Split the two reader screens: `surah_reader_body.dart`, `juz_reader_body.dart` and `juz_ayah_list.dart` hold the verses, and `juz_entry.dart` builds the juz list

---

## 4. Done: `core/` and `shared/`

Moves only, no behaviour change.

- [x] `lib/locator.dart` → `lib/core/di/locator.dart` ([#83](https://github.com/bynalab/hafizpro/pull/83))
- [x] `lib/widget/` → `lib/shared/widgets/`
- [x] Colors and constants → `lib/core/constants/`, themes → `lib/theme/`
- [x] App widget moved from `main.dart` to `app.dart`

---

## 5. Done: repositories

Screens get data from a repository through a Riverpod provider instead of calling `getIt<IStorageService>()` and the services themselves. Storage stays underneath and the saved data format doesn't change, so nobody loses progress or bookmarks. One PR each, with tests:

- [x] **Bookmarks** ([#86](https://github.com/bynalab/hafizpro/pull/86)): `features/bookmark/data/bookmark_repository.dart`. Used by the dashboard, the bookmarks page and the readers. The add-or-remove code copied in three reader files is now one `toggle()`. Also fixes juz bookmarks on web, where the icon never filled in and a bookmark couldn't be removed from the juz list
- [x] **Reading progress** ([#87](https://github.com/bynalab/hafizpro/pull/87)): `features/quran/data/reading_progress_repository.dart`. Counts, completion, where to resume, and reading the tracking mode. Used by the dashboard, reading insights and the surah reader. Changing the tracking mode stays in `settings_controller.dart`
- [x] **Quran:** `features/quran/data/quran_repository.dart` replaces `SurahServices`. Used by the readers, the test screens and `AudioCenter`. `AyahServices` is gone: picking test verses is in `lib/util/test_random_ayah.dart`
- [x] **Test by juz starts offline.** It picks a verse from the juz's surah and verse ranges, then loads only that surah, instead of downloading the whole juz
- [x] **Settings:** `features/settings/data/settings_repository.dart`. Autoplay, reciter, language, translation, tracking mode, keep awake and notifications. Font and layout stay in `ReadingPreferences`, theme in `ThemeController`
- [x] **No more `ChangeNotifier`.** Audio, Takbeer, theme, language and settings are Riverpod `Notifier`s. Widgets watch only what they show, so `audioCenter` is no longer passed down through the readers. Fixes Takbeer, which stopped as soon as it started

---

## Done

Checked in the code. Merged into `dev`.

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
| Surah view model | `lib/features/quran/reader/presentation/quran_viewmodel.dart` |
| Audio provider and its state | `lib/services/audio_center.dart`, `lib/services/audio_state.dart` |
| Routes | `lib/routes/app_router.dart` |
| Reader navigation helpers | `lib/routes/reader_navigation.dart` |
| Service registration | `lib/core/di/locator.dart` |
