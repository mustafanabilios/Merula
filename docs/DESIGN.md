# Design

Ink and ivory like the bird and its page, one amber for the beak, and colour that comes from the films. The mark and the name are in [BRAND.md](BRAND.md).

- **The film lights the room.** The top of Home takes its colour from what you were watching. No other decoration.
- **One beak.** Amber marks the next thing to do and how far you got. Nothing else is coloured.

## Tokens (`Design/Theme.swift`)

| | Light | Dark |
| --- | --- | --- |
| Background | `F7F1E5` | `0B0C10` |
| Secondary background | `EFE7D6` | `13151B` |
| Elevated | `FFFCF6` | `1C1E26` |
| Primary text | `121317` | `F7F1E5` |
| Secondary text | `5E594F` | `A6A7B0` |
| Beak, for filled shapes, with ink on top | `FFB200` | `FFB200` |
| Accent, for tinted text and icons | `8A5200` | `FFB200` |
| Success / Warning / Error | `2C7A4B` / `8F6400` / `B3362B` | `7CCB97` / `E9CB6A` / `F28B7D` |

Type is SF Pro in Apple's text styles, so everything follows Dynamic Type. Times use fixed-width digits.
Floating controls use Liquid Glass on iOS 26 and later, and a thin material on iOS 18.

## Movement (`Motion`)

| Name | Used for |
| --- | --- |
| `quick` 0.22 s | Feedback under the finger |
| `standard` 0.38 s | Panels, layout changes |
| `scene` 0.5 s | Entering and leaving the player |

With Reduce Motion, movement becomes a short fade. Nothing delays a touch.

## Map

```
Home ── resume, shelves, library overview
Library ── All, Movies, TV Shows, Videos, Audio, Recently Added, Favorites, Folders
Search
Settings (from Home) ── Barq, over everything
Player (over everything) ── panels: Subtitles, Audio, Speed, More
Music (over everything, or as the mini player)
```

iPad shows the library sections in a sidebar. The player opens its panels at the side on wide screens, so the film stays visible.

## The player's language

| Touch | Does |
| --- | --- |
| Tap anywhere else | Show or hide controls |
| Tap in the middle, where the play button sits | Play or pause at once, whether the buttons are visible or not |
| Double tap left, right | Back, forward |
| Drag sideways | Seek, with a preview. Short drags are precise, long ones cover ground |
| Drag up or down on the left, right | Brightness, volume |
| Hold | Double speed until released |
| Pinch | Fill the screen, or show the whole picture |

## iPhone Duo

Two layouts, chosen by size and not by device: compact on the outer display, regular on the inner one, where the app looks as it does on iPad. Tab bars and
toolbars are the system's own, so they move to the side by themselves; every button in them has a symbol for that reason.

The player reads the fold (`Design/Fold.swift`, iOS 27.1):

- **On a table**, half open, the film and its subtitles stand above the fold. Everything to touch lies flat below it and stays visible.
- **Held like a book**, the film keeps the whole display and only the play buttons move to the right half, out of the fold.

The music screen and the introduction use two equal halves, so the fold falls between them.

## Barq in Merula

Barq is black and white. Inside Merula it wears Merula's colours through `BarqLook`: ink and ivory, and amber for the lightning, for how far a
transfer is, and for the one filled button. On ivory the travelling picture is printed in ink, in the dark it is made of amber light. The poster of
the film from the library is what flies. After a film has arrived, the button to press is "Watch Now", not "OK".
