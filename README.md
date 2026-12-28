# Leonida Collectibles

![Leonida Collectibles, a single-player mod for GTA VI: icons on the game's own map, cards with pictures and clues, automatic tracking](docs/project-image.jpg)

Every collectible of GTA VI on the game's own map, with pictures and clues, ticked off as you find them: 57 lists with more than 4,000 entries. The menu shows what you still need for 100%, and what is left if you want everything.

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

The pictures on this page are from version 1.1. In 1.2 the menu is laid out differently: the categories are on the left, with their lists and entries next to them.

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

**Gold is everything the mod knows. Green is what the game wants for 100%.** Since 1.2 the menu shows one of the two at a time. Completionist Mode in the settings picks which: on, everything counts and the bars are gold. Off, they are green, and **Hide Extras** takes away the lists that 100% doesn't need.

![The Collectibles page: lists on the left, trading cards by set in the middle, the picked card with its clue on the right](docs/menu-collectibles.jpg)

- **Pictures, clues and distances** for what you pick, and what else you still need close to it.
- **Routes and tours.** Set a route to an entry, jump to the nearest one, or follow a tour through a list.
- **Search** is the first row of the menu. It looks through all lists, the missables and every piece of clothing.
- **Groups** for trading cards, vehicles, weapons, animals and watches. They open and close, or show as one list.

<details>
<summary><b>More pages: Vehicles & Weapons, Crime, Missables, Clothing</b></summary>

**Vehicles & Weapons:** vehicles, standout vehicles, weapons and weapon variants. Look up any vehicle with its picture and the game's own ratings, and sort them by speed or strength, for example. Animals and fish are under **Nature & Sea**. In 1.1 all of them were on one page, Discovery.

![The standout vehicles as pictures, on the Discovery page of version 1.1](docs/menu-discovery.jpg)

**Crime:** what each place needs before it counts as completed, and what you have already taken there. In 1.1 this page was called Jobs.

![A gang operation on the Jobs page of version 1.1: three of four things are taken](docs/menu-jobs.jpg)

**Missables:** 118 things you can miss for good, by chapter, with steps and a warning before each one closes. The **Timeline** shows what you can do now, and before which mission each thing is gone. Later chapters stay hidden until you reach them.

![The Missables page of version 1.1 with chapter 1 open](docs/menu-missables.jpg)

**Clothing:** the stores and every piece, for Lucia and Jason, from chapter 2 on.

![The Clothing page of version 1.1 with a store and what is still missing there](docs/menu-clothing.jpg)

</details>

### Also in it

- **No story spoilers by default.** Missions are hidden and not tracked until you turn on **Story & Tasks** in the settings. Even then, missions you haven't done keep their names hidden until you reveal them.
- **Mission details**, for the missions you can see: where they start, who plays, how they start, the time of day and tips.
- **Automatic ticks** wherever the game records what you found. [See which lists that covers](#what-ticks-itself-and-what-doesnt).
- **Ticks for each savegame.** Load another save and its own ticks come back.
- **Keyboard and controller**, with the right button pictures. Pick any key or button you like for each action.
- **Five languages:** English, Spanish, Romanian, German and Brazilian Portuguese. The mod follows the game's language, or the one you pick. Anything not translated shows in English, such as the texts of missions, missables and challenges.
- **Teleport** to an entry, if you want it. It's off, and out of sight, until you turn it on in the settings.
- **All 55 trophies**, a history of your sessions, six colour themes, and a menu size of 75, 100 or 125%.

## What you need

| | |
|---|---|
| Game | GTA VI, version **1.0.2.1** |
| Script extender | **[VISE](https://github.com/letilav0/VISE) 1.0.1 or newer** in your mod loader. If it is missing, [the installer can add it](#no-vise-yet). **1.1.0 is recommended**, because this version was only tested on it |
| System | Windows 10 or 11, and about 60 MB of space |

**Which mod loader?** The mod needs VISE, not one particular loader. It has only been proven to work on **Vodka-continued with game version 1.0.2.1**. The installer accepts any mod loader folder that has `vise_core.dll` and a `scripts` folder in it, but other loaders are untested. ViceHook does not replace VISE.

**CompletionistVI can't run next to this mod.** The installer replaces it and keeps a copy.

## Install

1. Close the game.
2. Download **LeonidaCollectibles.zip** from the [latest release](https://github.com/GiggleX/LeonidaCollectibles/releases/latest).
3. Unzip it anywhere and double-click `install.bat`.
4. Start the game and press **F3**, or **R3 + D-pad down** on a controller.

The installer looks for your mod loader and your game, and asks for the folder if it can't find one. If it finds several mod loaders, it asks which one you play with. If your VISE lacks something the mod needs, the mod tells you when the game starts. It has only been tried on one PC so far, so please [report it](#report-a-problem) if it doesn't work on yours.

**Where do the pictures come from?** The zip contains no pictures from the game. The installer takes them, and the descriptions of the vehicles, out of your own copy, and only reads the game's files. Please don't share a folder that has them in it.

### No VISE yet?

**This part is experimental.** If your mod loader has no VISE, `install.bat` offers to install it, and asks before it does anything. It downloads the newest version from [VISE's own page](https://github.com/letilav0/VISE/releases), checks the download and runs VISE's own installer. This was only tried in test folders so far, and there are many mod loaders. If it doesn't work with yours, install VISE yourself and run `install.bat` again.

<!-- add-on: start -->
## Optional: mouse and update notice

The mod works fully with keyboard and controller. If you also want one of these, there is a small add-on:

- **Mouse in the F3 menu:** point, click and scroll. The camera stays still while the menu is open.
- **Update notice:** a message in the game when a new version is out.
- **Copy a link:** some missables have a link to a guide. One key copies it, so that you can paste it into your browser.

**Install:** install the mod first. Then download **Optional-Mouse-Addon** from the [latest release](https://github.com/GiggleX/LeonidaCollectibles/releases/latest), close the game, unzip it and run its `install.bat`. It needs VISE **1.1.0** or newer. Its `uninstall.bat` takes it out again.

**Have the add-on from 1.1 already?** Get the new one, 1.1.0, for copying links. `update.bat` only updates the mod, so install the add-on again yourself.

**Does it go online?** Only to ask GitHub for the number of the newest version, when the game starts and every 30 minutes. It sends no data about you, though GitHub sees your IP address, as with any website. It downloads and installs nothing. A switch in the mod's settings turns this off. Then it only goes online when you press the button that looks for a newer version.

**Your antivirus may flag it.** It's a new, unsigned file that reads the mouse, copies links and goes online, and some programs are wary of that. If yours blocks it, leave it out. The mod loses nothing but these three extras. The add-on never reads your clipboard. You can read the [source](addon) and build the file yourself.

The add-on has the same licence as the mod and uses the VISE SDK (MIT).
<!-- add-on: end -->

## How to use it

### In the menu

| | Keyboard | Xbox | PlayStation |
|---|---|---|---|
| Move | Arrow keys | D-pad | D-pad |
| Another category | Q / E | LB / RB | L1 / R1 |
| Open a list, set a route | Enter | A | Cross |
| Tick or untick an entry, start a tour on a list | Space | X | Square |
| Go to the nearest one | F | Y | Triangle |
| Put a list on the map, or take it off | M | LT | L2 |
| To find / Found / All | V | View | Share |
| Search, in the first column | Space | X | Square |
| Next place, if an entry has several | N | RS | R3 |
| Groups, or all in one list. Vehicles: category and sorting | G | RS | R3 |
| Reveal a hidden mission (press twice) | R | RS | R3 |
| Show a safe code | C | LS | L3 |
| Copy the link to a guide (needs the add-on) | L | RS | R3 |
| Back, close | Backspace | B | Circle |

The bottom of the menu always shows what the buttons do at that moment. You can change them under **Settings > Keybinds**, except moving, opening, back and the category buttons: pick an action, then press the key or button you want. F4, F5, F6 and F8 to F11 can't be used. If two clash, the lower one is marked and stays off until you pick another. LT and RT only work in a vehicle while it stands still.

### On the open map

| | Keyboard | Controller |
|---|---|---|
| Tick what the card shows, or take the tick away | Y, then Y again | Y, then Y again |
| Cards on and off | H | Hold Y |
| The mod's icons on and off | J | Both sticks pressed in (L3 + R3) |

With **Teleport** on in the settings, T or X on a card takes you there: press it twice, then close the map.

If a card says "The game ticks this one itself", there is nothing for you to do.

### Good to know

- **Nearest one without the menu:** press **R3 + D-pad up**. Press it again for the next one.
- **Installed the mod late in the game?** Most lists pick up what you found before. [Some don't](#found-before-you-installed-the-mod).
- **Does F3 clash with something else?** You can also change every key before you start the game, in `scripts\lib\completionist_keys.luau` in your mod loader's folder. Updates leave that file alone.
- **What does that sign mean?** The **Menu Guide**, the first entry of the settings, explains the colours and signs.
- **A round "!" next to a list** means that the game's count and the ticks differ. Pick the list to see both numbers, and what you can do.
- **Want to search for yourself?** **Hint Area** in the settings shows a circle of 5 to 150 m instead of the exact spot.
- **Missables warnings** come when something is about to close. **Missables: Warning** in the settings sets how early, or turns them off. While missions are hidden, the warning doesn't name them.
- **Menu Pages** in the settings hides pages you don't need and changes their order. **Reset Settings** puts everything back to default and leaves your ticks alone.

## What ticks itself, and what doesn't

The mod can only tick what the game records. For some things the game remembers each item, for some only a total, and for some nothing at all.

| How it works | Lists |
|---|---|
| **Ticks itself** | Trading cards, flamingos, hoops, gold doubloons¹, WAiNK locations and the other posters, street art, playlists², luxury watches², styles, magazines and books³, underwater finds, all stunts, race challenges, drone trials, meditation spots, gang operations, banks, vaults, payday loans, smash 'n' grabs, stick ups, drive-throughs, book swaps, garages, vehicles, standout vehicles, weapons, weapon variants, animals, fish |
| **Ticks itself while the numbers add up** | Races, challenges, video games, pool, mini golf, messages in a bottle, meteorites. If the single ones don't add up to the game's own total, the mod doesn't guess. The menu says so, and you tick them by hand. For meteorites, it then ticks the closest one when the total goes up |
| **Once complete** | Kenton's dive sites, when you have all treasures of a wreck. Wyman's cars, when you have all places of a car |
| **Some of each** | Missables: 78 of the 118. Gym memberships: 8 of the 10. Shooting ranges: the 12 with medals. Meteorites: 297 of the 311 can be told apart. SCOOP containers: when you open them |
| **By hand** | Safes, towable ATMs, arcade machines, Kirk's effigies, secrets and easter eggs, 40 missables |
| **Ticks itself, for each character** | Clothing. You can't tick it by hand |

¹ While you play. For the ones from before, see below.<br>
² A watch or playlist that you can find in several places counts once.<br>
³ By title. One that lies in several places counts once.

### Found before you installed the mod

Nearly everything in the first three rows also ticks what you found before. The exceptions:

- **Gold doubloons:** in the save we tried, the game counted six, but didn't say which. If the game's total is higher than your ticks, tick the missing ones by hand.
- **SCOOP containers** you opened before only tick if the game still has them in its list. Look through the rest yourself.
- **Lists that need a tick by hand** start empty.

### What to expect

- **You can't tick everything by hand any more.** Entries that surely tick themselves are locked, because a wrong tick would hide what is still missing. If you want to tick them anyway, turn on **Manual Ticks** in the settings.
- **Wrong ticks can go away.** While Manual Ticks is off, the mod compares the ticks you made by hand with the game, after loading and every few minutes. If the game says twice that you don't have something, that tick goes. The mod keeps a copy of your ticks first, and `vise.log` names each one.
- **Missables:** 26 of the 78 that tick themselves say "Ticked, but not certain", because nobody has seen that work in the game yet. If one is wrong, take the tick away and the mod won't set it again. 51 entries are marked as uncertain in what they say, and countdowns can be approximate, because the story isn't played in a strict order. Don't rely on the page alone for something you really want.
- **Not seen in the game yet:** messages in a bottle, pool and mini golf should tick themselves, but nobody has watched them do it.
- **Jobs:** what has to be taken comes from guides, and what you have taken comes from your save. Where guides disagree, the entry says "not certain".
- **Clothing:** the game only shows the wardrobe of the character you are playing. The other one shows "?" until you have played them once with the mod. A store leaves the map once both own everything it sells.
- **Savegames:** ticks made by hand are kept for each manual save. The autosave is one shared slot, so use manual saves if you have several playthroughs. The mod never writes to your savegames.

## Known issues and limits

- **An empty black box** can show next to the icon under the cursor on the map while the mod's cards are on. It only looks wrong. **H**, or holding **Y** on a controller, turns the cards off.
- **Homestead can leave the mouse unable to turn the camera.** After you open and close Homestead, press **F6** once to fix it. F6 is the mouse lock of Vodka Continued, and Homestead can leave it off. This was seen with Homestead 0.5.0. It seems to come from Homestead itself, not from this mod, and has been reported to its author.
- **Typing in the search** with a keyboard is experimental. Other mods also react to the keys you type.
- The stats of standout vehicles say **TBD**. The real numbers come in a later version.
- Some entries have no known place, such as ordinary vehicles and weapons, the Assassin Nipper .38 and the Revolutionary Azure. They have no icon on the map.
- Spanish and Romanian are less complete than the other languages.

## Update and uninstall

**Update:** close the game and double-click `update.bat`. It gets the newest version from this page's releases, checks the download and installs it. Your ticks and settings stay. It only goes online when you run it.

**Two menus on one key?** `install.bat` and `update.bat` look for other copies of this mod and offer to move them to `completionist_backup`. Nothing is deleted.

**Coming from 1.0.0?** That version has no `update.bat` yet. Download the new zip and run its `install.bat` once.

**Uninstall:** double-click `uninstall.bat`. It removes only this mod's files. Your ticks stay in `scripts\.data\completionist.json`, and your keys in `scripts\lib\completionist_keys.luau`.

**Back to CompletionistVI:** your old version is in `completionist_backup` in your mod loader's folder. Uninstall this mod, then copy the files from there back into `scripts`.

**Your own missables:** you can edit `scripts\lib\completionist_missables.luau` with a text editor. An update replaces it, so keep a copy.

## Report a problem

1. Open the menu, go to **Settings** and choose **Report a Problem**. This adds details to `vise.log`.
2. Close the game and double-click `report.bat` in the folder you installed the mod from. It puts your newest save, `vise.log` and the mod's own files into one zip.
3. [Open an issue](https://github.com/GiggleX/LeonidaCollectibles/issues) and say what is wrong, which mod loader and VISE version you use, and what you were doing. Add the zip if you like.

**Issues on GitHub are public,** and so is every file you add. Whoever has your save can probably play on from it. `report.bat` explains each file and lets you leave it out. It sends nothing itself, and a report without the zip helps too.

## Build it yourself

The scripts that make the mod are in `tools`, and its tests are in `tests`. [BUILDING.md](BUILDING.md) explains how to use them.

## Credits and licence

Based on Save Garage by NotHGM (https://github.com/NotHGM/save-garage)

This is not Save Garage, not an official version of it, and not made, checked or supported by NotHGM. It uses its item codes and its names of the clothes.

| Part | By | Licence |
|---|---|---|
| The mod this one is built on: [CompletionistVI](https://github.com/bigFloofster/CompletionistVI) 1.6.0 | bigFloofster | MIT |
| Codes of the items, robberies, races, vehicles and animals; how the game marks what was taken at a gang operation, bank or store; names of the clothes, watches and optional tasks: [Save Garage](https://github.com/NotHGM/save-garage) | NotHGM | GPL-3.0 with additional terms |
| Reading the map's camera, and the names the game uses for race challenges, shooting ranges and drone races: [Leonida-Map-Tracker](https://github.com/dimouch-design/Leonida-Map-Tracker) | LeonidaInteractiveMap contributors | MIT |
| Clues, many places, the sets of the standout vehicles, which banks have a vault, and the names of the playlists, shortened, safe codes masked: [Open GTA 6 Map](https://github.com/fbritoferreira/gta6) | fbritoferreira | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |
| Codes of the treasures, books, book swaps, messages in a bottle, races, challenges, pool, mini golf, video games and 15 standout vehicles; names of the races and challenges; which book has which code: [GTA-VI-Save-Library](https://github.com/whiteshark-1975/GTA-VI-Save-Library) | whiteshark-1975 | GPL-3.0 |
| Places of the doubloons, two of the books and the Backroom Weed Front, as in Save Garage's map: [GTAVIMap](https://jeanropke.github.io/GTAVIMap/) | jeanropke | its data may be reused, subject to the rights of the game's owners |
| Which animal has which picture, the order of the story, and how teleport waits for the place to load: [VISE](https://github.com/letilav0/VISE) | letilav0 | MIT |
| Starting point of the missables page: [GTA 6 all missables guide](https://www.reddit.com/r/grandtheftauto/comments/1ytprkb/gta_6_all_missables_guide/) on Reddit, written anew and added to. That guide credits its upgrade route to Gatabud on YouTube | the author of that post | list of facts, no text taken over |
| Some of the places in VISE and CompletionistVI trace back to it: [gta6-runtime-hashes](https://github.com/shyncf-source/gta6-runtime-hashes) | shyncf-source | "Shared for modding research", credit welcome |
| Reading the game's picture file: [bcpack-rs](https://github.com/Ahmet-Dedeler/bcpack-rs); silicon-rans | Ahmet Dedeler; Microsoft | MIT |

The places of the flamingos and meteorites with their codes, the places of the hoops, the messages in a bottle, the races and 12 arcade machines, and the sets of the standout vehicles were read from the game's own files. Which of the game's pictures belongs to which entry was first worked out by comparing them with the gallery of LootGoblin Tracker by [Matotoru](https://github.com/Matotoru). None of its pictures, texts or places are in here.

Leonida Collectibles as a whole is under the **GNU General Public License, version 3** ([LICENSE.txt](LICENSE.txt)). You may share and change it under the same licence, with `LICENSE.txt`, [CREDITS.md](CREDITS.md) and the `licenses` folder kept with it. It comes with no warranty.

What gang operations need, where and how missions start, and the later missables were put together from several players' guides and gta.wiki: facts only, no text taken over.

The pictures and descriptions the installer takes out of your game, and the game shown in the screenshots, are © Rockstar Games. This mod is not made or endorsed by Rockstar Games or Take-Two Interactive.
