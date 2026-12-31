# Next features

What to build next, in order, with what each idea needs and what we leave out.

**Status:** step 2 is done, apart from the Takbeer decision. Step 1 has a few small gaps, unticked below. Steps 3 to 5 are done. Step 6 is not for now: we finish the main app first. **Last checked against the code:** 2026-12-31

| Step | Verdict | Status |
|------|---------|--------|
| 1. Reader fixes: Mushaf scroll, bismillah, flash | Do as asked | In progress |
| 2. Simpler home screen | Do | Done |
| 3. Grouped settings | Do | Done |
| 4. Download from the surah card | Do, with a small icon | Done |
| 5. Share several verses, then part of a verse | Do, with limits | Done |
| 6. Streak and badges | Not now | Kept below as a plan |

Test list for the whole app: [test-cases.md](test-cases.md). Small PRs, one per box group below.

---

## 1. Reader fixes

### Mushaf follows the current verse

- [x] Scroll inside the page to the current verse, during playback and after "Jump to verse", "Continue reading", a bookmark or a link
- [x] Don't scroll if the verse is already fully visible
- [x] Works in the surah and juz readers, at every font size, and after changing the font size. Checked by `test/features/quran/mushaf_scroll_test.dart`
- [x] Changing the reader settings keeps the current verse. It used to go back to the start of the page or surah when nothing was playing
- [x] Opens at the right verse when the app has just started. It used to land a few verses later, because the text shrinks when its font loads
- [x] "Jump to verse" scrolls back to the verse that is already current
- [ ] Mushaf shows each surah as one long page, because the Quran text in the app has no page numbers. Turning real Mushaf pages needs the page of all 6,236 verses
- [x] Focus on Android: a quick swipe that starts on the verse text turns the page. The selectable text used to take the swipe first. Checked by `test/features/quran/reader_layouts_test.dart`

### Reading progress counts everywhere

- [x] Mushaf: each verse counts by itself. Before, 60% of the whole surah had to be on screen, so long surahs never counted
- [x] Juz reader: reading counts in all three layouts, with the message, Undo and the "mark as read" button
- [x] A verse taller than the screen, like 2:282, counts when it fills most of the screen. It never counted before, in any layout
- [x] Closing the app from inside a reader keeps what was read. It used to be lost

Checked by `test/features/quran/reader_progress_test.dart`.

### Bismillah is highlighted while it plays

- [x] Surah reader: highlight it while it plays, in all three layouts, instead of verse 1
- [x] Go back to it when the surah repeats
- [x] Opening a surah while its bismillah is playing highlights the bismillah, not verse 1
- [x] Show it above verse 1 in the Focus view, in both readers
- [x] Juz reader: play it before each surah that starts in the juz, and highlight it in all three layouts
- [x] Tapping another verse while a juz plays goes to that verse. It used to pause
- [x] Offline without Al-Fatihah downloaded, leave the bismillah out so downloaded surahs still play
- [x] Juz with a reciter who has one file per surah: each surah plays once. It used to repeat once for every verse
- [x] The player bar starts a juz from the current verse, or from its surah with those reciters. It used to start the juz over

With one file per surah, a juz that starts partway through a surah still plays that surah from its beginning, because we don't know where each verse is in the file.

Reciters with one file for the whole surah aren't covered: we can't tell when their bismillah ends. Checked by `test/features/quran/bismillah_test.dart`.

### No flash when opening and closing screens

**Cause:** `auto_route` 11.2.0 draws page changes with the separate `material_ui` package. That package can't see the app's theme, so every page change on Android faded through a default light colour. `auto_route` is held at 11.1 in `pubspec.yaml` until the whole app moves to `material_ui`.

- [x] Page changes use the app's own colours, checked by `test/routes/page_transition_test.dart`
- [x] Show the reader's top bar straight away, with the loader only below it
- [x] Settings opens without a loader. Only the version number arrives later
- [x] Downloads uses the theme's background, like Settings
- [ ] Check every screen in light and dark on a real Android phone and iPhone
- [ ] Later: move the app to `material_ui`, then allow newer `auto_route` versions

---

## 2. Simpler home screen

| Before | Problem | Change |
|--------|---------|--------|
| Green Quran button, top left, on all three tabs | Tapping it does nothing | Remove |
| Light/dark button on all three tabs | Rarely used, takes the best spot | Move to Settings. Put Bookmarks there |
| "Challenge yourself" / "Continue your last test" | Repeats the Test tab | "Continue your last test" moved to the Test tab. "Challenge yourself" is gone: it opened the same test as "Random Verses" there |
| "Last Read" card | Showed the newest **bookmark**, not where you stopped reading | "Continue reading" shows the real last position |
| "Now Playing" card | Large, and pushes the surah list down | Small player bar above the bottom menu |
| Progress card | Shows the percentage twice | Show it once |

Result: search, progress, continue reading, then the surah and juz list.

- [x] Save the last verse open in the surah and juz readers, and use it for "Continue reading". Saved when you leave the reader or the app, in all three layouts. Checked by `test/features/quran/reading_place_test.dart`
- [x] The other changes in the table. Checked by `test/routes/reader_navigation_test.dart`
- [x] The player bar shows on all three tabs and has a close button, so a paused surah doesn't cover the list for good.
- [x] A place counts only after 10 seconds in the reader, so opening the wrong surah doesn't replace it. Less for surahs under 7 verses: 1.5 seconds a verse
- [x] Messages on home show above the bottom menu and the player bar. They used to cover the tabs for a few seconds
- [x] "Continue reading" can be closed. That brings back the place before it, from the last 5. Going back to an earlier verse of the same surah keeps the later place too
- [x] Bookmarks can be opened without having one. It used to need a bookmark first
- [ ] The Takbeer card is switched off in code and nothing else in the app opens that screen. Decide: show it only around Eid, or delete it
- [x] "Continue your last test" no longer opens verse 0 with an error. Opening a test after other audio had played to its end saved an empty one. Checked by `test/features/quran/last_test_test.dart`
- [x] [guided-tour-tasks.md](guided-tour-tasks.md) still fits: its five targets are all on the new home screen

---

## 3. Grouped settings

Settings was 12 rows in one list, in mixed order, and the reader's text settings could only be reached from inside a reader.

| Group | Rows |
|-------|------|
| Reading | Reading Preferences (font, size, List/Focus/Mushaf), Translation, Progress tracking, Keep screen awake |
| Audio | Reciter, Downloads |
| Tests | Play the verse automatically |
| App | Language, Light/dark theme, Notifications |
| Help | Report a bug, Join the community, Rate us, website and version as small text at the bottom |

- [x] Group titles, with the rows of a group in one card
- [x] Theme row: system, light, dark
- [x] "Reading Preferences" opens the same sheet the reader uses, tall enough to show every option
- [x] Translate the text that was English only: "Translation", the Adhkar settings sheet and the Quran Progress card
- [x] Adhkar Reminders works: morning and evening each have a switch and a time, saved at once, and tapping a reminder opens the adhkar. Before, the switch did nothing
- [x] They start off. A card on the Adhkar tab asks once: "Turn on" or "Not now"
- [x] Opening the app in the same minute as the daily notification no longer brings a second one a minute later
- [x] The app no longer opens the phone's "Alarms & reminders" page. On Android 14 and newer it came up at every start, and the app waited behind it. Without that permission, notifications can come up to an hour late. Checked by `test/services/notification_service_test.dart`
- [x] The daily notification survives restarting the phone. Before, it was cancelled until the app was next opened

No search and no sub-pages: five short groups fit without them.

---

## 4. Download from the surah card

- [x] Small download icon beside the play button: download, progress (tap to cancel), done
- [x] Downloads for the reciter chosen in Settings
- [x] Tapping "done" offers to delete, and asks first
- [x] Say when a download fails. Today the app only logs it
- [x] Keep the Downloads screen in Settings for other reciters and deleting
- [x] Hidden on web
- [x] **First:** make the "is it downloaded?" check cheap. For verse-by-verse reciters it looks for every verse file, up to 6,236, and the Downloads screen repeats that on every progress update. Read the folder once, then update one surah at a time
- [x] Cancelling stops a verse-by-verse surah for good and removes its files
- [x] Say that downloads are per reciter: a sheet before the first download, the reciter's name in a message after that, and a clearer box on the Downloads screen
- [x] Downloads offers to switch when it lists someone other than the reciter the app plays
- [x] No phone notifications for downloads. They came one for each verse, and combining them ran more than a minute behind on Al-Baqarah

Not now: a download button on juz cards. A juz can start and end inside a surah, so "downloaded" would be unclear.

---

## 5. Sharing verses

### Share sheet, first

- [x] The share button opens a sheet that shows the image before it's sent
- [x] From and To pick verses in a row, within one surah, in the surah and juz readers, with a line that explains them. The reference reads `Al-Baqara · 2:255-257`
- [x] With several verses, the translation shows each verse's number in gold before it
- [x] Both, Arabic or Translation. Starts the way the reader shows the verse
- [x] A translation without the Arabic names its translator
- [x] Stops adding verses at about the length of 2:282, the longest verse, and says so. A single verse always fits
- [x] Very long translations are no longer cut off with "…"

Checked by `test/features/quran/verse_share_test.dart`.

### Part of a verse, second

The words people select are the words in the image: only Arabic, or only translation. We never match one to the other, because the app can't tell which words of the translation belong to which Arabic words.

- [x] Select text, then "Share as image" in the menu that shows Copy. It opens the same sheet, without From, To and the text choice
- [x] In List, Focus and Mushaf. Mushaf has only Arabic. The transliteration can only be copied
- [x] Always includes the reference to the full verse, and "…" where words are left out, so a part can't be mistaken for the whole verse
- [x] Whole words only: a selection that starts or ends inside a word takes the full word
- [x] If the selection covers several verses in Mushaf, the reference covers all of them. Text longer than one image gets a message instead
- [x] Selected Arabic is highlighted only up to where the selection ends. Flutter used to highlight the rest of the line too

Checked by `test/features/quran/verse_excerpt_test.dart`.

Not now: picking verses that aren't next to each other. One image would then mix separate passages.

---

## 6. Streak and badges (not now)

People open the app to read, listen and test themselves, and a streak only counts that. It can also make them feel guilty about a missed day. Build it only if users ask for it. This is the plan for then.

### Needed first

- [ ] **Save activity by day.** The app only saves which verses were read, not when
- [ ] **Count re-reading.** Verses already marked as read aren't saved again, so someone revising a finished surah would lose the streak
- [x] **Count juz reading.** Done in step 1

### Streak

- [ ] A day counts after reading 5 verses, or finishing 3 test verses
- [ ] One missed day a week doesn't break it
- [ ] Shown on the progress card. Tapping it opens Reading Insights with the last 7 days
- [ ] Uses the phone's own date. Travelling or changing the clock never removes days
- [ ] Hidden when progress tracking is off

### Badges

Eight to start, shown in Reading Insights:

- [ ] **Reading:** first surah, first juz, half the Quran, whole Quran
- [ ] **Streak:** 7, 30 and 100 days
- [ ] **Tests:** 50 verses tested
- [ ] People who already earned one get it on the first open, in one message
- [ ] Undo and Reset don't take badges away

Not now: points, levels, leaderboards and "you're about to lose your streak" messages. They turn worship into a competition, and leaderboards also need accounts and a server.

A tested verse means its audio finished playing. Tests have no right or wrong answer, so badges can't be about scores.
