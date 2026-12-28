# Building Leonida Collectibles

Everything needed to make the package, with Python 3 on Windows. No Python packages are needed. Run the commands in this folder.

```
python -X utf8 -I tools/build_mod.py <CompletionistVI folder>
python -X utf8 -I tools/build_package.py
```

The first one takes CompletionistVI 1.6.0 (https://github.com/bigFloofster/CompletionistVI, commit 727b557) and puts our changes in: `scripts/completionist.luau`, the pins, the box, the art and the icons. It stops if a place to change is not there exactly once, so another version of CompletionistVI needs new changes. It also writes the mod's version, which is only kept in `version.txt`. The second one makes `dist/LeonidaCollectibles` and its zip.

## Written by hand

In `scripts/lib`: `completionist_clothes`, `_colours`, `_free`, `_hover`, `_missables`, `_missed`, `_notice`, `_pages`, `_saves`, `_sets`, `_missions`, `_mission_text`, `_whole`, `_wide`, `_extras`, `_groups`, `_folds`, `_neutral`, `_vehicles`, `_teleport`, `_counts`, `_near`, `_binds`, `_mapcard`, `_mapview`, `_texts`, `_jobs`, `_buttons`, `_autos`, `_box`, `_check`, `_details`, `_listen`, `_lines`, `_look`, `_mouse`, `_search`, `_session` and `_world`, and in `scripts` the small script `completionist_map.luau`. Our changes to CompletionistVI's own files are in `tools/build_mod.py`, `tools/more_pages.py`, `tools/wide_menu.py`, `tools/shortcuts.py` and the other `tools/*.py` that `build_mod.py` calls (the last ones are `after_25.py` and `after_26.py`; `late.py` changes the files taken over from CompletionistVI): change them there, not in `completionist.luau`. `tools/more_icons.py` draws the icons of the stores, the buttons and the kinds of clothing. `tools/fewer_locals.py` runs last: Luau allows 200 local names at the top of a file, so it moves some of them into the table `parts`.

## Made by a script

The results are all in `scripts/lib`, so these only have to run again when something in them should change. Run `build_mod.py` after them.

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
| `build_sold.py` | `_sold` | a table of the game's gun shop stock lists: which shop sells which standard weapon |

`tools/new_words.tsv` has the translations of the texts that came with 1.1 and 1.2. `tests/test_wide.py --test <name>` runs one test of the wide menu, and `tests/test_wide.py <folder> <folder of the pictures>` writes the wide menu as web pages, and `tests/test_mapcard.py` with the same two folders the cards of the map, to look at it without the game.

`convert_pics.ps1` turned WebP pictures of an early version into JPEG. The package does not use it any more.

1. https://github.com/dimouch-design/Leonida-Map-Tracker, commit 8200020
2. https://github.com/fbritoferreira/gta6, CC BY 4.0
3. https://github.com/letilav0/VISE, version 1.1.0
4. https://github.com/NotHGM/save-garage, GPL-3.0 with additional terms
5. Not here, because it is a copy of the game's own data: five JSON files with the stock lists of the stores, read from the running game (version 1.0.2.1) and its store files. What we made from them is in `completionist_stores.luau`, as readable text, and can be changed there.

The other files in `scripts/lib` come from CompletionistVI, and the scripts named at their top are its author's.

## Added with 1.2

- `tools/keys.py`, `completionist_listen.luau`, `installer/completionist_keys.luau`: keybinds by pressing a key, and the file for them. `install.ps1` copies that file only when there is none.
- `tools/manual.py`: Manual Ticks. `parts.SURE` names the lists whose ticks were compared with the game's own count or name by name; only their entries, and the certain missables, are locked. A new list goes in there only after such a check.
- `completionist_missables.luau`: the entries; its header explains every field (`doubt`, `worn`, `wait`, `link`, `post`, `part` are new). `completionist_autos.luau`: what the game records about them. `likely = true` ticks with a warning; a tick the player takes back is kept as `not-<id>` among the ticks of that save.
- `completionist_check.luau`: compares ticks made by hand with the game while Manual Ticks is off. It asks only where the game answers for the very entry, needs two answers in a row, leaves a list alone when the game confirms none of it, and keeps a copy of the ticks before the first one goes. `tests/test_check.py`.
- `tools/book_codes.tsv`: the 27 titles with the codes of their issues (column `issues`): the running game only answers to those.
- `installer/find.ps1`: finds the mod loader, the game and the saves, for `install.ps1` and `report.ps1`. `installer/vise.ps1`: installs VISE where it is missing. To try it without a download: `install.ps1 -Target <folder> -Vise -ViseZip <VISE-Runner-Bundle zip>`. `installer/report.ps1 -Quiet -Skip 1 -Out <folder>` makes a report's zip without questions. Try all of these in a folder of their own, not in a mod loader you play with.

## The optional add-on
`completionist_mouse.luau` is the mod's side of the mouse add-on, which is a program of its own. Its source is in `addon`; `addon/build.sh <VISE folder>` builds it and `addon/package.sh` makes its zip. The two only talk through VISE's events, all named `leonida_collectibles:...`. The mod says `hello` at most 12 times, 5 seconds apart; if nobody answers with `addon` and the same protocol number, nothing in the menu changes. Half a second without a `pointer` and the mouse is gone. Whatever is changed here: the mod must stay complete with no add-on, a blocked one, and one that stops in the middle of a session.

## What was found before the mod was there

- **Flamingos:** the game's own map file has all 125 codes with their places (`tools/found_codes.tsv`, put into `completionist_codes` by `build_taken.py`).
- **Meteorites:** 297 of the 311 places have a certain code. The codes are only used when they say as many as the game's total; else the mod ticks the closest one when the total goes up, as before. The six codes without a certain place count for that comparison, but tick nothing. The total covers 10 more items that are not among the 303 codes, so it can be higher although the codes are right; the log has both numbers.
- **SCOOP containers** (`completionist_world`): the game keeps a list of what was opened, with model and place, at image `+0x76D47D8` of build 1.0.2.1. A container that turns up in it within 25 m of the player is ticked. Those already in it after loading are ticked, by their place (within 0.5 m), once they were in it three times in a row. It isn't proven that the game keeps every one, so a missing one means nothing. The log lists containers opened where the mod has no place. On another build, or when the numbers there can't be right, it stops, and the list is ticked by hand.
- **Banks, payday loans, smash 'n' grabs, stick ups:** the state flags of the place, 0x80000 (something was taken) and 0x80 (all the game asks for) together. 0x80 alone means nothing. The code is the one of the place's name on the map; that also holds for A&L Surf Mart and Sarena's Bargain Store, whose robbery itself hasn't been seen in a save yet. Stick Ups has the 91 stores of the game's list on the pause map: 72 convenience, 14 liquor, 5 fast food. The 16 drive-throughs are a list of their own (`drivethru`). Whether robbing one raises the game's stick up total isn't known.
- **Garages:** flag 0x80 of the garage's place. **Gym memberships:** an item in the inventory; two of the ten gyms have none.
- **Kenton's wrecks:** all treasures of a wreck found. **Wyman's cars:** which car a code belongs to is certain, which of its places isn't, so a car's places tick together once all its codes are found.
- These rules were checked with a player's save, name by name. `world.trust` in `completionist_world` turns each off; the log has the raw answers ("the game says").
- **Book swaps, magazines and books:** a code each; magazines have one for every issue (`tools/book_codes.tsv`).
- **Not used:** Kirk's effigies, safes, towable ATMs and secrets: no record of them is known. An equal total is no proof: a place of the game's own files or a check by a player is.

Nothing in this section ever takes a tick away. Only `completionist_check` does, for ticks made by hand.

## Standout vehicles without a code

The game's own lists give the set of each standout vehicle's code (`read_sets.py`), and its vehicle files give the model (`read_models.py`). With the names and sets of Open GTA 6 Map that leaves one vehicle for most codes. The game also lists each set in the order of the names, with a few exceptions (`standout_order.tsv`), which settles 12 more: only where the model of the codes is known, too. Before that, `read_presets.py` settles 8 by name: Save Garage's named recipes and the game's vehicle files share a preset, and the file has the code next to it (tried on 170 standouts with a known name: 169 agree, one has another spelling). The last 6 are settled by the game's own preset names from GTA-VI-Save-Library, such as `vehiclepreset_rebel_excon_hunting_preset1`: each name hashes to its code and names the model. `completionist_sets` stays for a code that no name is known for. A standout counts as found when the game has it as discovered, which is what the Standout page goes by.

Standouts in `added_names.tsv` never get a code by hand: it has to come out of these scripts, or the vehicle stays in a group. `tests/test_sets.py` checks that.

If you know codes, put them in `scripts/lib/completionist_own.luau` next to the mod: `return { codes = { ["spot"] = 0x... }, keys = { ["spot"] = { 0x... } } }`. That file is yours: the package never has one, and an update leaves it.

## VISE's limits, and ours

VISE gives every script its own limits. Ours are lower, so that there is room before anything breaks, and the runner test fails above them.

| What | VISE's limit | Ours | Now (1.2.0) |
|---|---|---|---|
| Memory of a script | 16 MiB (16,384 KB), with everything not cleared yet | 14,000 KB (was 13,000 before the new menu and the longer lists) | about 13,600 KB at most, and it stays there, after 40,500 frames with the map open; `completionist_map.luau` about 3,000 KB |
| Work per tick (loop rounds, calls and returns) | 120,000 | 80,000 | between 70,000 and 80,000 at worst, when a long list opens |
| Size of one source file | 256 KiB | 220 KiB | `completionist.luau` 197 KiB, `_stores_names` 179 KiB |
| Local names at the top of a file | 200 | 190 (`tests/luaucheck.py`) | `completionist.luau` 189 |
| Garbage per frame while the map is open | none of its own | less than 1 KB, less than 14 KB for a new card | 0.3 KB and 11.2 KB |
| Pieces the wide menu draws per frame | none known | no more than before a change | 190 to 320, 3 to 9 of them gradients |

- **A tick over the limit stops the script's ticks for good**, not only that one. So nothing may ever come close.
- **While the map is open there are no ticks.** Nothing is cleared up then except by Luau's own collector, which lets memory grow to about 1.4 times what is in use. Every table or text made per frame counts.
- Natives do not work in `vise.ui.on_hud`. What a card shows has to be read on a tick and kept.

Rules for new features:

1. An entry of a list is a row: `{ id, x, y, z, name, distance }`, and its other fields are looked up (`parts.ROW` in `tools/shortcuts.py`). In a loop over all entries read `s[1] or s.id`, `s[2]`, `s[3]`. Ask other fields last: each one costs a function call, also when it is not there.
2. Work over all entries (about 4,300) is spread over several ticks, or gets a tick of its own (`parts.heavy`).
3. Long texts belong to the small script: a new kind in `completionist_texts.luau`, read one line at a time. The big script never loads such a file.
4. New lists cost about 0.2 KB of memory for each entry. Tables that are only looked at now and then are kept as one text and read by line, as in `completionist_needs.luau`.
5. No new tables or texts per frame in `on_hud` or while the map is open: make it once and keep it (`completionist_mapcard.luau` does: `make` once, `draw` every frame).
6. No new local names at the top of `completionist.luau`: put them into `parts`.
7. A button of the menu is read from one source (`completionist_buttons`): VISE once it has seen the controller, the game's names only before that. A new action goes through `parts.binds`, and a new game control the menu could trigger goes into the lists that `buttons.block` holds back.
8. Never replace files while the game runs: VISE loads a changed script again at once.

## Tests

Without the game: `python -X utf8 -I tests/test_hover.py`, and the same for every other `tests/test_*.py`. `python -X utf8 -I tests/luaucheck.py scripts/completionist.luau scripts/lib/*.luau` checks syntax and names. `minilua.py` is the small Lua interpreter that the tests use.

Before a build goes into a game, it also has to pass VISE's own test runner (`vise-mod-test`, from VISE's releases) with a new save, a full one and one with ticks: all pages, a card of every list, the map open for long and a minute of play. The budgets above are checked there: the memory with VISE's own numbers, the work per tick by wasting 40,000 steps at the start of each tick. The test files are not part of this source.

## Making a release

1. Put the new version in `version.txt`, for example `1.0.1`, and run `build_mod.py` so that the menu shows it. In `CHANGELOG.md`, put the changes under a heading with that version, `## 1.0.1`.
2. Push that to `main` and wait until the build passes.
3. Mark that commit with the tag `v1.0.1`, and push the tag. Or publish a release with that new tag on the website, without notes or files.

GitHub then runs the tests, makes the zip and publishes it with those notes (`.github/workflows/release.yml`). It stops if a test fails, if the tag is not the version in `version.txt` and in `CHANGELOG.md`, or if the tag is not on `main`.

## Licence

GPL-3.0, see `LICENSE.txt`, `CREDITS.md` and `licenses`. Based on Save Garage by NotHGM (https://github.com/NotHGM/save-garage). This is a modified version, not the official one.
