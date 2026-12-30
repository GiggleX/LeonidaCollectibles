# Leonida Collectibles

A single-player mod for GTA VI on PC that tracks 100% and true completion on the game's own map, and fills in the progress you made before you installed it.

You can install it at any point of a playthrough. When you load an existing save, the mod reads what the game has recorded and marks what you have already found or completed. This works, completely or in part, for all 48 lists that count towards 100% or true completion. The map and the menu then show what is left, and what you collect is marked while you play. Where the game keeps no record, [you mark entries by hand](docs/progress-tracking.md#progress-from-an-existing-save).

![100% and everything beyond. Leonida Collectibles, a mod for GTA VI: the menu with a standout vehicle, and the cards of a gang operation and a trading card on the map](docs/images/project-image.jpg)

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
- [Translations](#translations)
- [Building and contributing](#building-and-contributing)
- [Credits](#credits)
- [Licence](#licence)

## Overview

Leonida Collectibles covers 48 lists with more than 3,100 entries, from trading cards and flamingos to stunts, robberies, vehicles and animals. You choose what counts:

- **100%:** only what the game requires for its own 100%.
- **True completion:** all 48 lists, including what 100% does not require.

Ten more lists, such as safes, towable ATMs, SCOOP containers, meteorites and fishing spots, are included to help you find them. They do not count towards either.

The mod runs on [VISE](https://github.com/letilav0/VISE), a script extender: a program that lets mods run inside the game. It is built on [CompletionistVI](https://github.com/bigFloofster/CompletionistVI) by bigFloofster and replaces it.

The mod reads your savegames but never writes to them.

**Network access:** by default, the mod contacts GitHub when the game starts and about every 30 minutes, to check for a newer version. The request contains the name of the mod and no information about you or your savegame. As with any website, GitHub sees your IP address. To stop these checks, turn off **Settings > Help & About > Update Notice**. See [Privacy and network access](docs/privacy.md).

## Features

**Progress from your save**

- Fills in earlier progress from an existing save, and marks what you collect while you play.
- Progress towards 100%, or towards true completion.
- Separate progress for each manual save.

**On the map**

- Icons for each list on the game's map. All lists can be shown at the same time: if the map is full, places of the same list that are close together share a marker. Nearby entries also appear on the minimap.
- Hover cards with a picture, a clue, the progress of the list and how far the place is above or below you.
- Requirements of gang operations and robberies, including what you have already taken.
- Clothing stores with the pieces that Lucia and Jason still need.

**In the menu**

- Lists sorted by category, with search, filters, pictures and distances.
- Routes to a single entry, and tours through several entries of a list.
- 118 missables with a timeline, step-by-step instructions, and optional warnings before they become unavailable.
- Standout vehicles and weapon variants with the parts that no shop sells, their effect on the ratings, and the parts you should not replace.
- Clothing for both characters, all 55 trophies, and a history of your play sessions.

**General**

- Story missions and optional tasks stay hidden until you turn them on, to avoid spoilers.
- Mouse, keyboard and controller support, with configurable shortcuts. The button hints follow the device in use.
- English, German, Spanish, Brazilian Portuguese, Romanian and Russian, [some of them in part](docs/user-guide.md#languages). Untranslated text appears in English. Names from the game appear in the game's language.
- A notice in the game when a newer version is available.
- Optional teleport, off by default.

## Screenshots

> [!NOTE]
> The pictures show example progress. The menu and the cards were created from the mod's code, not taken in the game. The map behind them comes from older screenshots of the game.

| | |
|---|---|
| ![Markers of several lists on the game's map, with the cards of a flamingo, a clothing store and a standout vehicle](docs/images/feature-map.jpg) | ![The Flamingos list in the menu, with the count in the game and in the mod](docs/images/feature-auto-tracking.jpg) |
| Lists and cards on the map | Progress from an existing save |
| ![A standout vehicle and a weapon variant with their ratings and the parts that no shop sells](docs/images/feature-unique-parts.jpg) | ![The timeline of the Missables page with the steps for one entry](docs/images/feature-missables.jpg) |
| Unique parts and ratings | Missables |

The [user guide](docs/user-guide.md) shows more pages of the menu.

## Requirements and compatibility

| Component | Requirement |
|---|---|
| Game | GTA VI for PC, version 1.0.2.1 |
| Script extender | VISE 1.1.0 or newer |
| Mod loader | One with VISE installed: the folder contains `vise_core.dll` and a `scripts` folder |
| Operating system | Windows 10 or 11. Linux with PengVIn is [experimental and untested](#linux-experimental). |
| Disk space | About 60 MB |

**Tested configuration:** test builds of version 1.4.0 ran in the game on one PC with Darner, VISE 1.2.0 and game version 1.0.2.1. The final build was tested by hand on the same PC with Vodka-continued and Tequila, in short sessions. VISE 1.1.0 was not tested with this version. The installer accepts other mod loaders with VISE, but they are untested.

**Other mods and tools:**

- CompletionistVI cannot run alongside this mod. The installer replaces it and keeps a backup.
- ViceHook does not replace VISE.

**Antivirus programs:** the mod includes a small program file, `leonida_collectibles_addon.asi`. Antivirus programs may wrongly report it, because it reads mouse input. See [Antivirus warnings](docs/mouse-add-on.md#antivirus-warnings).

## Installation

1. Close the game.
2. Download `LeonidaCollectibles.zip` from the [latest release](https://github.com/GiggleX/LeonidaCollectibles/releases/latest) and extract it to any folder.
3. Run `install.bat`. It lists the mod loaders it finds, explains when to pick which one, and asks: enter its number, or <kbd>F</kbd> to choose another folder. If it cannot find your mod loader or the game, it asks for the folder.
4. Start the game and press <kbd>F3</kbd>, or R3 + D-pad down on a controller.

Keep the extracted folder. You need it to update, uninstall or report a problem.

The download contains no pictures from the game. The installer extracts them, the vehicle descriptions and names in other languages from your own copy. It only reads the game's files. Do not share a folder that contains the extracted files.

### Installing VISE

If your mod loader does not have VISE, `install.bat` can install it. It asks for permission first, then downloads the newest release from [VISE's GitHub page](https://github.com/letilav0/VISE/releases), verifies the file and runs VISE's own installer.

This step is **experimental**. It has only been tried in test folders, not with a real mod loader. If it fails, install VISE manually and run `install.bat` again.

### Linux (experimental)

The mod may run on Linux with PengVIn and its VISE mod. **This has never been tested, because we do not have a Linux PC.** Back up your saves first.

Tracking, the menu and the map are expected to work, with keyboard and controller. PengVIn installs VISE itself: turn it on under **Mods** in its launcher. Then run `install-linux.sh`. The mouse in the menu, the update notice and the experimental map settings are not available. AMD cards depend on PengVIn's support, and NVIDIA is only an early preview there.

[Linux](docs/linux.md) explains the installation and what is missing. If you try it, please report whether it works.

## Getting started

1. **Open the menu** with <kbd>F3</kbd> or R3 + D-pad down. In a new installation, a notice on the screen explains this and stays until you do. Categories are on the left, followed by their lists and entries.
2. **Choose a list** and press <kbd>M</kbd> or LT to show it on the map. In a new installation, all lists of the Collectibles page and the clothing and shoe stores are shown.
3. **Choose an entry** and press <kbd>Enter</kbd> or A to set a route to it.
4. **Open the game's map** and point at an icon to see its hover card.

Collected entries are marked automatically where the game records them. Mark the others with <kbd>Space</kbd> or X. The bottom of the menu always shows the available keys.

See the [user guide](docs/user-guide.md) for all features, and [Controls and settings](docs/controls-and-settings.md) for every shortcut.

## Progress tracking

How an entry is tracked depends on what the game records:

| Tracking | Applies to |
|---|---|
| Automatic | Most lists, usually including what you did before installing the mod |
| Automatic, with a check against the game's total | Races, challenges, video games, pool, mini golf, messages in a bottle, meteorites* |
| Partly automatic | Missables, SCOOP containers*, fishing spots*, Kirk's effigies* |
| Manual | Safes*, towable ATMs*, arcade machines*, secrets and easter eggs* |

\* Not counted towards 100% or true completion.

[Progress tracking](docs/progress-tracking.md) lists every case, explains how manual marks and savegames work, and names what has not been confirmed in the game yet.

## Known limitations

- Some missables information is uncertain, and warnings can come too early or too late. In a new installation, the warnings are [off by default](docs/user-guide.md#missables). Do not rely on the mod alone for something you do not want to miss.
- Races, challenges, video games, pool, mini golf and messages in a bottle are only marked while the individual records add up to the game's total. Pool, mini golf and messages in a bottle have not been confirmed in the game.
- **Higher Map Marker Limit** and **Split Markers** are experimental and off by default. A crash is possible. Both were only tested in Darner, in short sessions.
- An empty black box can appear next to the selected map icon. It is only a visual problem.
- After closing the Homestead mod, the mouse may no longer turn the camera. Press <kbd>F6</kbd> to restore it.

[Troubleshooting](docs/troubleshooting.md) has the details, workarounds and all other known issues.

## Updating and uninstalling

Close the game before either step. Your progress and settings are kept. Files from version 1.2.2 or older get [new names](docs/troubleshooting.md#files-with-the-old-name-completionist).

| Task | What to run |
|---|---|
| Update from 1.1.0 or newer | `update.bat`. It downloads the newest release from GitHub, verifies it and installs it. |
| Update from 1.0.0 | `install.bat` of the new version. Version 1.0.0 has no `update.bat`. |
| Uninstall | `uninstall.bat`. It removes only the files of this mod. |

All three also handle the included [add-on](docs/mouse-add-on.md). If you installed it separately with an earlier version, it is replaced. To return to CompletionistVI, see [Restoring CompletionistVI](docs/troubleshooting.md#restoring-completionistvi).

## Documentation

| Page | Contents |
|---|---|
| [User guide](docs/user-guide.md) | The map, the menu, missables, clothing and spoiler settings |
| [Controls and settings](docs/controls-and-settings.md) | Keyboard and controller reference, keybinds, all settings |
| [Progress tracking](docs/progress-tracking.md) | What is filled in from an existing save, what is tracked automatically, manual marks, savegames, accuracy |
| [Troubleshooting](docs/troubleshooting.md) | Known issues, common problems, reporting a problem |
| [Privacy and network access](docs/privacy.md) | What goes online, and what a bug report contains |
| [Included add-on](docs/mouse-add-on.md) | Mouse support, display, update notice, experimental map settings, antivirus warnings |
| [Linux](docs/linux.md) | Experimental installation with PengVIn, missing features, feedback |
| [Translating](translations/README.md) | How to improve a translation or add a language |

## Translations

Anyone can improve a translation or add a language. The texts are plain text files, with one folder for each language in [`translations`](translations). You need a GitHub account, but neither programming nor Git, and you can translate as little as one file. Everything without a translation appears in English.

1. Choose a file. The [progress table](translations/README.md#progress) shows how complete each language is, and the [issues](https://github.com/GiggleX/LeonidaCollectibles/issues) show whether somebody is already working on yours.
2. Write the translation behind the equals sign, for example `Set route = Route setzen`.
3. Send the file with the form [Translate the mod](https://github.com/GiggleX/LeonidaCollectibles/issues/new?template=3-translation.yml).

Names from the game are not part of the files, because the mod reads them from your own copy of the game. [Translating Leonida Collectibles](translations/README.md) explains the details, such as placeholders, new alphabets, the licence and credits.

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
