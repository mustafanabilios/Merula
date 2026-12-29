# What was tested

Everything here ran on GitHub's Macs: Xcode 26.6, iOS 26 Simulator, iPhone 17 and iPad Pro 11-inch. **Nothing has run on a real iPhone
or iPad yet.** What only a real device can show is listed at the end, as open work and not as a promise.

Run it again with the workflow [Build and test](../.github/workflows/build.yml).

## Formats

Each file is played by the app itself: open, wait for a picture and a moving clock, pause, seek past the middle, check where it landed,
play on. The files are small and made for this purpose, 640×360 and 12 seconds. "Engine" says who ended up playing.

<!-- MATRIX -->

ProRes goes to the universal engine in the Simulator, which has no ProRes decoder. Which engine AV1 in MP4 gets depends on the
hardware: iPhones since the 15 Pro decode it themselves.

Times are from a slow virtual Mac without a graphics card. They are good for spotting something stuck, not for judging speed. The first
start of an interlaced-capable format takes longer, because the engine prepares its deinterlacer once.

## Behaviour

| Area | Checked by a test that plays the real file |
| --- | --- |
| Falling back | The first engine refuses the file, the second one takes over at the same position, and the app remembers it |
| Resuming | Continues where it stopped, in both engines; the position survives the app being killed |
| Problems | A broken file, a missing file, a wrong file extension, a server that is not there: each one ends in its own message |
| Controls | 0.5× to 2×, single frames, repeat between two points, going back after the end, next title in the queue |
| Audio tracks | Switching between two languages while playing |
| Streams | MP4, MKV and HLS from a local server |
| Subtitles inside the film | SRT and ASS, PGS and VobSub pictures; the right language comes on by itself |
| Subtitles beside the film | Found by name in the same folder |
| Online subtitles | A sure match loads by itself, an unsure one is offered, and a service that says "too many requests" is left alone. Against stand-in answers, not the real services |
| Library | Import, linked folders, moved and renamed files, duplicates, song details and covers, deleting an entry never deletes the file |

`Packages/SahraCore` has 49 more tests for the logic underneath: container detection, subtitle parsing (SRT, WebVTT, ASS, SSA, TTML),
encodings, file name reading, subtitle ranking, queue and gestures.

## Screens

A walk through the app on both devices keeps a picture of every screen: first visit, home, library, player with panels, music, settings,
in English and Arabic, light and dark, upright and on its side, and with large text.

## Not tested, or only on a real device

- Hardware decoding, HDR and Dolby Vision, 4K, battery use and heat
- Picture in Picture, AirPlay, brightness and volume gestures, haptics, lock screen buttons, headphones, calls that interrupt
- Long films, very large files, external drives, SMB and iCloud Drive through the Files app
- OpenSubtitles, SubDL and TMDB with real keys
- VoiceOver by hand; only labels, order and hidden controls were checked
- Memory leaks with Instruments
- Installing over TestFlight

## Known limits

- Protected films (FairPlay and other DRM) are recognised and refused. That is intended.
- AetherEngine is written for Xcode 27. On Xcode 26 it needs compiler flags and one changed line, see `scripts/prepare_engine.sh`.
