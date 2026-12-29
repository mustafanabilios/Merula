# Architecture

```
Screens (SwiftUI)
   │  read state, call methods
   ▼
PlaybackCenter ─── PlaybackClock        one title at a time, one source of truth
   │        └───── SubtitleController ── SubtitleService ── OpenSubtitles, SubDL
   │                                    └ SubtitleParser, CaptionTimeline (SahraCore)
   ▼
PlaybackEngine (protocol)
   ├── AppleEngine       AVPlayer
   └── UniversalEngine   AetherEngine: FFmpeg + VideoToolbox

LibraryStore ─── MediaInspector, ArtworkStore, FileLocator, ArtworkFinder
   └── SwiftData: MediaItem, LinkedFolder
```

## Rules

- **Engines report signals, not states.** `EngineSignals.phase` turns them into one `PlayerPhase`, so both engines mean the same thing
  by "playing".
- **Time is separate.** `PlaybackClock` changes four times a second. Only views that show time read it.
- **Captions are checked 20 times a second,** but views hear about it only when a line appears or goes.
- **One look for all captions.** Tracks inside the video, files and online subtitles are drawn by the same view, in both engines.
- **The main thread shows, it does not work.** Reading files, probing, hashing, thumbnails and parsing are `@concurrent`.
- **Positions are saved** every five seconds, on pause, after a jump, when the app leaves the screen, and on close.

## Adding things

- *An engine:* implement `PlaybackEngine`, add a case to `EngineKind`, and return it from `PlaybackCenter.makeEngine`.
- *A subtitle service:* implement `SubtitleProvider` and add it to the list in `SubtitleService`.
