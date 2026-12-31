# What was tested

Everything here ran on GitHub's Macs, in the Simulator. **What only a real device can show is listed at the end**, as open work and not as a promise.

Run it again with the workflow [Build and test](../.github/workflows/build.yml), or a part of it with the [Workbench](../.github/workflows/bench.yml).

**Result for version 1.0 (2), 30 December 2026:**

| | System | Result |
| --- | --- | --- |
| 51 logic tests | macOS | passed |
| 34 tests that play real files | iOS 27.2 (Xcode 27.2) and iOS 26 (Xcode 26.6) | passed |
| 8 walks through the interface | iPad Pro 11-inch, iOS 27.2 | passed |
| 8 walks through the interface | iPhone Duo, outer display, iOS 27.2 | passed |
| 8 walks through the interface | iPhone 17, iOS 27.2 | 7 passed, the eighth in seven repeats. Now and then the test tool gets no answer within a minute; the call graphs of those moments show the tool itself at work on an overloaded machine, not the app |
| All poses: closed, open, half open upright and on a table | iPhone Duo, iOS 27.2, moved with Device Hub | every screen looked at, English and Arabic |
| App Store screens, opening scene, introduction | iPhone 17 on iOS 26, iPad Pro 13-inch on iOS 27.2 | looked at, English and Arabic |
| Version 1.0 (3), the eight new languages: home, library, player, music | iPhone 17, iPad Pro 13-inch, iPhone Duo (open, and half open on a table) | every screen looked at, no text cut off |
| Version 1.0 (3), the eight new languages: introduction and subtitle panel | iPhone 17 | looked at, no text cut off |
| The main thread during the first 25 seconds, 12 fresh starts | iPhone 17 and iPad Pro 13-inch | never blocked, 0 % processor time at rest |
| App Store build for real devices | Xcode 27.2 | 30 MB, accepted by App Store Connect without a complaint |

**What came with version 1.1, 31 December 2026.** The rest of the app was not walked through again.

| | System | Result |
| --- | --- | --- |
| 51 logic tests, 43 tests with real files (9 of them new: Barq, search through files) | macOS, iOS 26 | passed |
| Files from Merula to Merula, Barq to Merula, Merula to Barq, the receiver left and opened again in between | two Simulators, Barq 1.3 | 4 of 4 rounds each, byte for byte the same |
| A film from Merula to Barq's Android test program (Java, on the Mac) and files back | Simulator | identical, the link is off afterwards |
| A film from the library with two subtitles, from Merula to Barq | two Simulators | identical, the originals untouched, nothing copied |
| The page for browsers: film out, film in | Simulator and curl | identical, in the library, no port open afterwards |
| Settings, Barq, choosing films, sending from the library, one tap in the middle, search through files, What's New | iPhone 17, iPhone Duo and iPad Pro 11-inch, iOS 27.2 | passed and looked at |

Only two real devices can show how fast Barq is inside Merula, the direct link without a router, joining an Android phone, the camera, iCloud Drive as a
search folder, and a transfer that goes on in the background.

**iOS 18.6** (iPhone 16 Simulator, 29 December, before the new design): all eight walks passed, MKV and WebM with a moving picture included.

## Formats

Each file is played by the app itself: open, wait for a picture and a moving clock, pause, seek past the middle, check where it landed,
play on. The files are small and made for this purpose, 640×360 and 12 seconds. "Engine" says who ended up playing.

| File | Container | Video | Sound | Engine | Plays | Seeks | First picture |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `mp4-h264-aac.mp4` | MP4 | H.264 | AAC | System | yes | yes | 0.16 s |
| `mov-h264-alac.mov` | QuickTime | H.264 | ALAC | System | yes | yes | 0.86 s |
| `mov-prores-pcm.mov` | QuickTime | ProRes | PCM | Universal | yes | yes | 1.11 s |
| `mkv-h264-aac.mkv` | MKV | H.264 | AAC | Universal | yes | yes | 0.39 s |
| `mkv-hevc-ac3-subs.mkv` | MKV | HEVC | Dolby Digital | Universal | yes | yes | 0.35 s |
| `mkv-h264-dts.mkv` | MKV | H.264 | DTS | Universal | yes | yes | 0.69 s |
| `mkv-h264-truehd.mkv` | MKV | H.264 | Dolby TrueHD | Universal | yes | yes | 0.88 s |
| `mkv-av1-opus.mkv` | MKV | AV1 | Opus | Universal | yes | yes | 0.80 s |
| `webm-vp9-opus.webm` | WebM | VP9 | Opus | Universal | yes | yes | 0.89 s |
| `avi-mpeg4-mp3.avi` | AVI | MPEG-4 | MP3 | Universal | yes | yes | 0.43 s |
| `ts-mpeg2-mp2.ts` | MPEG-TS | MPEG-2 | MP2 | Universal | yes | yes | 1.35 s |
| `vob-mpeg2-ac3.vob` | MPEG | MPEG-2 | Dolby Digital | Universal | yes | yes | 0.68 s |
| `wmv-wmv2-wmav2.wmv` | WMV | WMV 8 | WMA | Universal | yes | yes | 1.19 s |
| `flv-flv1-mp3.flv` | FLV | Sorenson | MP3 | Universal | yes | yes | 0.85 s |
| `ogv-theora-vorbis.ogv` | Ogg | Theora | Vorbis | Universal | yes | yes | 0.53 s |
| `mp3.mp3` | MP3 | – | MP3 | System | yes | yes | 0.21 s |
| `flac.flac` | FLAC | – | FLAC | System | yes | yes | 0.58 s |
| `m4a-aac.m4a` | MP4 | – | AAC | System | yes | yes | 0.18 s |
| `m4a-alac.m4a` | MP4 | – | ALAC | System | yes | yes | 0.20 s |
| `wav.wav` | WAV | – | PCM | System | yes | yes | 0.13 s |
| `aiff.aiff` | AIFF | – | PCM | System | yes | yes | 0.13 s |
| `opus.opus` | Ogg | – | Opus | Universal | yes | yes | 0.17 s |
| `ogg-vorbis.ogg` | Ogg | – | Vorbis | Universal | yes | yes | 0.05 s |
| `mp4-av1-aac.mp4` | MP4 | AV1 | AAC | Universal | yes | – | 0.95 s |
| `mp4-h264-aac.mp4` | HTTP stream | – | – | System | yes | – | 0.35 s |
| `mkv-h264-aac.mkv` | HTTP stream | – | – | Universal | yes | – | 1.18 s |
| `hls/index.m3u8` | HTTP stream | – | – | System | yes | – | 1.35 s |

ProRes goes to the universal engine in the Simulator, which has no ProRes decoder. Which engine AV1 in MP4 gets depends on the
hardware: iPhones since the 15 Pro decode it themselves.

Times are from a slow virtual Mac without a graphics card. They are good for spotting something stuck, not for judging speed. The first
start of an interlaced-capable format takes longer, because the engine prepares its deinterlacer once.

## Jumping and unusual files

- Eight quick jumps in each of six files, with play pressed during and after the jump: every one goes on. This test found two real problems,
  now solved: a file that stood still after a jump is pushed on, and one whose reader broke during a jump is opened again at the same place.
- Starting half an hour into a film, a film without sound, slides with one picture a second, and sound at 8 kHz: all play on from there.
- MKV and WebM are also checked by looking: a screenshot has to show a picture that moves.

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
| Online subtitles | The main language is fetched by itself, and the second language helps out until it arrives. A sure match loads, an unsure one is offered, and a service that says "too many requests" is left alone. Against stand-in answers, not the real services |
| Library | Import, linked folders, moved and renamed files, duplicates, song details and covers, deleting an entry never deletes the file |

`Packages/SahraCore` has 51 more tests for the logic underneath: container detection, subtitle parsing (SRT, WebVTT, ASS, SSA, TTML),
encodings, file name reading, subtitle ranking, queue and gestures.

## Screens

A walk through the app keeps a picture of every screen: first visit, home, library, player with panels, music, settings,
in English and Arabic, light and dark, upright and on its side, and with large text.

## Not tested, or only on a real device

- **H.264 and HEVC inside MKV.** On a device the universal engine hands them to the hardware decoder through a different route than in the
  Simulator, where everything is decoded in software. This is the first thing to try on an iPhone.
- HDR and Dolby Vision, 4K, battery use and heat
- Picture in Picture, AirPlay, brightness and volume gestures, haptics, lock screen buttons, headphones, calls that interrupt
- Long films, very large files, external drives, SMB and iCloud Drive through the Files app
- OpenSubtitles, SubDL and TMDB with real keys
- The hinge of a real iPhone Duo
- VoiceOver by hand; only labels, order and hidden controls were checked
- Memory leaks with Instruments

## Known limits

- Below about two pictures a second, H.264 in an MKV can stay black in the Simulator, where the processor decodes it. Devices decode H.264 in
  hardware; not confirmed on one yet.
- Protected films (FairPlay and other DRM) are recognised and refused. That is intended.
- AetherEngine is written for Xcode 27. On Xcode 26 it needs compiler flags and one changed line, see `scripts/prepare_engine.sh`.
