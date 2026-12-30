# Brand

**Merula** is the Latin name of the blackbird, in Arabic ميرولا. It sings at dusk, when films begin, and its yellow beak is a play button.

| | |
| --- | --- |
| Mark | A bird's head that looks to the right in every language. The beak is a play triangle in two tones, and it opens when the bird sings |
| Name | Written small: `merula`, ميرولا. Drawn from Alexandria Bold (SIL Open Font License), stored as outlines in `Wordmark.swift` |
| Ink | `#121317`. Bird, text by day, background of the night `#0B0C10` |
| Ivory | `#F7F1E5`. Background by day, text by night |
| Beak | `#FFB200`, light `#FFC02A`, shade `#F09A00`. Only filled shapes: the one thing to do next, and progress |
| Amber as text on ivory | `#8A5200`, because the beak's own colour would be too pale to read (5.7 : 1) |

The bird is drawn in units of its own head: a circle of radius 1, the eye at (0.094, −0.277) with radius 0.22, the beak from 0.648 to 1.648 and
0.5 high to each side, with corners of 0.12. `Sahra/Design/Merula.swift` draws it in the app and `site/assets/bird.js` on the web, with the same numbers.

**Voice.** Short, warm, a little dry. The bird may be funny; error messages and privacy are not.

**Opening scene.** A play button is pressed and turns into a beak, the bird wakes up and sings its name, and the camera goes through its eye into the
app: 2.35 seconds the first time, 1.5 after that. The library loads behind it, a tap skips it, a file from another app never waits for it, and with Reduce
Motion it is a still picture for less than a second.

**First Song**, the short film inside the app, the films on the App Store pictures and their names are our own work. No picture of a real film is used anywhere.

## App Store header and search picture

- **Header** (`store/creative/header.png`, 3840 × 1646): one idea. The bird is a projector; where its light falls, the night turns into a film. No words, so one picture serves every language.
- **Search results** (`store/creative/<language>/search.jpg`, 3840 × 2560): what the app does, at a glance. A real screen, one short line in the reader's language, and the bird that sings it.
- Everything that matters stays inside Apple's safe area: 1646 × 661 in the middle of the header, 2168 × 1030 in the middle of the search picture.
