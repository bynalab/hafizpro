# Test cases

Manual tests for the whole app as it works today. **Written from the code:** 2026-12-29, branch `dev`

**Before a release:** run every case marked ★ on one Android phone and one iPhone. Run the full list after a big change.

**Setups to cover:** Android, iPhone, web · light and dark · English and Arabic · online and offline · new install and update from the store version

**Reporting a problem:** case number, device, app version, what happened, screenshot.

---

## 1. First start and onboarding

- [ ] **1.1 ★ New install:** open the app → splash for about 3 seconds, then onboarding
- [ ] **1.2 ★ Finish onboarding:** tap through the 3 pages → home opens
- [ ] **1.3 ★ Open again:** close and reopen → splash, then home, no onboarding
- [ ] **1.4 Close halfway:** close the app on page 2, reopen → onboarding starts again
- [ ] **1.5 ★ Update:** install over the store version → progress, bookmarks and settings are kept
- [ ] **1.6 Offline audio message:** first time on home → appears after about 2 seconds, and never again
- [ ] **1.7 New install, offline:** onboarding, home and Quran text all work

## 2. Home

- [ ] **2.1 ★ Tabs:** Quran, Test and Adhkar each open, and the Quran tab keeps its scroll position
- [ ] **2.2 ★ Surah/Juz switch:** the list changes, and the switch stays visible while scrolling
- [ ] **2.3 ★ Open a surah and a juz:** the right one opens
- [ ] **2.4 Play from a card:** audio starts, the button shows pause, and the player bar appears above the bottom menu
- [ ] **2.5 ★ Player bar:** stays on all three tabs, and previous, pause and next work. Tapping it opens the right surah or juz. Close stops the audio and hides it, and playing the same surah again brings it back. Also with a reciter who has whole-surah audio
- [ ] **2.6 Progress card:** numbers match Reading Insights. Tapping opens it. Hidden when tracking is off
- [ ] **2.7 Last test, on the Test tab:** hidden before any test. After finishing a test verse, "Continue your last test" opens that verse. Let An-Naas play to its end, then open a test and go straight back → the card still shows the same verse
- [ ] **2.8 ★ Continue reading:** in List, Focus and Mushaf, stay at least 10 seconds, scroll or swipe to another verse and go back → the card shows that verse, and opens it there. The same for a juz
- [ ] **2.9 Coming back:** read or bookmark something, go back → cards are up to date
- [ ] **2.10 Theme, in Settings:** System, Light and Dark change the app at once, and the choice is kept after a restart
- [ ] **2.11 Back button (Android):** first press shows "Press back again to exit", the second within 2 seconds closes the app
- [ ] **2.12 Continue reading after closing the app:** read for at least 10 seconds, move to another verse, close the app from the reader, open it again → the card shows that verse
- [ ] **2.13 Continue reading, first time:** hidden until something has been read, also with bookmarks
- [ ] **2.14 Bookmarks button:** opens the bookmarks, also when there are none
- [ ] **2.15 ★ Wrong surah:** with a place saved, open another surah and go back within 10 seconds → the card still shows the old place
- [ ] **2.16 ★ Close Continue reading:** read in another surah for longer, go back, tap the X → the place before it returns. With none left, the card disappears
- [ ] **2.17 Very short surah:** open Al-Kawthar, read it, go back after about 5 seconds → the card shows it
- [ ] **2.18 Messages on home:** read something and go back → the message is above the bottom menu, and the tabs still work

## 3. Search

- [ ] **3.1 ★ By name:** "baq" → Al-Baqara
- [ ] **3.2 ★ By number:** "2" → only Al-Baqara
- [ ] **3.3 ★ By verse:** "2:255" → Al-Baqara, and tapping opens verse 255
- [ ] **3.4 Not valid:** "2:300", "115" and "xyz" → no results, no crash
- [ ] **3.5 Clear:** the full list and the cards come back
- [ ] **3.6 Juz:** search on the Juz side finds the juz

## 4. Reader: reading

Run in **List, Focus and Mushaf**, for a surah and for a juz.

- [ ] **4.1 ★ Opens:** right title, verse count and text
- [ ] **4.2 ★ Change layout:** each layout opens on the same verse
- [ ] **4.3 ★ Next and previous:** surah 1 has no previous, 114 has no next. The same for juz 1 and 30
- [ ] **4.4 ★ Back:** one press returns home, even after several next or previous taps
- [ ] **4.5 Jump to verse:** tap the title, pick a verse → it opens there. Scroll away and pick the same verse → it goes back to it
- [ ] **4.6 Bismillah:** in List, Focus and Mushaf, shown above every surah except 1 and 9
- [ ] **4.7 Surah change inside a juz (juz 30):** each surah has a title, and verse numbers restart
- [ ] **4.8 Font size and font:** smallest and largest, all three fonts → nothing is cut off
- [ ] **4.9 Translation and transliteration:** each turns on and off, and the choice is kept
- [ ] **4.10 Long surah:** scroll Al-Baqara from top to bottom → smooth, no crash
- [ ] **4.11 Rotate the phone:** the same verse stays in view
- [ ] **4.12 ★ Quick swipe in Focus:** swipe fast on the verse text → the page turns. Holding a word still selects it, and the handles still move

## 5. Reader: audio

- [ ] **5.1 ★ Play a surah:** bismillah first (not for 1 and 9), highlighted while it plays, then verse 1. After that the current verse is highlighted
- [ ] **5.2 ★ Follows along:** List scrolls to the current verse, Focus turns the page, and Mushaf scrolls to the verse
- [ ] **5.3 ★ Play one verse:** its play button starts there, also while another verse is playing, in a surah and in a juz
- [ ] **5.4 Pause and resume:** continues from the same place
- [ ] **5.5 Player bar:** collapses and expands, the slider moves the audio, and text isn't hidden behind it
- [ ] **5.6 Speed:** 1x → 1.5x → 2x → 1x
- [ ] **5.7 Repeat:** off → surah → verse → off, and each one repeats correctly
- [ ] **5.8 Repeat verses:** hold the repeat button, pick 3 to 5 → only those repeat. Turn repeat off → the surah continues after verse 5
- [ ] **5.9 ★ End of surah:** the next surah starts and the reader moves to it
- [ ] **5.10 Play a juz:** continues from one surah to the next, with the bismillah played and highlighted in between (not before 1 and 9)
- [ ] **5.11 ★ Screen off:** audio continues, and the lock screen controls work
- [ ] **5.12 Interruptions:** a phone call, another audio app, unplugged headphones → no overlapping sound, no crash
- [ ] **5.13 Leave the reader:** audio continues, and home shows the player bar
- [ ] **5.14 Change reciter while playing:** the new voice is used
- [ ] **5.15 Reciter with whole-surah audio:** the surah plays, and "Repeat verses" isn't offered. In a juz, each surah plays once, then the next one starts
- [ ] **5.16 ★ Offline, not downloaded:** a clear message, no endless loading

## 6. Reading progress

- [ ] **6.1 ★ Smart:** read several verses slowly, go back → message with the last verse, and progress goes up
- [ ] **6.2 Smart, too fast:** scroll quickly through and leave → nothing is saved
- [ ] **6.3 ★ Undo:** tap it on the message → the verses are unread again
- [ ] **6.4 Manual:** tap the double tick on verse 5 → verses 1 to 5 are read
- [ ] **6.5 Off:** nothing is saved, and the progress card is hidden
- [ ] **6.6 Skipped verses:** jump ahead, read, leave, return → "You skipped some verses". Continue goes there, and dismiss closes it
- [ ] **6.7 Next surah:** read, tap next → progress of the first surah is saved
- [ ] **6.8 ★ Juz:** the same as 6.1, 6.3 and 6.4 in a juz. The message names the surah
- [ ] **6.9 Reading Insights:** read, remaining and completed match. Each surah shows its own progress and date
- [ ] **6.10 Reset a surah, reset all:** each asks first, and Cancel changes nothing
- [ ] **6.11 ★ All layouts:** 6.1 works in List, Focus and Mushaf, also in a long surah
- [ ] **6.12 Very long verse:** read 2:282 slowly, go back → it counts
- [ ] **6.13 Close the app while reading:** read several verses, swipe the app away, open it → progress went up

## 7. Bookmarks

- [ ] **7.1 ★ Add and remove:** in the surah and juz readers, and still there after a restart
- [ ] **7.2 ★ Open:** from the Bookmarks button on home → right verse, in the surah or juz it was saved from
- [ ] **7.3 Delete:** asks first. No keeps it, Yes removes it
- [ ] **7.4 Empty:** shows a helpful message

## 8. Sharing and copying

- [ ] **8.1 ★ Share a verse:** the share button shows the image first. It has the Arabic, the reference and the logo, and the translation if the reader shows it
- [ ] **8.2 ★ Several verses:** From and To add and remove verses. Each verse is numbered and the reference covers them all. Same in a juz
- [ ] **8.3 Arabic or Translation only:** the image has only that text. The translation names its translator
- [ ] **8.4 Longest verse (2:282):** both texts are readable and not cut off, also in the image that arrives in the other app
- [ ] **8.5 Too many verses:** plus turns off, and a message says why. At the first or last verse of a surah it turns off without a message
- [ ] **8.6 Close the phone's share menu:** the sheet is still there, no error. After sharing, it closes
- [ ] **8.7 Select and copy text:** works in List, Focus and Mushaf
- [ ] **8.8 ★ Share part of a verse:** hold a word, drag to select more, then "Share as image". The image has only those words, in full, with "…" where the verse has more, and the reference. Works on the Arabic and on the translation, in List and Focus
- [ ] **8.9 Part of a verse in Mushaf:** same, also across two verses. Both are numbered and the reference covers them. Select all in a long surah says it's too long for one image
- [ ] **8.10 Web:** says sharing images isn't available in the browser

## 9. Tests

- [ ] **9.1 ★ By surah:** choose several, Continue → verses come only from those
- [ ] **9.2 ★ By juz:** the verse is inside that juz
- [ ] **9.3 ★ Random:** verses from anywhere
- [ ] **9.4 ★ Next and previous:** buttons and swipes both work
- [ ] **9.5 First and last verse:** shows "Beginning" or "End of Surah", or moves to the next chosen surah
- [ ] **9.6 New verse:** the refresh button gives another one
- [ ] **9.7 Auto play on and off:** the verse plays by itself, or waits
- [ ] **9.8 Speed:** goes from 0.5x to 2.5x and round again
- [ ] **9.9 Jump to a verse:** opens and plays that verse
- [ ] **9.10 Read entire surah or juz:** opens the reader. Back returns to the test
- [ ] **9.11 Reciter with whole-surah audio:** explains why, and lets you choose another reciter
- [ ] **9.12 Recite the next verse:** allow the microphone, recite → a score and the recognised text. Audio stays silent while recording
- [ ] **9.13 Microphone refused:** a message says to allow it in the phone's settings, and the test still works
- [ ] **9.14 Start a test while a surah plays:** the surah stops. After the test it's ready to resume at the same place
- [ ] **9.15 Offline:** a clear error with Try Again
- [ ] **9.16 Recitation sounds right:** the real verse shows. Continue makes it the current verse
- [ ] **9.17 Recitation didn't match, or almost:** the verse stays hidden, with Try Again and Show verse. After Show verse there is a Continue button
- [ ] **9.18 Say nothing, then stop:** a message says nothing was heard
- [ ] **9.19 Recite on the last verse of a surah:** a message says there is no next verse, and it doesn't listen
- [ ] **9.20 Leave while listening:** the microphone turns off

## 10. Ayah Finder

- [ ] **10.1 Recite a known verse:** the right verse is near the top, with a match percentage
- [ ] **10.2 Open in reader:** opens at that verse
- [ ] **10.3 Silence or other speech:** no crash, "No matches found yet"
- [ ] **10.4 Microphone refused:** a message says to allow it in the phone's settings, and it stops listening
- [ ] **10.5 Leave, or open a verse, while listening:** the microphone turns off

## 11. Adhkar

- [ ] **11.1 ★ Each category opens:** Morning and Evening show the same list (current behaviour)
- [ ] **11.2 Details:** swipe and arrows both work, the counter is right, and arrows stop at the ends
- [ ] **11.3 Read the translation aloud:** starts and stops, and stops on leaving
- [ ] **11.4 Voice settings:** opens the phone's own voice settings
- [ ] **11.5 ★ Reminders:** set the morning one 2 minutes ahead and close the app → it arrives, and tapping it opens the morning and evening adhkar. Back goes home. On Android 14 and newer it can be up to an hour late
- [ ] **11.6 Reminders card:** a new user sees it on the Adhkar tab. "Turn on" turns on both, "Not now" turns on nothing, and it doesn't come back after either
- [ ] **11.7 Reminders, on and off:** morning and evening are separate, and both are kept after a restart
- [ ] **11.8 Reminders, notifications refused:** the switch stays off, and the sheet or the card says why

## 12. Downloads (not on web)

- [ ] **12.1 ★ Download a surah:** from its card on home, a ring fills up, then a tick. In Settings → Audio Downloads it says "Ready Offline"
- [ ] **12.2 ★ Play it offline:** turn on airplane mode → it plays
- [ ] **12.3 Cancel:** tap the ring, it asks first, then the ring goes away at once and the surah can be downloaded again
- [ ] **12.4 Delete:** tap the tick, it asks first, then the surah needs internet to play
- [ ] **12.5 Another reciter:** downloads are separate for each reciter, and the cards follow the one chosen in Settings
- [ ] **12.6 Lose internet halfway:** no crash, and it can be started again
- [ ] **12.7 Leave the screen or the app:** the download continues or can be restarted
- [ ] **12.8 Several at once:** each shows its own progress
- [ ] **12.9 Restart the app:** downloaded surahs still show as ready
- [ ] **12.10 No internet:** a message says it couldn't download, and trying again later only gets what is missing
- [ ] **12.11 First download:** a sheet names the reciter and says each one is downloaded separately. "Change" picks another. It only shows until the first download
- [ ] **12.12 Later downloads:** a message names the reciter. "Change Reciter" replaces the download with the new reciter's
- [ ] **12.13 Downloads lists another reciter:** it says who you're listening to, and "Switch to" changes that everywhere

## 13. Settings

- [ ] **13.1 ★ Kept after a restart:** change every setting, close and reopen
- [ ] **13.2 ★ Reciter:** search, choose → used in the reader and in tests
- [ ] **13.3 First change away from Alafasy:** the WhatsApp message appears once only
- [ ] **13.4 ★ Language:** all six, and Arabic reads right to left
- [ ] **13.5 Translation:** the new one shows in the reader
- [ ] **13.6 ★ Reading Preferences:** change the font, size and layout here → a reader opens with them. The same sheet opens from a reader
- [ ] **13.7 Keep screen awake:** on → the screen stays on. Off → it turns off as usual
- [ ] **13.8 Links:** report a bug, website and community open the right page
- [ ] **13.9 Rate Us:** opens the store page. Hidden on web
- [ ] **13.10 Version:** matches the build being tested

## 14. Notifications and rating

- [ ] **14.1 ★ Daily notification:** set a time 2 minutes ahead → it arrives, app open or closed. On Android 14 and newer it can be up to an hour late
- [ ] **14.2 Test notification:** arrives at once
- [ ] **14.3 Turn off:** nothing arrives
- [ ] **14.4 Permission refused:** no crash
- [ ] **14.5 Restart the phone:** the next notification still arrives
- [ ] **14.6 Rating request:** at least 1 day after the first open, and after 1 finished surah, 3 test verses or 20 verses read → may appear on returning home. The store decides, so not seeing it isn't a failure
- [ ] **14.7 Not again:** no second request within 30 days, and none after tapping Rate Us
- [ ] **14.8 ★ New install on Android 14 or newer:** close and open the app three times → the "Alarms & reminders" settings page never opens

## 15. Links

Need the store and website setup first.

- [ ] **15.1 ★ App closed:** tap `https://app.hafizpro.com/surah/2?ayah=5` in a message → the app opens at verse 5
- [ ] **15.2 ★ App running:** the same link opens that verse, and back goes home
- [ ] **15.3 Juz link:** `/juz/30` opens juz 30
- [ ] **15.4 Before onboarding:** onboarding comes first
- [ ] **15.5 Wrong link:** `/surah/999` → no crash
- [ ] **15.6 App not installed:** the website opens on the same page

## 16. Web

- [ ] **16.1 ★ Opens and reads:** home, a surah, a juz and audio work in Chrome and Safari
- [ ] **16.2 ★ Refresh:** refreshing on `/surah/2` stays there
- [ ] **16.3 Old address:** `/#/surah/2` opens surah 2
- [ ] **16.4 Browser back and forward:** go to the right pages
- [ ] **16.5 No phone-only features:** downloads and Rate Us are hidden, and `/downloads` goes home
- [ ] **16.6 Narrow and wide window:** nothing is cut off

## 17. Whole app

- [ ] **17.1 ★ Every screen in dark mode:** all text is readable
- [ ] **17.2 ★ Opening and closing screens:** smooth, no flash of another colour
- [ ] **17.3 Largest system text size:** buttons can still be used
- [ ] **17.4 Small phone and tablet:** nothing overlaps
- [ ] **17.5 Internet lost and back:** the app recovers without a restart
- [ ] **17.6 In the background for 30 minutes:** returns without a crash
- [ ] **17.7 Fast tapping:** double-tapping a card opens one screen, not two
- [ ] **17.8 Screen reader (TalkBack or VoiceOver):** main buttons say what they do
- [ ] **17.9 Low storage:** a download fails without a crash

---

## What the automatic tests already cover

`flutter test` runs 348 checks: opening and moving between readers, links, progress and Undo, bookmarks, saved settings, reader layouts, repeat and finished audio, downloads, rating rules, and the Quran and juz data. They don't cover real audio, the microphone, notifications, or how screens look, so check those by hand.
