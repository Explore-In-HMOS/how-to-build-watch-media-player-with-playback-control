# How to Build Watch Media Player with Playback Control

HarmonyOS smart watch codelab for a round "Now Playing" screen: three bundled MP3 tracks play through `AVPlayer`, the app registers itself as an `AVSession` audio provider (metadata, playback state, command listeners), and the UI drives playback only through the session's own `AVSessionController` (`sendControlCommand` for play, pause, next, previous) and renders state from the controller's `playbackStateChange` and `metadataChange` events. Tracks auto-advance on completion; audio interrupts and output device changes pause playback. Part of the [Explore-In-HMOS sample catalog](https://github.com/Explore-In-HMOS/hmos-index).

## Project

| | |
|---|---|
| Platform | Smart wearable (HarmonyOS watch), `deviceTypes: ["wearable"]` |
| Language | ArkTS with ArkUI, Stage model, single page |
| SDK | Target HarmonyOS 6.0.1(21), compatible 6.0.0(20) (`build-profile.json5`) |
| Kits | AVSession Kit (`avSession`), Media Kit (`media.AVPlayer`), Audio Kit (interrupt types), Image Kit (album art `PixelMap`), Basic Services Kit |
| Permissions | None |
| Third-party packages | None (`@ohos/hypium` template tests only) |
| Tested on | Huawei Watch 5 |

## Layout

| Path | Role |
|---|---|
| `entry/src/main/ets/pages/Index.ets` | Now Playing UI: title, artist, elapsed/duration, previous, play/pause, next; creates and releases the manager |
| `entry/src/main/ets/session/MediaSessionManager.ets` | AVPlayer + AVSession + AVSessionController lifecycle, listeners, state sync |
| `entry/src/main/ets/model/MockTrackData.ets` | `MOCK_TRACKS`: 3 tracks with asset id, title, artist, duration (ms), album art and raw file name |
| `entry/src/main/ets/common/Constants.ets` | Session tag, log tag, album art raw file names |
| `entry/src/main/resources/rawfile/track_00{1,2,3}.mp3` | Bundled audio, about 10 s, 8 s and 12 s |
| `entry/src/main/resources/base/element/string.json` | UI strings, including the glyphs used as button labels (`icon_play`, `icon_pause` ...) |

## How playback is wired

- Order in `initialise`: create AVPlayer, create AVSession (`'audio'`), set metadata and state, register provider listeners (`play`, `pause`, `stop`, `playNext`, `playPrevious`, `seek`), `activate()`, `getController()`, subscribe to controller events, read initial state, load the first track.
- UI buttons never touch the AVPlayer directly: they send commands through the controller, the provider listeners act on the AVPlayer, and the UI updates from controller events. Keep that loop when adding controls.
- Tracks load with `resourceManager.getRawFd()` into `avPlayer.fdSrc`; the `initialized` state triggers `prepare()`, and `prepared` starts playback only when `isPlaying` is set.
- `duration` in `MOCK_TRACKS` is hard-coded in ms and must match the MP3 length when tracks are replaced.
- Album art is loaded from `rawfile` by the names in `Constants` (`album_*.jpg`); those files are not in the repo, so the load fails with a warning and metadata has no image.
- `release()` (called from `aboutToDisappear`) releases the player, removes every listener and destroys the session. There is no background task, so playback is tied to the page.

## Build and run

1. Open the repository root in DevEco Studio 6.0 or later (SDK 6.0.1(21)).
2. Signing: `signingConfigs` in `build-profile.json5` is empty on purpose. Use File > Project Structure > Signing Configs > Automatically generate signature, or a manual profile with the watch UDID.
3. Build: Build > Build Hap(s), or `hvigorw assembleHap --mode module -p product=default` with the DevEco command line tools.
4. Run on a watch or the wearable emulator. Device setup: [Run on a Smart Wearable](https://github.com/Explore-In-HMOS/hmos-index/blob/main/docs/GETTING_STARTED.md#5-run-on-a-smart-wearable).

## Conventions

- Write "HarmonyOS", never "HarmonyOS NEXT" or "Harmony OS", in code, strings and docs.
- The first line of `README.md` is the catalog index note; keep it first. README titles use "How To ..." with every word capitalized (the current title still has a lowercase "to").
- Never commit signing material (`*.p12`, `*.cer`, `*.p7b`).
- License: MIT, `Copyright (c) <year> Explore-In-HMOS`.
