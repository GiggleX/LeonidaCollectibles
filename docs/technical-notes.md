# Technical notes

These notes are for developers. They describe how the mod reads progress from the game, which limits VISE sets, and what to consider when adding a feature. To build the mod, see [BUILDING.md](../BUILDING.md). For a description from the user's point of view, see [Progress tracking](progress-tracking.md).

- [How progress is detected](#how-progress-is-detected)
- [Codes of standout vehicles](#codes-of-standout-vehicles)
- [Components added in 1.2](#components-added-in-12)
- [Components added in 1.4](#components-added-in-14)
- [Map markers](#map-markers)
- [Add-on interface](#add-on-interface)
- [Limits and performance budgets](#limits-and-performance-budgets)
- [Rules for new features](#rules-for-new-features)

## How progress is detected

- **Flamingos:** the game's own map file has all 125 codes with their places (`tools/found_codes.tsv`, put into `leonidacollectibles_codes` by `build_taken.py`).
- **Meteorites:** 297 of the 311 places have a certain code. The codes are only used when they say as many as the game's total; else the mod marks the closest one when the total goes up, as before. The six codes without a certain place count for that comparison, but mark nothing. The total covers 10 more items that are not among the 303 codes, so it can be higher although the codes are right; the log has both numbers.
- **SCOOP containers** (`leonidacollectibles_world`): the game keeps a list of what was opened, with model and place, at image `+0x76D47D8` of build 1.0.2.1. A container that turns up in it within 25 m of the player is marked. Those already in it after loading are marked, by their place (within 0.5 m), once they were in it three times in a row. It isn't proven that the game keeps every one, so a missing one means nothing. The log lists containers opened where the mod has no place. On another build, or when the numbers there can't be right, it stops, and the list is marked by hand.
- **Banks, payday loans, smash 'n' grabs, stick ups:** the state flags of the place, 0x80000 (something was taken) and 0x80 (all the game asks for) together. 0x80 alone means nothing. The code is the one of the place's name on the map; that also holds for A&L Surf Mart and Sarena's Bargain Store, whose robbery itself hasn't been seen in a save yet. Stick Ups has the 91 stores of the game's list on the pause map: 72 convenience, 14 liquor, 5 fast food. The 16 drive-throughs are a list of their own (`drivethru`). Whether robbing one raises the game's stick up total isn't known.
- **Garages:** flag 0x80 of the garage's place. **Gym memberships:** an item in the inventory; two of the ten gyms sell none and do not count.
- **Gold doubloons:** a code each, from the same table as the Ocio pickups. The game's own count of 99 is a line of its own. `numcollected / collectiblesetscompleted` and `soldkentontreasures` belong to Kenton's treasures, not to the doubloons.
- **Shooting ranges:** 12 of the 16 places have medals, 42 gold medals in all, read course by course.
- **Kirk's effigies:** the game only keeps the finished search (content location `0xd5836920`, flag 0x80). No record of a single effigy was found in any save. The flag has not been seen turning on in the running game.
- **Fishing Spots** (`leonidacollectibles_fishing`): the game does not keep which of the 35 spots were used. A spot is marked when the game counts one more catch while the player is within 130 m of it.
- **Kenton's wrecks:** all treasures of a wreck found. **Wyman's cars:** which car a code belongs to is certain, which of its places isn't, so a car's places are marked together once all its codes are found.
- These rules were checked with a player's save, name by name. `world.trust` in `leonidacollectibles_world` turns each off; the log has the raw answers ("the game says").
- **Book swaps, magazines and books:** a code each; magazines have one for every issue (`tools/book_codes.tsv`).
- **Not used:** safes, towable ATMs and secrets: no record of them is known. An equal total is no proof: a place of the game's own files or a check by a player is.

Nothing in this section ever takes a mark away. Only `leonidacollectibles_check` does, for marks made by hand.

## Codes of standout vehicles

The game's own lists give the set of each standout vehicle's code (`read_sets.py`), and its vehicle files give the model (`read_models.py`). With the names and sets of Open GTA 6 Map that leaves one vehicle for most codes. The game also lists each set in the order of the names, with a few exceptions (`standout_order.tsv`), which settles 12 more: only where the model of the codes is known, too. Before that, `read_presets.py` settles 8 by name: Save Garage's named recipes and the game's vehicle files share a preset, and the file has the code next to it (tried on 170 standouts with a known name: 169 agree, one has another spelling). The last 6 are settled by the game's own preset names from GTA-VI-Save-Library, such as `vehiclepreset_rebel_excon_hunting_preset1`: each name hashes to its code and names the model. `leonidacollectibles_sets` stays for a code that no name is known for. A standout counts as collected when the game has it as discovered, which is what the Standout page goes by.

Standouts in `added_names.tsv` never get a code by hand: it has to come out of these scripts, or the vehicle stays in a group. `tests/test_sets.py` checks that.

If you know codes, put them in `scripts/lib/leonidacollectibles_own.luau` next to the mod: `return { codes = { ["spot"] = 0x... }, keys = { ["spot"] = { 0x... } } }`. That file is yours: the package never has one, and an update leaves it.

## Components added in 1.2

- `tools/keys.py`, `leonidacollectibles_listen.luau`, `installer/leonidacollectibles_keys.luau`: keybinds by pressing a key, and the file for them. `install.ps1` copies that file only when there is none.
- `tools/manual.py`: **Manually Mark as Collected**. `parts.SURE` names the lists whose marks were compared with the game's own count or name by name; only their entries, and the certain missables, are locked. A new list goes in there only after such a check.
- `leonidacollectibles_missables.luau`: the entries; its header explains every field (`doubt`, `worn`, `wait`, `link`, `post`, `part` are new). `leonidacollectibles_autos.luau`: what the game records about them. `likely = true` marks with a warning; a mark the player takes back is kept as `not-<id>` among the marks of that save.
- `leonidacollectibles_check.luau`: compares marks made by hand with the game while **Manually Mark as Collected** is set to **Where needed**. It asks only where the game answers for the very entry, compares at most 100 entries per tick and never while the menu is open, needs two answers in a row, leaves a list alone when the game confirms none of it, and keeps a copy of the marks before the first one goes. `tests/test_check.py`.
- `tools/book_codes.tsv`: the 27 titles with the codes of their issues (column `issues`): the running game only answers to those.
- `installer/find.ps1`: finds the mod loader, the game and the saves, for `install.ps1` and `report.ps1`. `installer/vise.ps1`: installs VISE where it is missing. To try it without a download: `install.ps1 -Target <folder> -Vise -ViseZip <VISE-Runner-Bundle zip>`. `installer/report.ps1 -Quiet -Skip 1 -Out <folder>` makes a report's zip without questions. Try all of these in a folder of their own, not in a mod loader you play with.

## Components added in 1.4

All names start with `leonidacollectibles`.

- `_entries_1` to `_6`: all entries as columns, made by `tools/bake_entries.py`. `_rows` reads them. `_slim` holds small tables in the same way, `_ticks` what is marked, one byte an entry.
- `_names`: reads the game's own names, 25 per tick, in the small script, because natives only answer on a tick. `_labels`: the game's label of each entry, only hashes. The order is the game's name, the translation, the English name. While the game is in English, the mod's English names are used and nothing is read.
- `leonidacollectibles_game_<mark>.luau`: names the running game cannot give, one file for each language. `installer/names.cs` takes them from the player's own files, and they stay on the player's computer. The mark is the CRC-32 of a text that differs in every language, so the mod finds the right file.
- `_langs`, `_speak`, `_words`, `_letters`, `_lang_<code>` and its parts: the translations. `tools/translations.py build` makes the `_lang_` files from `translations/`.
- `_crowd`, `_fit`, `_split`, `_live`, `_limit`: the markers. See [Map markers](#map-markers).
- `_unique`, `_ratings`: parts that no shop sells, and the ratings of weapons, weapon variants and standout vehicles.
- `_ui`, `_gameui`: a small layer of the mod in place of VISE's `ui_kit` and `game_ui`. It keeps VISE's `ui_kit_input`. `ui_kit_draw` is only loaded where VISE's drawing layer is missing. Both contain parts of VISE's files (MIT).
- `_first`: the notice of the first start. It is only due in a new installation and stays until the menu was opened. Where nothing draws the menu, the game draws a shorter one with texts of its own.
- `_warning`: what the menu key shows when the menu cannot be drawn. CompletionistVI's own menu is no longer part of the mod.

## Map markers

- The game takes about 2,450 markers in total, its own and those of other mods included. This was measured on Darner on 29 December 2026. After a refused call, stop: each refusal uses up a place until the game restarts. `crowd.all` (2,350) in `_crowd` is the number the mod stays below.
- `_crowd` decides which places share a marker, `_fit` puts the markers on the map, a few per tick. Places of the same list may share one if they are at most `crowd.far` (100 m) apart, but never within `crowd.near` (2,000 m) of the player. The minimap only shows single markers.
- **Higher Map Marker Limit:** the game's list of everything scripts have asked for has 2,478 entries and is made once, while the game starts. The add-on makes the game ask for 1,500 more, and `crowd.all` becomes 3,100. The add-on keeps the setting, not the mod. On Darner, about 3,000 markers were on the map with the raised limit, in short sessions.
- **Split Markers:** there are no ticks while the map is open, so the add-on moves the mod's markers in memory. `_split` is the script's half. In two short runs in the game, on Darner, the add-on made 438 and 604 moves and put all markers back when the map closed (391 and 525). Longer sessions have not been tested.

[PROTOCOL.md](../addon/PROTOCOL.md) describes the messages for both.

## Add-on interface

`leonidacollectibles_mouse.luau` is the mod's side of the included add-on, which is a program of its own. Its source is in `addon`; `addon/build.sh <VISE folder>` builds it. The two only talk through VISE's events, all named `leonida_collectibles:...`. The mod says `hello` at most 12 times, 5 seconds apart; if nobody answers with `addon` and the same protocol number, nothing in the menu changes. Half a second without a `pointer` and the mouse is gone. Whatever is changed here: tracking, keyboard and controller must keep working with no add-on, a blocked one, and one that stops in the middle of a session. The messages are described in [PROTOCOL.md](../addon/PROTOCOL.md).

Where VISE's own drawing layer is off, `leonidacollectibles_layer.luau` hands the drawings to the add-on, which shows them in a window of its own over the game. Where the layer is on, VISE draws them and the add-on does not.

## Limits and performance budgets

VISE limits every script. The budgets of this project are lower, so that there is room before anything breaks, and the runner test fails above them.

| What | VISE's limit | Budget | Now (1.4.0) |
|---|---|---|---|
| Memory of a script | 16 MiB (16,384 KB), with everything not cleared yet | 14,000 KB (was 13,000 before the new menu and the longer lists) | up to 13,152 KB in nine runs of the harshest test outside the game (3,100 markers and everything on). It was 15,772 KB in 1.3.0 with 2,000 markers. The same build differs by up to 800 KB from run to run, so compare the highest of at least three |
| Work per tick (loop rounds, calls and returns) | 120,000 | 60,000 | up to about 50,000 |
| Work in one stage of the start | 120,000 | 60,000 | under 30,000, also with a language selected and every entry marked |
| Size of one source file | 256 KiB | 220 KiB | `_lang_ru` and `_lang_ru_about` 219 KiB, `_labels` 182 KiB, `leonidacollectibles.luau` 164 KiB |
| Local names at the top of a file | 200 | 190 (`tests/luaucheck.py`) | `_wide` 190, `leonidacollectibles.luau` 132, `_menu` 90 |
| Garbage per frame while the map is open | none of its own | less than 1 KB, less than 14 KB for a new card | 0.3 KB and 11.2 KB in 1.3.0 |
| Pieces the wide menu draws per frame | none known | no more than before a change | 190 to 320 in 1.3.0, 3 to 9 of them gradients |

- **A tick over the limit stops the script's ticks for good**, not only that one. So nothing may ever come close.
- **Loading the script counts as one tick.** Since 1.2.1, the mod loads in stages of less than 30,000 steps each. Version 1.2.0 needed about 112,750 of the 120,000 steps at once. In VISE's test runner, it did not load if a language other than English was set in the settings, or with a very large number of marked entries. Two trials put that limit near 1,470 and between 1,700 and 2,000.
- **While the map is open there are no ticks.** Nothing is cleared up then except by Luau's own collector, which lets memory grow to about 1.4 times what is in use. Every table or text made per frame counts.
- **When memory gets short,** the mod adds no more map icons above 14,000 KB and shows a message, and above about 14.6 MB while the map is open it only makes small cards with the name. A script that exceeds VISE's limit is stopped.
- **VISE allows 64 pictures for icons.** When they run out, every list keeps its own icon, and all collected entries share one grey check mark.
- **What is due every half second takes four ticks** (`parts.stage`). New regular work goes into one of them.
- Natives do not work in `vise.ui.on_hud`. What a card shows has to be read on a tick and kept.

## Rules for new features

1. An entry of a list is only `{ id, place }`. Its other fields, such as `s.name` and `s.cat`, are looked up by `leonidacollectibles_rows.luau`, and each one costs a function call. In a loop over thousands of entries or in a sort, use `rows.far`, `rows.dist` and `rows.sort`. After any change to a list, a code, a place or a note, run `tools/bake_entries.py` again, or the mod keeps the old entries.
2. Work over all entries (about 4,400) is spread over several ticks, or gets a tick of its own (`parts.heavy`).
3. Long texts belong to the small script: a new kind in `leonidacollectibles_texts.luau`, read one line at a time. The big script never loads such a file.
4. New lists cost about 0.2 KB of memory for each entry. Tables that are only looked at now and then are kept as one text and read by line, as in `leonidacollectibles_needs.luau`.
5. No new tables or texts per frame in `on_hud` or while the map is open: make it once and keep it (`leonidacollectibles_mapcard.luau` does: `make` once, `draw` every frame).
6. No new local names at the top of `leonidacollectibles.luau`: put them into `parts`. The menu is cut out of it into `leonidacollectibles_menu.luau` as the last step (`tools/split.py`). What both files use goes through the table `share`, and the tool works that out by itself. A test that looks for code reads both as one with `tests/source.py`.
7. A button of the menu is read from one source (`leonidacollectibles_buttons`): VISE once it has seen the controller, the game's names only before that. A new action goes through `parts.binds`, and a new game control the menu could trigger goes into the lists that `buttons.block` holds back.
8. The whole mod is inside the function `start` of `leonidacollectibles.luau`, which gives up the current tick at every `vise.wait(0)` (`tools/stages.py`, the last build step). Put new work at the start between two of these calls, or add another one. Never put it outside of `start`.
9. Never replace files while the game runs: VISE loads a changed script again at once.
