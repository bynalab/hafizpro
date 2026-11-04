# Android TV / Google TV

One APK serves phones and TVs. On a TV the app opens `TvHomeScreen` instead of
the splash/onboarding/phone menu; everything else is shared.

## How a TV is detected

`MainActivity` (now extends `AudioServiceActivity`, so background audio is
unchanged) answers `getDeviceTraits` on the `hafiz_pro/device` channel. A device
is a TV when `UiModeManager` reports `UI_MODE_TYPE_TELEVISION` or the system has
`FEATURE_LEANBACK`. `DeviceTraits.init()` runs before `runApp`; any failure keeps
the phone layout.

To try the TV layout on a phone or emulator:

```bash
flutter run --dart-define=FORCE_TV=true
```

## Manifest

- `LEANBACK_LAUNCHER` intent filter next to the existing `LAUNCHER` one.
- `android:banner="@drawable/tv_banner"` (320×180, `drawable-xhdpi`, generated
  from `assets/img/logo.png` on `AppColors.green500`).
- `uses-feature required="false"` for leanback, touchscreen, faketouch and
  microphone. Without the microphone entry, `RECORD_AUDIO` makes Google Play
  hide the app on most TVs.

## What the TV UI offers

| Area | Behaviour |
| --- | --- |
| Home | Continue reading (last TV position), bookmarks, 114-surah grid, reciter picker, audio downloads |
| Reader | List or focus layout (same setting as the phone). Verse cursor (Up/Down, Page/Channel ±5), OK plays from the verse, Left/Right to the control rail. Full screen hides the rail; OK then plays or pauses |
| Rail | Play/Pause, bookmark verse, Arabic size 28–72 (default 44, stored separately from the phone size), translation, transliteration, list/focus, full screen, previous/next surah |
| Remote media keys | Play/Pause, Play, Pause |
| Back | Leaves full screen without stopping audio; otherwise leaves the reader (saves position and reading progress); exits from home |

Reused as-is: `QuranViewModel`, `AudioCenter`, `SurahServices` (offline SQLite
text, downloaded audio used automatically), `ReadingProgressController`,
bookmarks and reading preferences in `IStorageService`, `SettingsController`
for reciter changes, `ReciterPickerSheet`, `DownloadManagerScreen`.

## Features not shown on TV

Memorisation tests, recitation checking and Ayah Finder rely on
`speech_to_text`/`record`, and most TVs have no microphone or speech
recogniser. Verse sharing (`share_plus`), external links (`url_launcher`) and
TTS settings intents often have no handler on TV. These stay phone-only; the
plugins are still linked, so nothing crashes if a TV happens to support them.

Arabic fonts come from `google_fonts` at runtime and are cached; on a TV that
has never been online the system Arabic font is used (same as phones).

## Manual testing still required

No TV emulator image or device was available while building this. Before
release, on an Android TV emulator (API 30+, 1080p) and one real Google TV
device:

1. Install the APK; the app appears in the TV launcher with the banner.
2. Navigate home with the D-pad only: header buttons, continue card,
   bookmarks row, every grid row down to surah 114; focus ring always visible.
3. Open a surah: Up/Down through verses, OK plays from the focused verse,
   audio follows the cursor, Back returns home and "Continue reading" points to
   the last verse.
4. Rail: play/pause, bookmark (appears on home), font size up/down, toggles,
   previous/next surah; remote Play/Pause key.
5. Turn off the network: reading still works; a downloaded surah still plays;
   streaming shows the offline audio sheet, which must be dismissable with
   Back/OK.
6. Reciter picker and Audio Downloads screens are usable with the D-pad.
   Arrow keys highlight the reciter search field; OK or a tap opens the
   keyboard, and Back closes it and returns to the highlight.
7. Switch the app language to Arabic and repeat steps 2–3.
8. Confirm the phone build is unchanged (launch, splash, onboarding, reader).
9. Check the Play Console device catalogue lists TV devices as supported.
