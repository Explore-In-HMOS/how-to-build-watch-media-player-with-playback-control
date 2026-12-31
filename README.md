> **Note:** To access all shared projects, get information about environment setup, and view other guides, please visit [Explore-In-HMOS Index](https://github.com/Explore-In-HMOS/hmos-index).
>
> **Catalog:** See this project with related samples on the [catalog website](https://explore-in-hmos.github.io/projects/how-to-build-watch-media-player-with-playback-control/), or [browse all samples](https://explore-in-hmos.github.io/). New here? Read the [introduction article](https://medium.com/huawei-developers/600-open-source-samples-for-building-harmonyos-apps-24bbb370caf6).

# How to Build Watch Media Player with Playback Control

A wearable media player with AVSession-based playback control for HarmonyOS watches. The app plays real audio tracks via AVPlayer, manages session metadata and playback state through AVSession, and exposes full playback control (play, pause, next, previous) through an AVSessionController  all from a compact round watch UI.

# Preview

<div>
  <img src="screenshots/ss1.png" width="24%">
  <img src="screenshots/ss2.png" width="24%">
  <img src="screenshots/ss3.png" width="24%">
</div>

# Use Cases

- **Audio Playback via AVPlayer** — Play MP3 tracks loaded from `resources/rawfile/` using `AVPlayer.fdSrc`, with the full state machine (`idle` → `initialized` → `prepared` → `playing` → `completed`) handled in `stateChange` callbacks.
- **AVSession Provider** — Register the app as an AVSession provider: set `AVMetadata` (title, artist, duration) and `AVPlaybackState` (state, position, speed) so the system media controller can display and manage playback.
- **AVSessionController** — Obtain an `AVSessionController` from the same session via `getController()`, read state and metadata reactively through `playbackStateChange` and `metadataChange` event subscriptions.
- **Playback Commands** — Send play, pause, next, and previous commands from the watch UI through `sendControlCommand`, which are received by the provider-side command listeners and forwarded to the AVPlayer.
- **Auto Track Advance** — When a track completes (`stateChange('completed')`), the player automatically resets and loads the next track in the playlist.

# Tech Stack

- **Languages**: ArkTS
- **Frameworks**: HarmonyOS SDK (API 20+)
- **Tools**: DevEco Studio 6.0
- **Libraries & Kits**:
    - `@kit.AVSessionKit`
    - `@kit.MediaKit`

 **Target APIs**

| Module | API Used |
|---|---|
| **avsession** | `avSession.createAVSession()` |
| **AVSession** | `session.activate()` / `session.destroy()` |
| **AVSession** | `session.setAVMetadata()` |
| **AVSession** | `session.setAVPlaybackState()` |
| **AVSession** | `session.on('play' \| 'pause' \| 'playNext' \| 'playPrevious' \| 'seek')` |
| **AVSession** | `session.getController()` |
| **AVSessionController** | `controller.getAVPlaybackState()` |
| **AVSessionController** | `controller.getAVMetadata()` |
| **AVSessionController** | `controller.sendControlCommand()` |
| **AVSessionController** | `controller.on('playbackStateChange')` |
| **AVSessionController** | `controller.on('metadataChange')` |
| **avsession (types)** | `AVMetadata`, `AVPlaybackState`, `AVControlCommand`, `PlaybackState` |
| **AVPlayer** | `media.createAVPlayer()` |
| **AVPlayer** | `avPlayer.fdSrc` |
| **AVPlayer** | `avPlayer.prepare()` / `play()` / `pause()` / `seek()` / `reset()` / `release()` |
| **AVPlayer** | `avPlayer.on('stateChange')` / `on('timeUpdate')` |
| **resourceManager** | `getRawFd()` |

# Directory Structure

```
entry/src/main/
├── ets/
│   ├── entryability/
│   │   └── EntryAbility.ets              // UIAbility entry point
│   ├── pages/
│   │   └── Index.ets                     // Main watch UI (Now Playing screen)
│   ├── session/
│   │   └── MediaSessionManager.ets       // AVSession + AVSessionController + AVPlayer lifecycle
│   └── model/
│       └── MockTrackData.ets             // Playlist: 3 tracks with rawfile names
└── resources/
    └── base/
        └── element/
            ├── color.json                // All color definitions
            └── string.json              // All string definitions
    └── rawfile/
        ├── track_001.mp3               
        ├── track_002.mp3               
        └── track_003.mp3                
```

# Constraints and Restrictions

## Supported Devices

- Huawei Watch 5 (HarmonyOS API 20+)

# License

**How to Build Watch Media Player with Playback Control** is distributed under the terms of the MIT License.
See the [LICENSE](./LICENSE) for more information.
