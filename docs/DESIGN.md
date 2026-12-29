# Design

*Sahra* is an evening spent together. The app is a dark room with two lights in it: the film, and one lamp.

- **The film lights the room.** The top of Home takes its colour from what you were watching. No other decoration.
- **One lamp.** A single warm accent marks the next thing to do and how far you got. Nothing else is coloured.
- **The mark** is a crescent holding a play triangle.

## Tokens (`Design/Theme.swift`)

| | Light | Dark |
| --- | --- | --- |
| Background | `F3F3F1` | `0D0F13` |
| Secondary background | `E9E9E6` | `14171D` |
| Elevated | `FFFFFF` | `1C2028` |
| Primary text | `16181D` | `F1EFEA` |
| Secondary text | `5D616B` | `A0A4AE` |
| Accent | `9A5A06` | `F6B663` |
| Progress | `B86E0C` | `F6B663` |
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
Settings (from Home)
Player (over everything) ── panels: Subtitles, Audio, Speed, More
Music (over everything, or as the mini player)
```

iPad shows the library sections in a sidebar. The player opens its panels at the side on wide screens, so the film stays visible.

## The player's language

| Touch | Does |
| --- | --- |
| Tap | Show or hide controls |
| Double tap left, centre, right | Back, play or pause, forward |
| Drag sideways | Seek, with a preview. Short drags are precise, long ones cover ground |
| Drag up or down on the left, right | Brightness, volume |
| Hold | Double speed until released |
| Pinch | Fill the screen, or show the whole picture |
