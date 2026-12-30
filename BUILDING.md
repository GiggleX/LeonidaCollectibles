# Building Leonida Collectibles

This page explains how to build, test and release the mod. For its internals and the limits set by VISE, see [Technical notes](docs/technical-notes.md). For contributions, see [CONTRIBUTING.md](CONTRIBUTING.md).

- [Requirements](#requirements)
- [Building the package](#building-the-package)
- [Testing](#testing)
- [Source files](#source-files)
- [Generated data](#generated-data)
- [Publishing a release](#publishing-a-release)
- [Licence](#licence)

## Requirements

- Python 3. No additional packages are needed.
- For the Linux extractor: Linux or WSL with g++ 13 or newer.
- For changes to the menu: [CompletionistVI](https://github.com/bigFloofster/CompletionistVI) 1.6.0, commit `727b557`.

The mod is developed on Windows. GitHub Actions runs the tests and builds the package on Linux. Run all commands in the root folder of the repository.

## Building the package

The repository contains the generated scripts, so the package can be built directly:

```sh
python -X utf8 -I tools/translations.py build
bash installer/linux/build.sh
python -X utf8 -I tools/build_package.py
```

1. `translations.py build` checks the texts in `translations/` and makes the language files from them.
2. `build.sh` builds `installer/linux/extract`, the program `install-linux.sh` uses. It is not in the repository, because its bytes depend on the version of the C library.
3. `build_package.py` makes the package. It stops if `extract` is missing.

The result is `dist/LeonidaCollectibles` and `dist/LeonidaCollectibles.zip`. It stops if the package contains a picture from the game.

After changing the version or one of the scripts in `tools` that modify CompletionistVI, run this first:

```sh
python -X utf8 -I tools/build_mod.py <CompletionistVI folder>
```

`build_mod.py` applies this project's changes to CompletionistVI and writes `scripts/leonidacollectibles.luau`, the pins, the box, the art and the icons. It stops if a place it has to change does not exist exactly once, so another version of CompletionistVI needs new changes. It also writes the version into the mod. The version is only maintained in `version.txt`.

Near its end, `build_mod.py` calls these scripts in this order: `crowded.py`, `languages.py`, `no_old_menu.py`, `menu_map.py`, `fishing.py`, `four_lists.py`, `memory.py` (with `memory.patch`), `own_layer.py`, `words.py` and `first_start.py`. `bake_entries.py` always runs last. After any change to a list, a code, a place or a note, run it again, or the mod keeps the old entries. `bake_entries.py --check` tells if the files are old.

The package also contains the add-on, `addon/leonida_collectibles_addon.asi`. The repository holds the built file, and `build_package.py` stops if it is missing. To build it from its C++ source, see [addon/README.md](addon/README.md) and run:

```sh
sh addon/build.sh <VISE 1.1.0 source folder>
```

On Ubuntu 24.04, this creates exactly the same file as the one in the repository. GitHub Actions checks that.

## Testing

Check the syntax and names, then run the tests. They do not need the game.

```sh
python -X utf8 -I tests/luaucheck.py scripts/*.luau scripts/lib/*.luau
python -X utf8 -I tests/test_hover.py
```

Run every other `tests/test_*.py` the same way. `minilua.py` is the small Lua interpreter used by the tests.

The wide menu has two further options:

- `tests/test_wide.py --test <name>` runs a single test.
- `tests/test_wide.py <folder> <folder of the pictures>` writes the menu as web pages, so that you can view it without the game. `tests/test_mapcard.py` does the same for the map cards.

Before a build goes into a game, it also has to pass VISE's own test runner (`vise-mod-test`, from VISE's releases) with a new save, a full one and one with marked entries: all pages, a card of every list, the map open for long and a minute of play. The [performance budgets](docs/technical-notes.md#limits-and-performance-budgets) are checked there: the memory with VISE's own numbers, the work per tick by wasting 40,000 steps at the start of each tick, and the start by wasting 60,000 in each of its stages, with every language and every entry marked. The test files are not part of this source.

## Source files

The files that came with version 1.4 are described in [Technical notes](docs/technical-notes.md#components-added-in-14). The older ones in `scripts/lib` are `leonidacollectibles_clothes`, `_pack`, `_colours`, `_free`, `_hover`, `_missables`, `_missed`, `_notice`, `_pages`, `_saves`, `_sets`, `_missions`, `_mission_text`, `_whole`, `_wide`, `_extras`, `_groups`, `_folds`, `_neutral`, `_vehicles`, `_teleport`, `_counts`, `_near`, `_binds`, `_mapcard`, `_mapview`, `_texts`, `_jobs`, `_buttons`, `_autos`, `_box`, `_check`, `_details`, `_layer`, `_listen`, `_lines`, `_look`, `_mouse`, `_options`, `_search`, `_session` and `_world`, and in `scripts` the small script `leonidacollectibles_map.luau`. Our changes to CompletionistVI's own files are in `tools/build_mod.py`, `tools/more_pages.py`, `tools/wide_menu.py`, `tools/shortcuts.py` and the other `tools/*.py` that `build_mod.py` calls (the last ones are `after_25.py`, `after_26.py`, `pack.py`, `pads.py`, `layer.py` and `options.py`; `late.py` changes the files taken over from CompletionistVI): change them there, not in `leonidacollectibles.luau`. The files `_data`, `_extra`, `_activities`, `_animals`, `_codes`, `_lists`, `_marks`, `_more` and `_places` stay in the source, but are not in the package: `bake_entries.py` reads them. `scripts/completionist.luau` and `scripts/completionist_map.luau` are small files that only exist for updates from 1.2.2 and older, whose `update.bat` expects these names. `tools/more_icons.py` draws the icons of the stores, the buttons and the kinds of clothing. `tools/fewer_locals.py` keeps the number of local names down: Luau allows 200 local names at the top of a file, so it moves some of them into the table `parts`.

## Generated data

The results of these scripts are already in `scripts/lib`. Run a script again only if its data should change, and run `build_mod.py` afterwards.

| Script | Makes | Needs |
|---|---|---|
| `build_codes.py` | `_codes` | CompletionistVI, Save Garage (4) with its `ui/map/places.json` (from GTAVIMap by jeanropke), the hoops' places from `read_places.py` |
| `build_marks.py` | `_marks` | Leonida-Map-Tracker (1), `gangs.py` of Save Garage (4) |
| `build_cards.py` | `_cards1`, `_cards2`, `_places` | CompletionistVI, `locations.json` of Open GTA 6 Map (2) |
| `build_added.py` | `_added`, `_cards3` | CompletionistVI, `locations.json` of Open GTA 6 Map (2), `tools/added_names.tsv`, `standout_rows.tsv`, `standout_sets.tsv`, `standout_order.tsv` and `standout_models.tsv` (here) |
| `read_places.py` | a JSON file for `build_codes.py` | your own copy of the game, VISE (3) |
| `read_presets.py` | `tools/standout_named.tsv` | a table of the vehicle configurations in your own copy of the game, Save Garage (4) |
| `read_sets.py` | `tools/standout_sets.tsv`, `tools/standout_order.tsv` | your own copy of the game, VISE (3), CompletionistVI, Open GTA 6 Map (2) |
| `read_models.py` | `tools/standout_models.tsv` | your own copy of the game, CompletionistVI |
| `check_order.py` | nothing: tries the order rule of `build_added.py` on vehicles whose names are known | CompletionistVI |
| `build_story.py` | `_story` | VISE (3), Save Garage (4), `tools/side_titles.txt` (here) |
| `build_proof.py` | `_proof`: marks that are only used while they add up to the game's total | `tools/races.tsv`, `tools/challenges.tsv` and the lists built before (here) |
| `build_linked.py` | `_linked` | `tools/linked.tsv` (here) |
| `build_tasks.py` | `_tasks` | the engine folder of Save Garage (4) |
| `build_stats.py` | `_stats` | your own copy of the game, the engine folder of Save Garage (4), `tools/standout_base.tsv` (here) |
| `build_about.py` | `_kinds`, `installer/texts.txt` (which text belongs to which vehicle, not the texts) | your own copy of the game, the engine folder of Save Garage (4) |
| `build_needs.py` | `_needs` (what each gang operation and bank needs; the list is in the script itself) | nothing else |
| `build_gamepics.py` | `_pictures`, `installer/pictures.txt` | `tools/picture_keys.tsv` (here) |
| `build_stores.py` | `_stores`, `_stores_names` | the engine folder of Save Garage (4) and data read from the game (5) |
| `build_unique.py` | `_unique`: parts that no shop sells | `tools/unique_cars.tsv`, `unique_weapons.tsv`, `better_parts.tsv`, `better_weapon_parts.tsv` (here) |
| `build_ratings.py` | `_ratings` | two tables of ratings that are not in the source. Only values marked as exact go in; `tbd`, `about` or `read` says what happens to the others |
| `build_labels.py` | `_labels`, `installer/names.txt` | the tables in `tools/labels/` (here): hashes, ids and places in files, none of the game's texts |
| `better_english.py` | corrected wording of clues from Open GTA 6 Map. `build_cards.py` uses it; run alone, it changes the finished files and the translations with them | `tools/better_english.tsv` (here) |
| `build_sold.py` | `_sold` | a table of the game's gun shop stock lists: which shop sells which standard weapon |

Sources:

1. https://github.com/dimouch-design/Leonida-Map-Tracker, commit 8200020
2. https://github.com/fbritoferreira/gta6, CC BY 4.0
3. https://github.com/letilav0/VISE, version 1.1.0
4. https://github.com/NotHGM/save-garage, GPL-3.0 with additional terms
5. Not here, because it is a copy of the game's own data: five JSON files with the stock lists of the stores, read from the running game (version 1.0.2.1) and its store files. What we made from them is in `leonidacollectibles_stores.luau`, as readable text, and can be changed there.

`build_stats.py` only covers the ordinary vehicles. The ratings of weapons, weapon variants and standout vehicles are in `_ratings`.

### Translations

The texts are kept in `translations/`, one folder for each language. Do not edit the `_lang_` files in `scripts/lib` by hand.

| Command | Purpose |
|---|---|
| `tools/translations.py update` | After texts of the mod changed: adds new texts to every language and marks outdated translations |
| `tools/translations.py check` | Lists mistakes and changes nothing |
| `tools/translations.py build` | Makes the language files. Run it before the tests and the package. |
| `tools/translations.py new <code>` | Starts a language. It also needs one row in `leonidacollectibles_langs.luau`. |

`tools/texts.py` collects the English texts for this. Languages in `tools/not_released.txt` stay out of the package. [Translating Leonida Collectibles](translations/README.md) is the guide for translators.

### Linux extractor

`installer/linux/extract.cpp` does on Linux what `pictures.cs`, `texts.cs` and `names.cs` in `installer` do on Windows. A change to one of these three files needs the same change in `extract.cpp`. `make_tables.py` takes the large tables from `pictures.cs` when the program is built.

The other files in `scripts/lib` come from CompletionistVI. The scripts named at the top of those files are its author's.

`convert_pics.ps1` converted the WebP pictures of an early version to JPEG. The package no longer uses it.

## Publishing a release

1. Put the new version in `version.txt`, for example `1.0.1`, and run `build_mod.py` so that the menu shows it. In `CHANGELOG.md`, put the changes under a heading with that version, `## 1.0.1`.
2. Push that to `main` and wait until the build passes.
3. Mark that commit with the tag `v1.0.1`, and push the tag. Or publish a release with that new tag on the website, without notes or files.

GitHub then makes the language files, runs the tests, builds the add-on and the Linux extractor, makes the zip and publishes it with those notes (`.github/workflows/release.yml`). It stops if a test fails, if the tag is not the version in `version.txt` and in `CHANGELOG.md`, or if the tag is not on `main`.

## Licence

GPL-3.0, see `LICENSE.txt`, `CREDITS.md` and `licenses`. Based on Save Garage by NotHGM (https://github.com/NotHGM/save-garage). This is a modified version, not the official one.
