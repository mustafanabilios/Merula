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

## Barq

Mustafa's app for moving files between phones is a part of Merula. `Packages/BarqKit` holds two things in one module:

- `Vendor`: Barq's own code. **Never edit it.** `scripts/sync_barq.sh` writes it from the Barq repository and adapts it line by line; every change and its
  reason is in `scripts/barq/port.py`. When Barq changed something that Merula adapts, the script stops, names the line, and nothing here changes.
- `Host`: the bridge. `BarqHost` opens and closes it, turns films into links instead of copies, and hears about everything that arrives.

`Sahra/Barq` is Merula's side: which films travel and with which subtitles, the first page, the card in Settings. Barq's texts lie in Merula's string
catalogue with the comment "Barq", because its views look for them there; a sync replaces them. Nothing of Barq runs while it is closed.

Bringing in a newer Barq: `scripts/sync_barq.sh`, then the workflow [Barq in Merula](../.github/workflows/barq.yml), which sends real files between
Merula, Barq, Barq for Android's engine and a browser, in both directions.

## Search

`FileSearch` remembers folders that somebody handed over once. It lists the films in them by name and adds one to the library only when it is opened.
No app can see all of Files, so the search also leads to Apple's own browser.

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
