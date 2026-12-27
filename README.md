# Leonida Collectibles

Every collectible of GTA VI on the game's own map, with pictures and clues, ticked off as you find them.

A single-player mod for the PC version, built on [CompletionistVI](https://github.com/bigFloofster/CompletionistVI) by bigFloofster.

![The game's map with collectible icons in several colours, and a hover card with the picture and clue of a trading card](docs/map.jpg)

## Contents

- [Features](#features)
- [What you need](#what-you-need)
- [Install](#install)
- [Tutorial](#tutorial)
- [What ticks itself, and what doesn't](#what-ticks-itself-and-what-doesnt)
- [Known issues and limits](#known-issues-and-limits)
- [Update and uninstall](#update-and-uninstall)
- [Report a problem](#report-a-problem)
- [Build it yourself](#build-it-yourself)
- [Credits and licence](#credits-and-licence)

## Features

- **52 lists with more than 4,000 entries.** Trading cards, flamingos, hoops, doubloons, WAiNK locations, street art, stunt jumps, robberies, vehicles, weapons, animals, safes and more.
- **Icons on the game's own map.** Each list has its own icon, and you can change its colour. Collectibles you still need also appear on the minimap when you get close.
- **Hover cards.** Point at an icon on the map to see its picture and clue, and tick it right there.
- **Automatic ticks** wherever the game records what you found. [See which lists that covers](#what-ticks-itself-and-what-doesnt).
- **Missables page.** 94 things you can miss for good, by chapter, with a countdown in story missions and a warning before they close. Later chapters stay hidden until you reach them.
- **What Next page.** What still counts for 100%, closest to done first.
- **Routes and tours.** Go to the nearest spot, or follow a tour of 5 to 20 stops.
- **Trophies page.** All 55 trophies. The ones the game keeps a count for fill in by themselves.
- **Ticks for each savegame.** Load another save and its own ticks come back.
- **Extras.** Search, a session history, an optional progress box on the screen and six menu themes.
- **Five languages.** English, Spanish, Romanian, German and Brazilian Portuguese. Spanish and Romanian are less complete. Anything not translated shows in English.
- **Keyboard and controller**, with shortcuts you can change.
- **Clothing and shoe stores.** 68 clothing stores and 17 shoe stores on the map. A store's icon goes away once Jason and Lucia both own everything it sells. The hover card shows a count for each of them and the first missing pieces. 20 gun stores and 69 small shops can be turned on too.
- **Clothing page.** Every piece in the F3 menu, with the closest store that sells it.
- **Your own menu.** Hide the pages of the F3 menu you don't need, and change their order.

## What you need

| | |
|---|---|
| Game | GTA VI, version **1.0.2.1** |
| Script extender | **[VISE](https://github.com/letilav0/VISE) 1.0.1 or newer**, installed in your mod loader |
| System | Windows 10 or 11, and about 50 MB of space |

**Which mod loader?** The mod needs VISE, not one particular loader. It has only been proven to work on **Vodka-continued with game version 1.0.2.1**. The installer accepts any mod loader folder that has `vise_core.dll` and a `scripts` folder in it, but other loaders are untested. ViceHook does not replace VISE.

**VISE 1.1.0** starts without errors with this mod, but has had much less testing than 1.0.1.

**CompletionistVI can't run next to this mod.** The installer replaces it and keeps a copy.

## Install

1. Install VISE in your mod loader if you don't have it yet, and start the game once to check that it works.
2. Close the game.
3. Download the latest zip from the [Releases page](https://github.com/GiggleX/LeonidaCollectibles/releases).
4. Unzip it anywhere and double-click `install.bat`.
5. Start the game and press **F3**, or **R3 + D-pad down** on a controller.

The installer looks for your mod loader and your game, and asks for the folder if it can't find one. It takes about half a minute. If VISE is missing, it says so and changes nothing. It has only been tried on one PC so far, so please [report it](#report-a-problem) if it doesn't work on yours.

**Where do the pictures come from?** The mod's zip contains no pictures from the game. The installer takes them out of your own copy, and only reads the game's files. Please don't share a folder that has these pictures in it.

## Tutorial

### 1. Open the menu

Press **F3** or **R3 + D-pad down**. You start on **What Next**, which shows what still counts for 100%.

| In the menu | Keyboard | Xbox controller | PlayStation controller |
|---|---|---|---|
| Move | Arrow keys | D-pad | D-pad |
| Previous / next page | Q / E | LB / RB | L1 / R1 |
| Open, choose, set a route | Enter | A | Cross |
| Back, close | Backspace | B | Circle |
| On a list: start a tour. On an entry: tick it | Space | X | Square |
| Go to the nearest one | F | Y | Triangle |
| Put a list on the map, or take it off | Left | D-pad left | D-pad left |
| Show a safe code or an exact spot | Right | D-pad right | D-pad right |

The bottom of the menu always shows what the buttons do at that moment.

<img src="docs/exploration.jpg" alt="The Exploration page of the F3 menu, with the progress of each list" width="600">

The tabs at the top show an icon for each page, and the name of the open page is right below them.

**Too many pages?** Open **Menu Pages** on the Settings page. **Enter** hides or shows a page, **Left** and **Right** move it, and **F** brings back the default order. A hidden page only leaves the menu: its ticks, icons and warnings go on.

### 2. Put a list on the map

Pick a list, for example **Flamingos** on the Exploration page, and press **Left**. Open the game's map and its icons are there. On the first start, flamingos, magazines, trading cards, clothing stores and shoe stores are already on.

To choose what an open list shows, change **Show** at its top to **To find**, **Found** or **All**. Found ones are grey on the map.

**Everything for 100%** on the Map page shows the 200 closest spots that still count for 100%. **Clear the Map** takes all lists off again.

### 3. Use the hover cards

Open the map and move the cursor over an icon.

| On the open map | Keyboard | Controller |
|---|---|---|
| Tick what the card shows, or remove the tick | Y, then Y again to confirm | Y, then Y again to confirm |
| Hover cards on and off | H | Hold Y |
| All lists on and off | J | |

With the map closed, **R3 + D-pad right** also turns the hover cards on and off. If the card says "The game ticks this one itself", there is nothing for you to do.

The card of a store shows what Lucia and Jason still need from it:

![Hover card of a clothing store, with a count and the first missing pieces for Lucia and Jason](docs/clothing-store.jpg)

### 4. Go and find something

- Press **Enter** on an entry to set a route to it.
- With the menu closed, press **R3 + D-pad up** to go to the closest spot you still need. Press it again for the next one. You can also set a keyboard key for this on the Settings page.
- Press **Space** on a list to start a tour. When you find the spot you were sent to, the closest one of the same kind becomes the next destination. You can turn that off.

**Want to search for yourself?** Set **Hint Area** on the Map page to between 5 m and 150 m. Hidden things then only get a circle to search in.

### 5. Watch the missables

The **Missables** page sorts them by chapter, and **Closing Soon** shows what is about to close. "closes in 3" means three story missions from now.

A message warns you when something is about to close:

![The Closing soon message in the game: a mission is about 1 mission away, and what is still open before it](docs/closing-soon.jpg)

You get at most two messages for each closing mission: one when it is three missions away or closer, and one when it is next. They can show again after you load a save or restart the game. To change how early they come, or to turn them off, use **Missables: Warning** on the Settings page.

> **Spoilers:** later chapters stay hidden until you reach them. **Missables: Later Chapters** on the Settings page shows them all, and gives away parts of the story.

<img src="docs/missables.jpg" alt="The Missables page of the F3 menu, with chapter 1 open" width="600">

### 6. Tick what you found before

Lists that tick themselves pick up what you found before you installed the mod, except for flamingos and some standout vehicles. For the others, open the list, pick an entry and press **Space**, or use the hover card. The next section says which lists those are.

## What ticks itself, and what doesn't

The mod can only tick what the game records. For some things the game remembers each item, for some only a total, and for some nothing at all.

> **Installing with progress?** Flamingos you already found, and up to 78 standout vehicles, still show as open on the map and in their lists, because the mod can't tell which ones they were. The main count in the menu is the game's own number and is right, and the foot of the menu says how many were found before. Tick those by hand. The ones you find afterwards tick at the closest spot, which hasn't been tried in the game yet. If the mod can't tell which spot it was, it ticks none.

| How it works | Lists |
|---|---|
| **Ticks itself, item by item** | Trading cards¹, gold doubloons¹, Ocio wreck, hoops, WAiNK locations, underwater finds, street art, magazines, No Flusher tags, 1010 murals, gang operations, drug labs, Kitty Litter labs, stunt jumps, base jumps, bridges, knife flights, meditation spots, race challenges, drone trials, shooting ranges¹, vehicles, standout vehicles², weapons, weapon variants, animals, fish, Bret's decks |
| **Only when the numbers agree** | Bank jobs, payday loan jobs, smash 'n' grabs. The game remembers that you robbed a place, but only counts it once you took everything. The mod ticks them only when both numbers match. Otherwise the card says that you robbed it before, and you tick it by hand |
| **Only while you play with the mod** | Flamingos, luxury watches³, meteorites, gym memberships. The game keeps a count, but not one the mod can match to a place. When it goes up, the mod ticks the closest one, if you are near it. Tick the ones from before by hand |
| **By hand, with the game's own total on the page** | Stick ups, races won, pool, mini golf, arcade machines, playlists |
| **By hand** | Books and comics, secrets and easter eggs, safes, SCOOP containers, book swaps, towable ATMs, garages, Kenton's dive sites, Wyman's cars, Kirk's effigies |
| **Some tick themselves, the rest by hand** | Missables. See [Missables](#missables) for which ones |
| **Ticks itself, for each character** | Clothing. You can't tick it by hand. See [Clothing](#clothing) for the limits |

¹ Except for two cards, one doubloon and four shooting ranges.<br>
² 78 of the 280 only tick while you play with the mod: when the game counts one of a set, the mod ticks the closest vehicle of that set. Tick the ones from before by hand.<br>
³ The 8 watches in hideouts tick themselves.

The game's **Challenges** only show as a total. The game keeps no list of them that the mod can read.

### How reliable are the automatic ticks?

- **They can lag behind the game.** In an earlier version, compared with the game's own counts, hoops, WAiNK locations, underwater finds, fish, weapons, payday loan jobs and race challenges agreed. Gang operations, vehicles, animals and especially standout vehicles had some missing. Vehicles and animals were extended after that check and have not been counted again.
- **Flamingos and those 78 standout vehicles are the least tested.** If one is missing or the wrong one is ticked, correct it by hand and please report it.
- **Standout vehicles can be missing ticks even beyond those 78.** In one playthrough the game counted 155 and the mod ticked 133, so some with a code of their own may also show as not found. Which ones isn't known yet. Tick them by hand.
- **Icons go away with a slight delay.** After you pick something up, it takes a moment before its icon disappears. If an icon stays for good, please report it.
- **The number on a page can differ from the ticks in its list.** Where the game keeps a count, the page shows the game's number.

### Missables

- Of the 94 entries, **31 can tick themselves**. They include the chapter 1 errands, the lost drugs jobs, Dubious Provenance 2 and 3, and Bad Driver!.
- **8 more are standout vehicles that only tick while you play with the mod**, such as Yago's Elegy and the Beast Chino. If one stays open after you got it, tick it by hand. The other 55 are always by hand.
- **Missions to tick by hand:** Clock In, Clock Out, Ring the Bell!, Get Shirley's Rum, Steal the Scooter, This Is a Free Call From..., Race Against Yago, Attend Eddie Acosta's Party, Pool Day and Help Mattia.
- **23 are marked "Not certain"**: sources disagree, or nobody has checked.
- **Countdowns can be approximate.** The story isn't played in a strict order, so a "~" means about that many missions.
- **Don't rely on the page alone** for something you really want.

### Clothing

- **A store leaves the map** once Lucia and Jason both own everything it sells. Stores of the same brand can share one stock list.
- **It's a lot of clothes.** Stores sell 2,196 pieces for Lucia and 2,029 for Jason, and every colour counts separately.
- **One wardrobe at a time.** The game only shows the wardrobe of the character you are playing. The other one shows "?" until you have played them once with the mod.
- **8 pieces are locked until later in the story.** They still count, so a store that sells one stays on the map until then.
- **8 pieces are on a stock list, but the game doesn't offer them.** They don't count.
- **Pieces that no store sells** have a list of their own. Some of them may not be obtainable at all.

### Savegames

Ticks made by hand are kept for each manual save. **The autosave is one shared slot:** if you have several playthroughs, their autosaves share one set of these ticks. Use manual saves to keep them apart. The mod never writes to your savegames.

## Known issues and limits

- An empty black text box can show at an icon under a hover card.
- If the map flickers, set **Lists Show In** on the Map page to **Story row**.
- Meteorites are probable spots from the map data, not confirmed ones.
- Some entries have no known place, such as ordinary vehicles and weapons, the Assassin Nipper .38 and the Revolutionary Azure. You can tick them, but they have no icon on the map.
- Other game versions than 1.0.2.1 are untested, and a game update can break parts of the mod.

## Update and uninstall

**Update:** close the game and run the new `install.bat`. Your ticks and settings stay.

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
| Codes of the items, robberies, races, vehicles and animals, and names of the clothes: [Save Garage](https://github.com/NotHGM/save-garage) | NotHGM | GPL-3.0 with additional terms |
| Reading the map's camera, and the names the game uses for race challenges, shooting ranges and drone races: [Leonida-Map-Tracker](https://github.com/dimouch-design/Leonida-Map-Tracker) | LeonidaInteractiveMap contributors | MIT |
| Clues and many places, shortened, safe codes masked: [Open GTA 6 Map](https://github.com/fbritoferreira/gta6) | fbritoferreira | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |
| Places of the doubloons, as in Save Garage's map: [GTAVIMap](https://jeanropke.github.io/GTAVIMap/) | jeanropke | its data may be reused, subject to the rights of the game's owners |
| Which animal has which picture, and the order of the story: [VISE](https://github.com/letilav0/VISE) | letilav0 | MIT |
| Starting point of the missables page: [GTA 6 all missables guide](https://www.reddit.com/r/grandtheftauto/comments/1ytprkb/gta_6_all_missables_guide/) on Reddit, written anew and added to. That guide credits its upgrade route to Gatabud on YouTube | the author of that post | list of facts, no text taken over |
| Reading the game's picture file: [bcpack-rs](https://github.com/Ahmet-Dedeler/bcpack-rs); silicon-rans | Ahmet Dedeler; Microsoft | MIT |

The places of the hoops and the sets of the standout vehicles were read from the game's own files. Which of the game's pictures belongs to which entry was first worked out by comparing them with the gallery of LootGoblin Tracker by [Matotoru](https://github.com/Matotoru). None of its pictures, texts or places are in here.

Leonida Collectibles as a whole is under the **GNU General Public License, version 3** ([LICENSE.txt](LICENSE.txt)). You may share and change it under the same licence, with `LICENSE.txt`, [CREDITS.md](CREDITS.md) and the `licenses` folder kept with it. It comes with no warranty.

The pictures the installer takes out of your game, and the game shown in the screenshots, are © Rockstar Games. This mod is not made or endorsed by Rockstar Games or Take-Two Interactive.
