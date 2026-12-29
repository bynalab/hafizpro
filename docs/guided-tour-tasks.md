# Guided tour tasks

A short tour of the home screen for first-time users: highlight a few things, one line of text each, easy to skip.

**Status:** planned, not started. **Last checked against the code:** 2026-12-29

| Step | Status |
|------|--------|
| 1. Agree the decisions | When we start this |
| 2. Prepare: package upgrade and old code | Next |
| 3. Build the home tour | Next |
| 4. Replay from Settings | Next |
| 5. Reader tour | Later, optional |

## What exists today

- The first tour shipped in July 2025 and was dropped in the December 2025 home redesign (`b5019d0`). It highlighted settings, last read and the test cards, most of which have moved or gone, so it can't simply be restored.
- Left over from it: `lib/shared/widgets/showcase.dart`, the `showcaseview` 4.0.1 package, `saveUserGuide()` and `hasViewedShowcase()` in storage, and four `mainMenu...Showcase...` strings in all six languages. Nothing in the app uses them.
- The two `showcase-guide` stashes don't contain tour code. They are an old audio and test-screen refactor.

---

## 1. First: agree the decisions

| Question | Suggestion |
|----------|------------|
| What does it show? | Five steps: settings, search, reading progress, Test tab, Adhkar tab |
| Who sees it? | Everyone once, including people who update. It's short and can be skipped |
| When? | The first time home opens, after onboarding |
| Does skipping count as seen? | Yes. It can be replayed from Settings |
| Web too? | Yes, same tour |

---

## 2. Next: prepare

One PR, no visible change.

- [ ] Upgrade `showcaseview` from 4.0.1 to 5.1.0. Version 5 replaces `ShowCaseWidget` with `ShowcaseView.register()` / `unregister()`, and adds what we need: `onDismiss` and skipping steps that aren't on screen
- [ ] Delete `saveUserGuide()` and `hasViewedShowcase()` with their tests. Their saved flag, `has_view_showcase`, is already true for people who saw the 2025 tour, so reusing it would hide the new one from them
- [ ] Replace `ShowCase` with a `TourStep` widget in `lib/features/tour/`. The old name differs from the package's `Showcase` by one capital letter

## 3. Next: build the home tour

One PR.

- [ ] **Text:** title and one line for each step, in all six languages. Reuse the two settings strings and delete the two last read ones
- [ ] **Steps:** wrap the five targets in `TourStep`. The keys live in `main_menu_shell.dart` and are passed to the dashboard and bottom bar. Only the dashboard's settings button gets a key, because all three tabs have one
- [ ] **Buttons:** Next and Skip on each step, Done on the last
- [ ] **Start:** once, when home is the screen in front. Don't start it if a notification or link has opened another screen
- [ ] **Remember it:** save `has_seen_home_tour` with `setBool` when the tour is finished or skipped
- [ ] **Offline audio prompt:** it opens two seconds after home and would cover the tour. Show it after the tour ends
- [ ] **Hidden steps:** the progress card is missing when tracking is off, so skip that step
- [ ] **System back:** closes the tour instead of showing "press back again to exit"
- [ ] **Analytics:** tour started, finished, and skipped (with the step)

Tests:

- [ ] Shows on first open, and not on the second
- [ ] Skip saves the flag
- [ ] The offline prompt waits for the tour
- [ ] Works with progress tracking off

Check on a device: light and dark, Arabic (right to left), a small phone, large text, and web.

## 4. Next: replay from Settings

Can go in the same PR as step 3 if it stays small.

- [ ] "Show app tour" row in Settings that returns home, switches to the Quran tab and starts the tour
- [ ] Test: replay works after the tour has been seen

## 5. Later, optional: reader tour

Decide after seeing how many people finish the home tour.

- [ ] A separate tour the first time a reader opens: play controls, repeat range, reader layout, bookmarking
- [ ] Its own saved flag, so it doesn't depend on the home tour
