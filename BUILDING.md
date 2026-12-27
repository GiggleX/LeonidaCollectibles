# Building Leonida Collectibles

Everything needed to make the package, with Python 3 on Windows. No Python packages are needed. Run the commands in this folder.

```
python -X utf8 -I tools/build_mod.py <CompletionistVI folder>
python -X utf8 -I tools/build_package.py
```

The first one takes CompletionistVI 1.6.0 (https://github.com/bigFloofster/CompletionistVI, commit 727b557) and puts our changes in: `scripts/completionist.luau`, the pins, the box, the art and the icons. It stops if a place to change is not there exactly once, so another version of CompletionistVI needs new changes. It also writes the mod's version, which is only kept in `version.txt`. The second one makes `dist/LeonidaCollectibles` and its zip.

## Written by hand

In `scripts/lib`: `completionist_clothes`, `_colours`, `_free`, `_hover`, `_missables`, `_missed`, `_notice`, `_pages`, `_saves` and `_sets`. Our changes to CompletionistVI's own files are in `tools/build_mod.py`: change them there, not in `completionist.luau`. `tools/more_icons.py` draws the icons of the stores.

## Made by a script

The results are all in `scripts/lib`, so these only have to run again when something in them should change. Run `build_mod.py` after them.

| Script | Makes | Needs |
|---|---|---|
| `build_codes.py` | `_codes` | CompletionistVI, Save Garage (4) with its `ui/map/places.json` (from GTAVIMap by jeanropke), the hoops' places from `read_places.py` |
| `build_marks.py` | `_marks` | Leonida-Map-Tracker (1), `gangs.py` of Save Garage (4) |
| `build_cards.py` | `_cards1`, `_cards2`, `_places` | CompletionistVI, `locations.json` of Open GTA 6 Map (2) |
| `build_added.py` | `_added`, `_cards3` | CompletionistVI, `locations.json` of Open GTA 6 Map (2), `tools/added_names.tsv`, `standout_rows.tsv` and `standout_sets.tsv` (here) |
| `read_places.py` | a JSON file for `build_codes.py` | your own copy of the game, VISE (3) |
| `read_sets.py` | `tools/standout_sets.tsv` | your own copy of the game, VISE (3), CompletionistVI, Open GTA 6 Map (2) |
| `build_story.py` | `_story` | VISE (3), Save Garage (4), `tools/side_titles.txt` (here) |
| `build_gamepics.py` | `_pictures`, `installer/pictures.txt` | `tools/picture_keys.tsv` (here) |
| `build_stores.py` | `_stores`, `_stores_names` | the engine folder of Save Garage (4) and data read from the game (5) |

`convert_pics.ps1` turned WebP pictures of an early version into JPEG. The package does not use it any more.

1. https://github.com/dimouch-design/Leonida-Map-Tracker, commit 8200020
2. https://github.com/fbritoferreira/gta6, CC BY 4.0
3. https://github.com/letilav0/VISE, version 1.1.0
4. https://github.com/NotHGM/save-garage, GPL-3.0 with additional terms
5. Not here, because it is a copy of the game's own data: five JSON files with the stock lists of the stores, read from the running game (version 1.0.2.1) and its store files. What we made from them is in `completionist_stores.luau`, as readable text, and can be changed there.

The other files in `scripts/lib` come from CompletionistVI, and the scripts named at their top are its author's.

## Flamingos and standout vehicles without a code

No free source says which of the game's codes belongs to which flamingo, or to 78 of the standout vehicles. When the game counts one more flamingo, the mod ticks the closest one. For the vehicles it knows the set of each code (`completionist_sets.luau`), so it takes the closest of that set, and all of a set once all its codes are counted. What was found before the mod was installed can't be told this way, and is ticked by hand.

If you know codes, put them in `scripts/lib/completionist_own.luau` next to the mod: `return { codes = { ["spot"] = 0x... }, keys = { ["spot"] = { 0x... } } }`. That file is yours: the package never has one, and an update leaves it.

## Tests

Without the game: `python -X utf8 -I tests/test_hover.py`, and the same for every other `tests/test_*.py`. `python -X utf8 -I tests/luaucheck.py scripts/completionist.luau scripts/lib/*.luau` checks syntax and names. `minilua.py` is the small Lua interpreter that the tests use.

## Making a release

1. Put the new version in `version.txt`, for example `1.0.1`, and run `build_mod.py` so that the menu shows it. In `CHANGELOG.md`, put the changes under a heading with that version, `## 1.0.1`.
2. Push that to `main` and wait until the build passes.
3. Mark that commit with the tag `v1.0.1`, and push the tag. Or publish a release with that new tag on the website, without notes or files.

GitHub then runs the tests, makes the zip and publishes it with those notes (`.github/workflows/release.yml`). It stops if a test fails, if the tag is not the version in `version.txt` and in `CHANGELOG.md`, or if the tag is not on `main`.

## Licence

GPL-3.0, see `LICENSE.txt`, `CREDITS.md` and `licenses`. Based on Save Garage by NotHGM (https://github.com/NotHGM/save-garage). This is a modified version, not the official one.
