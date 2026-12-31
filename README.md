<img src="site/assets/icon.png" width="96" align="right" alt="The Merula icon: a blackbird whose beak is a play button">

# Merula · ميرولا

A video and music player for iPhone, iPhone Duo and iPad. Open a film, press play, and the subtitles are already there.

- iOS and iPadOS 18 or later, Swift 6, SwiftUI
- Plays MP4, MOV, MKV, WebM, AVI, WMV, FLV, MPEG, TS, VOB, OGV, HLS and more
- Ten languages: English, Arabic (right to left throughout), German, French, Spanish, Portuguese, Japanese, Korean, Chinese and Russian. The texts are in `Sahra/Resources`, and `scripts/strings.py` adds and checks them
- No account, no ads, no tracking

Website: <https://mnapp.pages.dev/merula> · The project started under the working title Sahra, and folders, targets and the bundle ID still carry it.

## Build

Open `Sahra.xcodeproj` in Xcode 27.1 or later and run. Xcode 26.6 works too, but then an open iPhone Duo shows the app at the size of a
small phone, because Apple gives the whole display only to apps built with the iOS 27.1 SDK. Packages resolve on their own. On Xcode 26 the universal engine needs a few
extra compiler flags, because it was written for Xcode 27; they are in [`scripts/archive.sh`](scripts/archive.sh).

There is no Mac needed. All of these start by hand, under Actions:

| Workflow | Does |
| --- | --- |
| [Build and test](.github/workflows/build.yml) | Everything once: tests on real media files in the Simulator, screenshots, the App Store build unsigned |
| [TestFlight](.github/workflows/testflight.yml) | Signs the app and sends it to TestFlight |
| [Barq in Merula](.github/workflows/barq.yml) | Sends real files between Merula, Barq, Android and a browser. After every sync |
| [App Store page](.github/workflows/store.yml) | Fills the draft of the App Store page from the folder `store`: texts, pictures, categories, age rating, review notes, build. Never submits |
| [Site](.github/workflows/site.yml) | Puts the folder `site` online |
| [Workbench](.github/workflows/bench.yml) | Holds a Mac for quick rounds. Results land on branches called `capture-…` |

### Sending it to TestFlight

1. Add these repository secrets, with the same values as for any other app of the same team: `DIST_P12_B64`, `P12_PASSWORD`,
   `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_PRIVATE_KEY`.
2. Run the TestFlight workflow once. It registers `com.mustafanabil.sahra`, then stops and asks for the app record.
3. In App Store Connect choose Apps, +, New App and pick that bundle ID. Apple lets only a person do this step.
4. Run the workflow again. The team is `6725Y7P8X6` unless a repository variable `TEAM_ID` says otherwise.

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
| `Packages/BarqKit`, `Sahra/Barq` | Barq, the app for sending films from phone to phone, as a part of Merula. `scripts/sync_barq.sh` brings in the newest one |
| `Sahra/Screens` | Home, Library, Player, Music, Settings |
| `store` | Everything on the App Store page |
| `site` | Signposts from the first website to <https://mnapp.pages.dev/merula>, and pictures for the nomination |
| `docs` | [Brand](docs/BRAND.md) · [Decisions](docs/DECISIONS.md) · [Architecture](docs/ARCHITECTURE.md) · [Design](docs/DESIGN.md) · [What was tested](docs/TESTING.md) · [The ten-day routine](docs/ROUTINE.md) |
