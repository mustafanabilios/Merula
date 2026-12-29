# Technical decisions

Researched on 29 December 2026.

## Playback engines

| Candidate | State | Licence | Verdict |
| --- | --- | --- | --- |
| AVFoundation | Part of iOS | – | **Used** for everything Apple decodes |
| AetherEngine 7.87.0 | Released 26 December 2026, new releases every few days | LGPL 3.0 plus an explicit App Store exception. FFmpeg arrives as separate LGPL 2.1 dynamic frameworks | **Used** for everything else |
| VLCKit 4.0.0-b1 | First beta after two years of alphas | LGPL 2.1 | Runner-up. Behind the same protocol it could be added later |
| MPVKit 1.1.1 | Its own readme says it is for learning and points to AetherEngine | LGPL 3.0 | Not used |
| edde746/mpv-build | Active | **GPL 3.0** | Ruled out for a closed-source app |
| KSPlayer | | **GPL 3.0**, or a paid licence | Ruled out for a closed-source app |
| FFmpegKitNext 9.0.2 | The maintained successor of FFmpegKit | LGPL, source only | Not needed: it runs FFmpeg commands, it is not a player |

**Why AetherEngine.** FFmpeg reads the file, VideoToolbox decodes it in hardware, and Apple's own pipeline shows it. MKV files keep
HDR, Picture in Picture and AirPlay, which its own comparison says VLC and mpv builds give up. Formats Apple has no decoder for (VP9, DTS, WMV,
MPEG-2) go to software decoders.

**The risk.** It is young, moves fast and has one main author. Three things limit that risk: the version is pinned exactly, the app only
talks to it through `PlaybackEngine`, and `UniversalEngine.swift` is the only playback file that knows it exists.

## What the licences ask of us

1. FFmpeg stays in its own dynamic frameworks inside the app. Xcode does this by default. Do not merge them into the binary.
2. The notices in *Settings › About › Acknowledgements* stay, with the link to the exact engine version. Update them when the version changes.
3. Changes to AetherEngine itself, if there ever are any, have to be published under the LGPL.

This is a reading of the licence texts, not legal advice. Dolby and DTS decoding can also touch patents, which is a question for a
lawyer before a large commercial launch.

## Choosing an engine

The extension is never trusted. `ContainerSniffer` reads the first bytes, and AVFoundation is asked whether **this device** can decode
each track. If it can decode all of them, it plays. Otherwise the universal engine does. When the chosen engine fails, the other one
takes over from the same second, and the one that worked is remembered for next time.

## Everything else

- **No other dependencies.** ZIP reading, subtitle parsing and networking are small and written here.
- **SwiftData** for the library, `UserDefaults` for settings, Keychain for keys.
- **Files are not copied.** The library keeps security-scoped bookmarks. Only files that other apps hand over as copies move into
  Merula's folder, because iOS has already copied them.
