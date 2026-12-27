# Changes

Versions look like 1.2.3. The last number goes up for fixes, the middle one for new lists or features, and the first one when an update can't keep your ticks or settings.

## 1.1.0

The F3 menu is new from the ground up, the map cards show more, and jobs tell you what you still have to take.

**Coming from 1.0.0:** close the game, download `LeonidaCollectibles.zip` below, unzip it and run `install.bat` once. Your ticks and settings stay. From now on, `update.bat` gets new versions for you.

### New

- **New F3 menu** with lists, entries and details side by side, pictures, and button pictures for your controller. Ten clear tabs replace the old pages. The narrow menu is still there under **Settings > Menu Layout**.
- **Vehicles to look up:** pictures, categories, sorting, and the game's own descriptions and ratings.
- **Green and gold:** every list shows what counts for 100% and what is left for everything.
- **What Next** shows your overall progress and the lists that are almost done.
- **Jobs show what to take:** gang operations, bank jobs, payday loan jobs and smash 'n' grabs list what each place needs to count as completed, and what you already have. Where guides disagree, it says so.
- **New map cards** with icons, progress and facts. Clothing stores show what is missing by kind.
- **Trading cards by set**, with the progress of each set.
- **No story spoilers:** missions are hidden and not tracked until you turn on **Story & Tasks** in the settings.
- **"Also near this place":** what else you still need close to the entry you picked.
- **Why do the counts differ?** A round "!" marks lists where the game's count and the ticks don't match. Pick the list to see both numbers and what you can do.
- **Keybinds:** the shortcuts of the menu and the map can be changed, with a warning when two clash.
- **Language** is a setting now and follows the game by default.
- **Hide the mod's icons** on the open map: press both sticks in, or J on the keyboard.
- **Teleport**, off until you turn it on in the settings.
- **`update.bat`** gets the newest version, checks the download and installs it.

<!-- add-on: start -->
### Optional add-on

`Optional-Mouse-Addon-1.0.0.zip` brings the **mouse to the F3 menu** and a **notice when a new version is out**. The mod works fully without it. It needs VISE 1.1.0 or newer.

It asks GitHub for the newest version number and nothing else, and a switch in the settings turns that off. Your antivirus may flag it, because it's a new, unsigned file that reads the mouse and goes online. If that happens, just leave it out. [More about it](https://github.com/GiggleX/LeonidaCollectibles#optional-mouse-and-update-notice)
<!-- add-on: end -->

### Changed

- **Some keys are different**, because left and right now move through the entries. List on the map: M or LT. Safe code: C or LS. Enter or A on an entry sets a route, Space or X ticks it.
- **Many more standout vehicles tick themselves:** only 15 are left that the mod can't tell apart for sure. It was 78.
- **Luxury watches and playlists tick themselves**, also those you found before. The same one in several places counts once.
- Things you find leave the map after about 1 to 2 seconds instead of 5 to 15.

### Fixed

- **LB + RB** opened a page with this mod on it, so you couldn't use it in the loadout wheel.
- Hover cards and map shortcuts stopped working after the map had been open for a while, because the mod ran out of memory.
- With several savegames, ticks made by hand could go to the wrong one.
- Cards on the map said that the game ticks things you have to tick yourself, such as flamingos.
- Vaults only count as taken by the game's own mark for the vault, and **Vaults Hit** only lists banks that have one. For the eighth, there are two candidates marked as not certain.
- `uninstall.bat` now removes every file of the mod.
- One press of a button is one step in the menu. On a controller it was sometimes two, above all in a vehicle.
- The game no longer reacts to the buttons you use while the menu is open. Walking, driving and looking around still work.
- D-pad left no longer switches a list on the map.
- Cards on the map show the buttons of the device you use, also when you switch while the map is open.
- If your VISE lacks something the mod needs, the mod says so when the game starts.

### Known issue

- **Starting a new game can keep old ticks.** Ticks that the mod keeps itself can carry over from your earlier game: Wyman's Cars, missables, everything you ticked by hand, and things ticked because you were close, such as flamingos. What the game records itself starts fresh. Until the next update fixes this, let the new game save once, then untick them by hand in the F3 menu. If you do it before that save, your earlier game can lose those ticks too.

### Not in yet

- The stats of standout vehicles say TBD. The real numbers come in a later version.

## 1.0.0

The first public version.

- 52 lists of collectibles, activities and discoveries on the game's own map, with pictures and clues
- Automatic ticks wherever the game records what you found, kept for each savegame
- Clothing and shoe stores, with what Lucia and Jason still need from each
- Missables by chapter, with a warning before they close
- Routes, tours, search, trophies, and pages you can hide or move
