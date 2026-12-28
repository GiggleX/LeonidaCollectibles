# Leonida Collectibles

A single-player mod for GTA VI on PC that shows collectibles on the game's own map and keeps track of what you have found.

![Leonida Collectibles: icons on the game's map, cards with pictures and clues, and automatic tracking](docs/images/project-image.jpg)

[Download](https://github.com/GiggleX/LeonidaCollectibles/releases/latest) · [Changelog](CHANGELOG.md) · [Documentation](#documentation) · [Report a problem](docs/troubleshooting.md#reporting-a-problem)

## Contents

- [Overview](#overview)
- [Features](#features)
- [Screenshots](#screenshots)
- [Requirements and compatibility](#requirements-and-compatibility)
- [Installation](#installation)
- [Getting started](#getting-started)
- [Progress tracking](#progress-tracking)
- [Known limitations](#known-limitations)
- [Updating and uninstalling](#updating-and-uninstalling)
- [Documentation](#documentation)
- [Building and contributing](#building-and-contributing)
- [Credits](#credits)
- [Licence](#licence)

## Overview

Leonida Collectibles covers 57 lists with more than 4,000 entries, from trading cards and flamingos to stunts, robberies, vehicles and animals. It reads your progress from the game, marks what you have already found, and shows what is left for 100% or for full completion.

The mod runs on [VISE](https://github.com/letilav0/VISE), a script extender: a program that lets mods run inside the game. It is built on [CompletionistVI](https://github.com/bigFloofster/CompletionistVI) by bigFloofster and replaces it.

The mod reads your savegames but never writes to them.

## Features

**On the map**

- Icons for each list on the game's map. Nearby entries also appear on the minimap.
- Hover cards with a picture, a clue and the progress of the list.
- Requirements of gang operations and robberies, including what you have already taken.
- Clothing stores with the pieces that Lucia and Jason still need.

**In the menu**

- Lists sorted by category, with search, filters, pictures and distances.
- Routes to a single entry, and tours through several entries of a list.
- Progress towards 100%, or towards everything the mod tracks.
- 118 missables with a timeline, step-by-step instructions, and warnings before they become unavailable.
- Clothing for both characters, all 55 trophies, and a history of your play sessions.

**General**

- Automatic tracking wherever the game keeps a usable record, with separate progress for each savegame.
- Story missions and optional tasks stay hidden until you turn them on, to avoid spoilers.
- Keyboard and controller support, with configurable shortcuts.
- English, German, Spanish, Brazilian Portuguese and Romanian. Untranslated text appears in English.
- Optional extras: teleport (off by default) and a separate [mouse add-on](docs/mouse-add-on.md).

## Screenshots

> [!NOTE]
> The screenshots were taken with version 1.1. The colours and the layout of the menu have changed since 1.2.

![A hover card for a trading card on the game's map, with its picture, location and set](docs/images/map-trading-card.jpg)

| | |
|---|---|
| ![Hover card of a standout vehicle with its picture and location](docs/images/map-standout-vehicle.jpg) | ![Hover card of a clothing store with the pieces Lucia and Jason still need](docs/images/map-clothing-store.jpg) |
| Standout vehicle | Clothing store |
| ![Hover card of a gang operation with its four requirements](docs/images/map-gang-operation.jpg) | ![Hover card of a flamingo with a clue and the progress of the list](docs/images/map-flamingo.jpg) |
| Gang operation | Flamingo |

More screenshots, including the menu, are in the [user guide](docs/user-guide.md).

## Requirements and compatibility

| Component | Requirement |
|---|---|
| Game | GTA VI for PC, version 1.0.2.1 |
| Script extender | VISE 1.0.1 or newer. Version 1.1.0 is recommended, as this release was only tested with it. |
| Mod loader | One with VISE installed: the folder contains `vise_core.dll` and a `scripts` folder |
| Operating system | Windows 10 or 11 |
| Disk space | About 60 MB |

**Tested configuration:** the mod has been tested on one PC, with Vodka-continued, VISE 1.1.0 and game version 1.0.2.1. The installer accepts other mod loaders with VISE, but they are untested.

**Other mods and tools:**

- CompletionistVI cannot run alongside this mod. The installer replaces it and keeps a backup.
- ViceHook does not replace VISE.

## Installation

1. Close the game.
2. Download `LeonidaCollectibles.zip` from the [latest release](https://github.com/GiggleX/LeonidaCollectibles/releases/latest) and extract it to any folder.
3. Run `install.bat`. It looks for your mod loader and the game, and asks for a folder if it cannot find one.
4. Start the game and press <kbd>F3</kbd>, or R3 + D-pad down on a controller.

Keep the extracted folder. You need it to update, uninstall or report a problem.

The download contains no pictures from the game. The installer extracts them, and the vehicle descriptions, from your own copy. It only reads the game's files. Do not share a folder that contains the extracted files.

### Installing VISE

If your mod loader does not have VISE, `install.bat` can install it. It asks for permission first, then downloads the newest release from [VISE's GitHub page](https://github.com/letilav0/VISE/releases), verifies the file and runs VISE's own installer.

This step is **experimental**. It has only been tried in test folders, not with a real mod loader. If it fails, install VISE manually and run `install.bat` again.

## Getting started

1. **Open the menu** with <kbd>F3</kbd> or R3 + D-pad down. Categories are on the left, followed by their lists and entries.
2. **Choose a list** and press <kbd>M</kbd> or LT to show it on the map. Trading cards, flamingos, styles and clothing stores are shown by default.
3. **Choose an entry** and press <kbd>Enter</kbd> or A to set a route to it.
4. **Open the game's map** and point at an icon to see its hover card.

Found entries are marked automatically where the game records them. Mark the others with <kbd>Space</kbd> or X. The bottom of the menu always shows the available keys.

See the [user guide](docs/user-guide.md) for all features, and [Controls and settings](docs/controls-and-settings.md) for every shortcut.

## Progress tracking

How an entry is tracked depends on what the game records:

| Tracking | Applies to |
|---|---|
| Automatic | Most lists, usually including what you found before installing the mod |
| Automatic, with a check against the game's total | Races, challenges, video games, pool, mini golf, messages in a bottle, meteorites |
| Partly automatic | Missables, gym memberships, shooting ranges, SCOOP containers |
| Manual | Safes, towable ATMs, arcade machines, Kirk's effigies, secrets and easter eggs |

[Progress tracking](docs/progress-tracking.md) lists every case, explains how manual marks and savegames work, and names what has not been confirmed in the game yet.

## Known limitations

- Some missables information is uncertain, and warnings can come too early or too late. Do not rely on the mod alone for something you do not want to miss.
- An empty black box can appear next to the selected map icon. It is only a visual problem.
- After closing the Homestead mod, the mouse may no longer turn the camera. Press <kbd>F6</kbd> to restore it.
- Version 1.2.0 can fail to start if you select a language other than English manually, or have marked a very large number of entries. This was only seen in tests outside the game.

[Troubleshooting](docs/troubleshooting.md) has the details, workarounds and all other known issues.

## Updating and uninstalling

Close the game before either step. Your progress and settings are kept.

| Task | What to run |
|---|---|
| Update from 1.1.0 or newer | `update.bat`. It downloads the newest release from GitHub, verifies it and installs it. |
| Update from 1.0.0 | `install.bat` of the new version. Version 1.0.0 has no `update.bat`. |
| Uninstall | `uninstall.bat`. It removes only the files of this mod. |

`update.bat` does not update the [mouse add-on](docs/mouse-add-on.md), which is installed separately. To return to CompletionistVI, see [Restoring CompletionistVI](docs/troubleshooting.md#restoring-completionistvi).

## Documentation

| Page | Contents |
|---|---|
| [User guide](docs/user-guide.md) | The map, the menu, missables, clothing and spoiler settings |
| [Controls and settings](docs/controls-and-settings.md) | Keyboard and controller reference, keybinds, all settings |
| [Progress tracking](docs/progress-tracking.md) | What is tracked automatically, manual marks, savegames, accuracy |
| [Troubleshooting](docs/troubleshooting.md) | Known issues, common problems, reporting a problem |
| [Privacy and network access](docs/privacy.md) | What goes online, and what a bug report contains |
| [Mouse add-on](docs/mouse-add-on.md) | Optional mouse support, update notice and link copying |

## Building and contributing

[BUILDING.md](BUILDING.md) explains how to build and test the mod, and [Technical notes](docs/technical-notes.md) describes how tracking works internally and which limits VISE sets. Read [CONTRIBUTING.md](CONTRIBUTING.md) before you send a change.

## Credits

Based on Save Garage by NotHGM (https://github.com/NotHGM/save-garage)

This is a modified work. It is not Save Garage or an official version of it, and it is not made, checked or supported by NotHGM. It uses Save Garage's item codes and clothing names.

| Project | Used for | Licence |
|---|---|---|
| [CompletionistVI](https://github.com/bigFloofster/CompletionistVI) by bigFloofster | The mod this one is built on | MIT |
| [Save Garage](https://github.com/NotHGM/save-garage) by NotHGM | Item codes, clothing names | GPL-3.0 with additional terms |
| [GTA-VI-Save-Library](https://github.com/whiteshark-1975/GTA-VI-Save-Library) by whiteshark-1975 | Further codes, names of races and challenges | GPL-3.0 |
| [Open GTA 6 Map](https://github.com/fbritoferreira/gta6) by fbritoferreira | Clues and many locations, changed (shortened, safe codes masked) | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |
| [Leonida-Map-Tracker](https://github.com/dimouch-design/Leonida-Map-Tracker) by LeonidaInteractiveMap contributors | Map camera, names of some activities | MIT |
| [VISE](https://github.com/letilav0/VISE) by letilav0 | Animal pictures, story order, teleport method | MIT |
| [GTAVIMap](https://jeanropke.github.io/GTAVIMap/) by jeanropke | Locations of the doubloons and a few others | Data may be reused, subject to the rights of the game's owners |
| [gta6-runtime-hashes](https://github.com/shyncf-source/gta6-runtime-hashes) by shyncf-source | Origin of some locations in VISE and CompletionistVI | "Shared for modding research" |
| [bcpack-rs](https://github.com/Ahmet-Dedeler/bcpack-rs) by Ahmet Dedeler; silicon-rans by Microsoft | Reading the game's picture file | MIT |

The missables list started from the Reddit post [GTA 6 all missables guide](https://www.reddit.com/r/grandtheftauto/comments/1ytprkb/gta_6_all_missables_guide/), which credits its upgrade route to Gatabud on YouTube. [CREDITS.md](CREDITS.md) has the complete attribution, including guides, data read from the game and picture matching.

## Licence

Leonida Collectibles is released under the [GNU General Public License, version 3](LICENSE.txt). You may share and modify it under the same licence, provided that `LICENSE.txt`, `CREDITS.md` and the `licenses` folder stay with it. It comes with no warranty.

The game content shown in the screenshots, and the pictures and descriptions the installer extracts from your copy of the game, are © Rockstar Games. This project is not made or endorsed by Rockstar Games or Take-Two Interactive.
