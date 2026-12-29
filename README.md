# Sahra · سهرة

A video and music player for iPhone and iPad. Open a film, press play, and the subtitles are already there.

- iOS and iPadOS 18 or later, Swift 6, SwiftUI
- Plays MP4, MOV, MKV, WebM, AVI, WMV, FLV, MPEG, TS, VOB, OGV, HLS and more
- Arabic and English, right-to-left throughout
- No account, no ads, no tracking

## Build

Open `Sahra.xcodeproj` in Xcode 27 and run. Packages resolve on their own.

There is no Mac needed: every push to `main` is built, tested on real media files in the Simulator and photographed by
[`build.yml`](.github/workflows/build.yml). Logs and screenshots land on the `capture` branch.

## Online services

Nothing online is needed to play. Three optional keys turn on extras. **Never write a key in the source.** Add them as GitHub
secrets, or put them in `Config/Secrets.xcconfig`, which git ignores.

| Key | Turns on | Where to get it |
| --- | --- | --- |
| `OPENSUBTITLES_API_KEY` | Subtitle search, with file matching | opensubtitles.com, under API consumers |
| `SUBDL_API_KEY` | Subtitle search, strong in Arabic | subdl.com, API panel |
| `TMDB_ACCESS_TOKEN` | Film and series pictures | themoviedb.org. Commercial use needs their agreement |

People can also enter their own subtitle keys in Settings; those stay in the Keychain.

## Where things are

| Folder | Holds |
| --- | --- |
| `Packages/SahraCore` | Pure logic: format detection, engine choice, file name reading, subtitle parsing and matching, queue, gestures |
| `Sahra/Playback` | The two engines behind one protocol, and `PlaybackCenter`, which runs playback |
| `Sahra/Subtitles` | Automatic choice, online providers |
| `Sahra/Library` | Import, folders, inspection, artwork |
| `Sahra/Screens` | Home, Library, Player, Music, Settings |
| `docs` | [Decisions](docs/DECISIONS.md) · [Architecture](docs/ARCHITECTURE.md) · [Design](docs/DESIGN.md) · [What was tested](docs/TESTING.md) |
