# Behind the App Store pictures

Tools and raw screens, kept apart from the app. The scripts expect these folders at `/home/claude/work/`: `shots`, `blend`, `aso`, the contents of `motion` at `brand/motion`, and the scripts in `tools` directly in it.

Fonts, all under the SIL Open Font License, come from npm: `@fontsource/alexandria` in `brand/f`; `@fontsource/montserrat`, `noto-sans-jp`, `noto-sans-kr` and `noto-sans-sc` in `shots/nf`.

- `shots/finish.sh <iphone|ipad|duoin> <numbers> <languages> [folder]` composes the pictures from `shots/raw`. Order: iPhone and iPad `1,2,3,4,5,6`, iPhone Duo `1,7,2,3,4,5,6` with the folder `duo`. Its texts are in `words.js` (English and Arabic in `art.js`).
- `shots/creative.py head|search <languages>` composes the header and the search picture. `finsearch.sh` saves the search pictures.
- `shots/intake.py` takes new screens over from the Workbench's `capture-*` branches, which `tools/peek.sh <name>` fetches.
- `blend/scenes.py` and `headscene.py` are the 3D films (Python 3.13 with `bpy` 5.3).
- `aso/build.py` checks the store texts and writes them to `store/listing.json`.
- `tools/pageb.sh <branch> <check|fill|release|nominate>` runs the App Store page workflow and prints what it did. `keep.sh` asks again when GitHub has no Mac with Xcode 27 free.
