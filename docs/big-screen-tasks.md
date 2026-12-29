# Big screen tasks

On tablets and web, show the list on one side and the content on the other, so users can switch surah or juz without leaving the screen. Phones stay as they are.

**Status:** planned, not started. **Last checked against the code:** 2026-12-29

| Step | Result | Status |
|------|--------|--------|
| 1. Shared layout | One two-panel widget and one width rule | Next |
| 2. Tests | Surah or juz list beside the test | Next |
| 3. Reader | Surah or juz list beside the text | After step 2 |

Tests come first: they are smaller, and they prove the layout before the reader uses it.

## What exists today

- The surah test list splits in two at 600 px, but the right side only ever says "Select a Surah". Choosing surahs and pressing Continue opens the test full screen.
- 600 px is too low: many phones in landscape are wider than that, so they get the empty panel too.
- The juz test list has no split. On web it is limited to 800 px.
- The whole web app is limited to 800 px by `_WebResponsiveWrapper` in `main.dart`, so two panels would be cramped there.
- The readers have no big-screen layout.

---

## 1. Next: shared layout

One PR.

- [ ] `TwoPanelLayout` widget: list on the left at a fixed width (about 360 px), content filling the rest. Sides swap in Arabic
- [ ] Split only when at least 840 px is available. Measure with `LayoutBuilder`, because on web `MediaQuery` gives the window width, not the width the app is allowed to use
- [ ] Raise the 800 px web limit for two-panel screens only. Other screens keep it
- [ ] Use it in the surah test list, so phones in landscape stop showing the empty panel

## 2. Next: tests

One PR for surah, one for juz.

- [ ] **Surah:** choose surahs on the left and press Continue; the test opens on the right. Changing the selection and pressing Continue starts a new test
- [ ] **Juz:** tap a juz on the left; the test opens on the right
- [ ] Highlight what is being tested in the list
- [ ] Hide the test's own back button inside the panel. It calls `Navigator.pop`, which would close the whole screen
- [ ] **Audio when switching:** `TestBySurah` and `TestByJuz` start and end the audio session themselves. Ending is asynchronous, so swapping one test for another could stop the new test's audio or lose the reading session to restore. Start and end it once for the whole screen instead
- [ ] `test_screen.dart` sizes two boxes from the full screen width. Use the panel width
- [ ] The two list screens have nearly identical headers and search boxes. Share one widget

Tests: switching juz shows the new juz; a new surah selection restarts the test; narrow screens still open the test full screen; reading audio is restored after leaving.

## 3. After step 2: reader

- [ ] **Try the navigation first.** Next, previous and auto-advance replace the current route, which would replace the list as well. A nested auto_route router for the right panel should fix this: only the text changes, and the list keeps its scroll position and search. Reader links already go through `reader_navigation.dart`, so the change stays in one place
- [ ] Surah list beside the surah reader, juz list beside the juz reader
- [ ] The list highlights the open surah and follows next, previous and auto-advance
- [ ] Save reading progress before switching from the list, as next and previous already do
- [ ] Back leaves the reader in one step, however many surahs were opened
- [ ] A button to hide the list for full-width reading
- [ ] Check all three reader layouts, the audio controls and the resume banner in the narrower panel

Tests: choosing from the list changes the text and keeps the list's position; back returns to the opener; progress is saved when switching.

## Check on a device

- [ ] iPad in portrait and landscape, and rotating while a test or reader is open
- [ ] Phone in landscape keeps the phone layout
- [ ] Web: wide window, then resized to narrow
- [ ] Arabic, dark mode
