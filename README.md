# Leonida Collectibles

![Leonida Collectibles, a single-player mod for GTA VI: icons on the game's own map, cards with pictures and clues, automatic tracking](docs/project-image.jpg)

Every collectible of GTA VI on the game's own map, with pictures and clues, ticked off as you find them: 53 lists with more than 4,000 entries. The menu shows what you still need for 100%, and what is left if you want everything.

A single-player mod for the PC version, built on [CompletionistVI](https://github.com/bigFloofster/CompletionistVI) by bigFloofster.

**[Download the latest version](https://github.com/GiggleX/LeonidaCollectibles/releases/latest)** · [What's new](https://github.com/GiggleX/LeonidaCollectibles/releases) · [Report a problem](#report-a-problem)

## Contents

- [What it does](#what-it-does)
- [What you need](#what-you-need)
- [Install](#install)
- [Optional: mouse and update notice](#optional-mouse-and-update-notice)<!-- add-on -->
- [How to use it](#how-to-use-it)
- [What ticks itself, and what doesn't](#what-ticks-itself-and-what-doesnt)
- [Known issues and limits](#known-issues-and-limits)
- [Update and uninstall](#update-and-uninstall)
- [Report a problem](#report-a-problem)
- [Build it yourself](#build-it-yourself)
- [Credits and licence](#credits-and-licence)

## What it does

### Icons and cards on the game's own map

Each list has its own icon on the map, and what you still need also shows on the minimap when you get close. Point at an icon to see its picture, its clue and how far along you are.

![The game's map with a card for a trading card: its picture, where it is, and how much of its set you have](docs/map-trading-card.jpg)

| | |
|---|---|
| ![Card of a standout vehicle, with its picture and where to find it](docs/map-standout-vehicle.jpg) | ![Card of a clothing store, with what Lucia and Jason still need by kind of clothing](docs/map-clothing-store.jpg) |
| **Vehicles, animals and more** with a picture from your own game | **Stores** show what Lucia and Jason still need, by kind |
| ![Card of a gang operation, with the four things to take and which are still missing](docs/map-gang-operation.jpg) | ![Card of a flamingo, with a clue and the progress of the list](docs/map-flamingo.jpg) |
| **Jobs** list what you have to take, and what you already have | **Tick** an entry right on the map |

### One menu for everything

Press **F3**, or **R3 + D-pad down**. **What Next** opens first and shows what is almost done.

![The What Next page: overall progress for 100% and for everything, and the lists closest to done](docs/menu-what-next.jpg)

**Green is what the game wants for 100%. Gold is everything the mod knows.** Lists that don't count for 100% only have the gold bar.

![The Collectibles page: lists on the left, trading cards by set in the middle, the picked card with its clue on the right](docs/menu-collectibles.jpg)

- **Pictures, clues and distances** for what you pick, and what else you still need close to it.
- **Routes and tours.** Set a route to an entry, jump to the nearest one, or follow a tour through a list.
- **Trading cards by set**, or all in one list, closest first.

<details>
<summary><b>More pages: Discovery, Jobs, Missables, Clothing</b></summary>

**Discovery:** vehicles, weapons, animals, fish, standout vehicles and weapon variants. Look up any vehicle with its picture and the game's own ratings, and sort them by speed or strength, for example.

![The Discovery page with the standout vehicles as pictures](docs/menu-discovery.jpg)

**Jobs:** what each place needs before it counts as completed, and what you have already taken there.

![The Jobs page with a gang operation: three of four things are taken](docs/menu-jobs.jpg)

**Missables:** what you can miss for good, by chapter, with a warning before it closes. Later chapters stay hidden until you reach them.

![The Missables page with chapter 1 open](docs/menu-missables.jpg)

**Clothing:** the stores and every piece, for Lucia and Jason.

![The Clothing page with a store and what is still missing there](docs/menu-clothing.jpg)

</details>

### Also in it

- **No story spoilers by default.** Missions are hidden and not tracked until you turn on **Story & Tasks** in the settings. Even then, missions you haven't done keep their names hidden until you reveal them.
- **Automatic ticks** wherever the game records what you found. [See which lists that covers](#what-ticks-itself-and-what-doesnt).
- **Ticks for each savegame.** Load another save and its own ticks come back.
- **Keyboard and controller**, with shortcuts you can change and the right button pictures.
- **Five languages:** English, Spanish, Romanian, German and Brazilian Portuguese. The mod follows the game's language, or the one you pick. Anything not translated shows in English.
- **Teleport** to an entry, if you want it. It's off, and out of sight, until you turn it on in the settings.
- **All 55 trophies**, search, a history of your sessions and six colour themes.

## What you need

| | |
|---|---|
| Game | GTA VI, version **1.0.2.1** |
| Script extender | **[VISE](https://github.com/letilav0/VISE) 1.0.1 or newer**, installed in your mod loader. **1.1.0 is recommended**, because this version was only tested on it |
| System | Windows 10 or 11, and about 60 MB of space |

**Which mod loader?** The mod needs VISE, not one particular loader. It has only been proven to work on **Vodka-continued with game version 1.0.2.1**. The installer accepts any mod loader folder that has `vise_core.dll` and a `scripts` folder in it, but other loaders are untested. ViceHook does not replace VISE.

**CompletionistVI can't run next to this mod.** The installer replaces it and keeps a copy.

## Install

1. Install VISE in your mod loader if you don't have it yet, and start the game once to check that it works.
2. Close the game.
3. Download **LeonidaCollectibles.zip** from the [latest release](https://github.com/GiggleX/LeonidaCollectibles/releases/latest).
4. Unzip it anywhere and double-click `install.bat`.
5. Start the game and press **F3**, or **R3 + D-pad down** on a controller.

The installer looks for your mod loader and your game, and asks for the folder if it can't find one. If VISE is missing, it says so and changes nothing. If your VISE lacks something the mod needs, the mod tells you when the game starts. It has only been tried on one PC so far, so please [report it](#report-a-problem) if it doesn't work on yours.

**Where do the pictures come from?** The zip contains no pictures from the game. The installer takes them, and the descriptions of the vehicles, out of your own copy, and only reads the game's files. Please don't share a folder that has them in it.

<!-- add-on: start -->
## Optional: mouse and update notice

The mod works fully with keyboard and controller. If you also want one of these, there is a small add-on:

- **Mouse in the F3 menu:** point, click and scroll. The camera stays still while the menu is open.
- **Update notice:** a message in the game when a new version is out.

**Install:** install the mod first. Then download **Optional-Mouse-Addon** from the [latest release](https://github.com/GiggleX/LeonidaCollectibles/releases/latest), close the game, unzip it and run its `install.bat`. It needs VISE **1.1.0** or newer and stays off on any game version other than 1.0.2.1. Its `uninstall.bat` takes it out again.

**Does it go online?** Only to ask GitHub for the number of the newest version, when the game starts and every 30 minutes. It sends no data about you, though GitHub sees your IP address, as with any website. It downloads and installs nothing. A switch in the mod's settings turns this off, and then it doesn't go online at all.

**Your antivirus may flag it.** It's a new, unsigned file that reads the mouse and goes online, and some programs are wary of that. If yours blocks it, leave it out. The mod loses nothing but these two extras. You can read the [source](addon) and build the file yourself.

The add-on has the same licence as the mod and uses the VISE SDK (MIT).
<!-- add-on: end -->

## How to use it

### In the menu

| | Keyboard | Xbox | PlayStation |
|---|---|---|---|
| Move | Arrow keys | D-pad | D-pad |
| Previous / next page | Q / E | LB / RB | L1 / R1 |
| Open a list, set a route | Enter | A | Cross |
| Tick or untick an entry, start a tour on a list | Space | X | Square |
| Go to the nearest one | F | Y | Triangle |
| Put a list on the map, or take it off | M | LT | L2 |
| To find / Found / All | V | View | Share |
| Next place, if an entry has several | N | RS | R3 |
| Trading cards: by set or all. Vehicles: category and sorting | G | RS | R3 |
| Reveal a hidden mission (press twice) | R | RS | R3 |
| Show a safe code | C | LS | L3 |
| Back, close | Backspace | B | Circle |

The bottom of the menu always shows what the buttons do at that moment. You can change them under **Settings > Keybinds**, except moving, opening, back and the page buttons. If two clash, the lower one is marked and stays off until you pick another. LT and RT only work in a vehicle while it stands still.

### On the open map

| | Keyboard | Controller |
|---|---|---|
| Tick what the card shows, or take the tick away | Y, then Y again | Y, then Y again |
| Cards on and off | H | Hold Y |
| The mod's icons on and off | J | Both sticks pressed in (L3 + R3) |

If a card says "The game ticks this one itself", there is nothing for you to do.

### Good to know

- **Nearest one without the menu:** press **R3 + D-pad up**. Press it again for the next one.
- **Installed the mod late in the game?** Most lists pick up what you found before. [Some don't](#found-before-you-installed-the-mod).
- **A round "!" next to a list** means that the game's count and the ticks differ. Pick the list to see both numbers, and what you can do.
- **Want to search for yourself?** **Hint Area** in the settings shows a circle of 5 to 150 m instead of the exact spot.
- **Missables warnings** come when something is about to close. **Missables: Warning** in the settings sets how early, or turns them off. While missions are hidden, the warning doesn't name them.
- **Prefer the old, narrow menu?** It's still there under **Settings > Menu Layout**. **Menu Pages** hides pages you don't need and changes their order.

## What ticks itself, and what doesn't

The mod can only tick what the game records. For some things the game remembers each item, for some only a total, and for some nothing at all.

| How it works | Lists |
|---|---|
| **Ticks itself** | Trading cards¹, gold doubloons¹, Ocio wreck, hoops, WAiNK locations, underwater finds, street art, magazines, No Flusher tags, 1010 murals, gang operations, drug labs, Kitty Litter labs, all stunts, meditation spots, race challenges, drone trials, shooting ranges¹, luxury watches³, playlists³, vehicles, standout vehicles², weapons, weapon variants, animals, fish, Bret's decks |
| **Only when the numbers agree** | Bank jobs, payday loan jobs, smash 'n' grabs. The game remembers that you robbed a place, but only counts it once you took everything |
| **Only while you play with the mod** | Flamingos, meteorites, gym memberships. When the game's count goes up, the mod ticks the closest one near you |
| **By hand, with the game's own total** | Stick ups, races won, pool, mini golf, video games |
| **By hand** | Books and comics, secrets and easter eggs, safes, SCOOP containers, book swaps, towable ATMs, garages, Kenton's dive sites, Wyman's cars, Kirk's effigies |
| **Some of each** | Missables: 37 of the 94 tick themselves, 2 more only while you play with the mod, and the rest you tick by hand |
| **Ticks itself, for each character** | Clothing. You can't tick it by hand |

¹ Except for two cards, one doubloon and four shooting ranges.<br>
² Except for 15 that the mod can't tell apart for sure. They only tick while you play with the mod, and Bret's Rebel is always ticked by hand.<br>
³ A watch or playlist that you can find in several places counts once.

### Found before you installed the mod

**Flamingos, meteorites, gym memberships and up to 15 standout vehicles** you already found still show as open, because the mod can't tell which ones they were. The game's own total next to them is right. Tick those by hand.

Lists that need a tick by hand start empty too.

### What to expect

- **Flamingos** tick at the closest spot when the game counts a new one. If the wrong one is ticked, correct it by hand and please report it.
- **Jobs:** what has to be taken comes from guides, and what you have taken comes from your save. Where guides disagree, the entry says "not certain". For stick ups, most cards show whether you have robbed the store, but you tick them by hand, because it isn't clear yet when one counts.
- **Missables:** 23 of the 94 are marked "Not certain", and countdowns can be approximate, because the story isn't played in a strict order. Don't rely on the page alone for something you really want.
- **Clothing:** the game only shows the wardrobe of the character you are playing. The other one shows "?" until you have played them once with the mod. A store leaves the map once both own everything it sells.
- **Savegames:** ticks made by hand are kept for each manual save. The autosave is one shared slot, so use manual saves if you have several playthroughs. The mod never writes to your savegames.

## Known issues and limits

- **Starting a new game can keep old ticks.** Ticks that the mod keeps itself can carry over from your earlier game: Wyman's Cars, missables, everything you ticked by hand, and things ticked because you were close, such as flamingos. What the game records itself starts fresh. Until the next update fixes this, let the new game save once, then untick them by hand in the F3 menu. If you do it before that save, your earlier game can lose those ticks too.
- The stats of standout vehicles say **TBD**. The real numbers come in a later version.
- Which bank has the eighth vault isn't certain. **Vaults Hit** lists two candidates and says so.
- Meteorites are probable spots from the map data, not confirmed ones.
- Some entries have no known place, such as ordinary vehicles and weapons, the Assassin Nipper .38 and the Revolutionary Azure. They have no icon on the map.
- Spanish and Romanian are less complete than the other languages.

## Update and uninstall

**Update:** close the game and double-click `update.bat`. It gets the newest version from this page's releases, checks the download and installs it. Your ticks and settings stay. It only goes online when you run it.

**Coming from 1.0.0?** That version has no `update.bat` yet. Download the new zip and run its `install.bat` once.

**Uninstall:** double-click `uninstall.bat`. It removes only this mod's files. Your ticks stay in `scripts\.data\completionist.json`.

**Back to CompletionistVI:** your old version is in `completionist_backup` in your mod loader's folder. Uninstall this mod, then copy the files from there back into `scripts`.

**Your own missables:** you can edit `scripts\lib\completionist_missables.luau` with a text editor. An update replaces it, so keep a copy.

## Report a problem

1. Open the menu, go to **Settings** and choose **Report a Problem**. This adds details to `vise.log`.
2. [Open an issue](https://github.com/GiggleX/LeonidaCollectibles/issues) with that file, your mod loader, your VISE version and what you were doing.

Look through `vise.log` before you post it, because it can contain folder names from your PC.

## Build it yourself

The scripts that make the mod are in `tools`, and its tests are in `tests`. [BUILDING.md](BUILDING.md) explains how to use them.

## Credits and licence

Based on Save Garage by NotHGM (https://github.com/NotHGM/save-garage)

This is not Save Garage, not an official version of it, and not made, checked or supported by NotHGM. It uses its item codes and its names of the clothes.

| Part | By | Licence |
|---|---|---|
| The mod this one is built on: [CompletionistVI](https://github.com/bigFloofster/CompletionistVI) 1.6.0 | bigFloofster | MIT |
| Codes of the items, robberies, races, vehicles and animals; how the game marks what was taken at a job; names of the clothes, watches and optional tasks: [Save Garage](https://github.com/NotHGM/save-garage) | NotHGM | GPL-3.0 with additional terms |
| Reading the map's camera, and the names the game uses for race challenges, shooting ranges and drone races: [Leonida-Map-Tracker](https://github.com/dimouch-design/Leonida-Map-Tracker) | LeonidaInteractiveMap contributors | MIT |
| Clues, many places, the sets of the standout vehicles, which banks have a vault, and the names of the playlists, shortened, safe codes masked: [Open GTA 6 Map](https://github.com/fbritoferreira/gta6) | fbritoferreira | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |
| Places of the doubloons, as in Save Garage's map: [GTAVIMap](https://jeanropke.github.io/GTAVIMap/) | jeanropke | its data may be reused, subject to the rights of the game's owners |
| Which animal has which picture, the order of the story, and how teleport waits for the place to load: [VISE](https://github.com/letilav0/VISE) | letilav0 | MIT |
| Starting point of the missables page: [GTA 6 all missables guide](https://www.reddit.com/r/grandtheftauto/comments/1ytprkb/gta_6_all_missables_guide/) on Reddit, written anew and added to. That guide credits its upgrade route to Gatabud on YouTube | the author of that post | list of facts, no text taken over |
| Reading the game's picture file: [bcpack-rs](https://github.com/Ahmet-Dedeler/bcpack-rs); silicon-rans | Ahmet Dedeler; Microsoft | MIT |

The places of the hoops and the sets of the standout vehicles were read from the game's own files. Which of the game's pictures belongs to which entry was first worked out by comparing them with the gallery of LootGoblin Tracker by [Matotoru](https://github.com/Matotoru). None of its pictures, texts or places are in here.

Leonida Collectibles as a whole is under the **GNU General Public License, version 3** ([LICENSE.txt](LICENSE.txt)). You may share and change it under the same licence, with `LICENSE.txt`, [CREDITS.md](CREDITS.md) and the `licenses` folder kept with it. It comes with no warranty.

What gang operations need was put together from several players' guides: facts only, no text taken over.

The pictures and descriptions the installer takes out of your game, and the game shown in the screenshots, are © Rockstar Games. This mod is not made or endorsed by Rockstar Games or Take-Two Interactive.
