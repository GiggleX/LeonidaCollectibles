# Changes

Versions look like 1.2.3. The last number goes up for fixes, the middle one for new lists or features, and the first one when an update can't keep your marks or settings.

## 1.4.0

The mod now tracks everything the game requires for 100%, and covers the permanent collections beyond it for true completion. All lists can be on the map at the same time, and the mod needs less memory. Standout vehicles and weapon variants show their unique parts and ratings, the menu and the map cards have a new look, and the mod is available in Russian.

**To update:** close the game and run `update.bat` if you have 1.1.0 or newer, or the new `install.bat` from any version. What you collected, your settings and your keybinds are kept.

### Added

**Map**

- All lists can be on the map at the same time. The game can draw about 2,450 icons in total, including its own. When your lists have more places than that, places of the same list that are at most 100 m apart are combined into one marker, and its card lists them. Within 2 km of you, and on the minimap, every place keeps its own icon. What still doesn't fit is left out, the farthest first, and a message says so.
- **Settings > Map > Too Many Markers** turns the combining off. The farthest places are then left out instead.
- On a combined marker, N or a short press of X on the map goes to its next place. Both can be changed under **Settings > Keybinds**. If you already use X on the map for something else, another free button is chosen.
- **Higher Map Marker Limit** in **Settings > Map** raises the game's limit to 3,100 markers, so fewer are combined or left out. It is experimental and off by default, because it changes the game's limit in memory while the game starts, and it was only tested in short sessions. It needs the mod's add-on and a restart of the game, and is set separately for each launcher. If the game crashes with more than 2,400 markers on the map, the add-on turns the setting off at the next start.
- **Split Markers** in **Settings > Map** splits combined markers up while you zoom in on the open map, and joins them again when you zoom out. It is experimental and off by default, because it was only tested in Darner, in short sessions. It needs the mod's add-on, and **Circle Size** and **Hint Area** without circles.
- **Map markers** in the menu shows how many of the mod's markers are in use and how many there is room for. While markers are being placed, it says "Loading, please wait", and the count changes once at the end.
- **List all on map** turns all lists of a category on at once, or off again.
- Every category and list that can go on the map has a map sign behind its count. It is filled when the list is on the map, a bright outline when only a part of it is on, and a pale outline when it is off.
- **Stunts** can go on the map, all together or each of the four kinds.
- Cards and nearby messages say how far something is above or below you, for example "12 m above you", from a difference of about 5 m. This is left out where the exact height of a place isn't known.
- If memory runs short, a card with only the name is shown instead of none.

**Vehicles and weapons**

- Standout vehicles and weapon variants list each part that no shop sells, what it does to the ratings, and how that compares with the best part you can buy. Parts that only change the looks are listed separately.
- Standout vehicles have a warning that says which parts you shouldn't replace. Weapon variants can't be modified, so they have none.
- Ratings for the 240 standout vehicles that have any, with both overall ratings, and for weapons and weapon variants. A variant also shows how it differs from its normal gun. Values that aren't confirmed say "TBD".

**Lists and languages**

- **Fishing Spots** is a list of its own under Misc. Fish you caught there before can't be filled in.
- **Anyone can now translate the mod.** The texts are plain text files, so you need neither programming nor Git, and you can translate as little as one file. [How to contribute a translation](https://github.com/GiggleX/LeonidaCollectibles#translations)
- Russian, translated by neoskynet89.
- Names of vehicles, weapons, clothing, cards, missions, places and more are read from your own game, in every language the game comes in, even if the menu isn't translated to that language. The installer reads some of these names out of your game files, so run `install.bat` or `update.bat` once.
- Search finds both the English and the translated name.
- Translations can also cover descriptions, place names and clothing, and the number of languages is no longer limited.

**Installer**

- A first installer for Linux with PengVIn. It has not been tested on Linux.

### Changed

- In a new installation, a notice explains how to open the menu and stays on the screen until you do. It replaces the short welcome message.
- In a new installation, the warnings before a missable closes are off. You can turn them on with **Settings > Story & Missables > Missables: Warning**. If you update, your setting is kept.
- New look of the menu and the map cards, in all six color themes, with the mod's logo at the top left of the menu. The layout and the keys are the same.
- Messages and the progress box have the look of the menu.
- The mod no longer shows a message at the start when everything has loaded. If loading takes longer while you already play, it says "Loading, please wait".
- **Settings > Keybinds** says which controller buttons may not work on the open map, because the game uses them itself.
- The mod needs less memory. In tests outside the game, with 3,100 markers and everything on, it used at most about 13.2 MB of the 16 MB VISE allows. 1.3.0 needed up to 15.8 MB with 2,000 markers.
- If the menu can't be drawn, a message explains why and how to report it. The old, simple menu has been removed.
- Places, vehicles and other things you found are now "collected". Missions, races, stunts and trophies are "done". The setting for marking entries by hand is now called **Manually Mark as Collected**.
- **Gold Doubloons** and **Kenton's Treasures** are separate lines. Before, the doubloon line showed Kenton's treasures. The 99 doubloons don't count for 100%.
- Gyms, shooting ranges and Kirk's effigies are counted the way the game counts them. The effigies and Meteorites are now under Misc and don't count towards true completion.
- On a controller, teleporting from a map card now starts by holding X for about half a second instead of pressing it, because a short press goes to the next place of a combined marker. It still asks once more before it teleports, and Teleport is still off by default.
- The notes on where the standard weapons come from have been corrected. 11 of them say that every gun shop sells them. Both bats, the molotov and the Arras Flasher are random pickups that can't be bought. Both grenades and the sticky bomb are sold at Ammu-Nation and other gun shops.
- Planes, boats and bicycles among the standout vehicles say "No ratings in the game".
- The Rental Bus and one unnamed vehicle are listed under Transport Vehicles, and six vehicles moved to the category the game puts them in.
- More than 150 clues have clearer wording.
- In `report.bat`, you now type the numbers of the files you want to include. Before, the numbers were the files to leave out, which was easy to misread. Enter still includes all of them. It shows your choice before it makes the zip, and `-save.bin` in a file's name means that it is your savegame.
- `install.bat` finds Darner setups where VISE runs in the `native` folder, also when it has never run there.
- All occurrences of the word "tick" have been replaced. Tick.

### Fixed

- After a few teleports in a row, or with many markers on the map, the map cards could disappear until the map had been closed for a while.

  <details>
  <summary>Cause</summary>

  VISE allows a script 16 MB of memory. With many markers, the mod was close to that. VISE only frees memory while the map is closed, so with the map open, the mod had no room left and made no new cards. The mod now reads its lists from compact files, keeps less in memory, and has a smaller card for the case that memory still runs short. In a test outside the game, with every list on and everything collected, the card was there after each of 18 teleports.

  </details>

- With **Language** set to **Automatic**, the mod stayed in English in games set to another language.

  <details>
  <summary>Cause</summary>

  The game gives its language as a number. The mod expected a short name such as "de", so it recognized nothing and stayed in English.

  </details>

- The Rental Bus, the Furrow TC 2350 and the Calder could stay open although the game counts them.

  <details>
  <summary>Cause</summary>

  The game uses more than one code for each of these vehicles, and the mod only knew one.

  </details>

- With **Teleport** on, which is off by default, you could fall through the ground after teleporting to some places. If there is still no ground, you are now put back where you came from.

  <details>
  <summary>Cause</summary>

  Some places had no known height, or a wrong one, so the teleport could put you below the ground. The heights have been corrected as far as they are known. Many of them are estimated from the closest place with a known height.

  </details>

- With many places on the map, a marker could stay on the map after its place had been collected.
- On the open map, the button hints on the cards stayed on the keyboard after a key was pressed. They now follow the device you used last. Moving the left stick or the mouse is enough.
- Controller button pictures disappeared when VISE switched to its compatibility mode.
- Four clues belonged to another entry.
- Some lines on the Missables and Clothing pages stayed in English.

### Known issues

- Races, challenges, video games, pool, mini golf and messages in a bottle are only marked while the single records add up to the game's total. Pool, mini golf and messages in a bottle have not been seen working in the game.
- For true completion, the single places of Wyman's Cars are only marked once a car is complete.
- After a teleport with a very full map, it can take several seconds until all markers are placed again.
- **Higher Map Marker Limit** and **Split Markers** were only tested in Darner, in short sessions. Turn them off if the game crashes.
- Many texts in German, Portuguese, Spanish and Romanian are still shown in English, above all clues and the texts about missions and missables. These languages cover the menu, the settings and part of the other texts. Russian is almost complete. The names of the clothing groups stay in English in all languages. You can [help to translate them](https://github.com/GiggleX/LeonidaCollectibles#translations).
- Test builds of this version ran in the game with Darner and VISE 1.2.0. The final build was tested by hand with Vodka-continued and Tequila, in short sessions.
- After closing the Homestead mod, the mouse may no longer turn the camera. Press F6 once.
- The known issues of 1.3.0 still apply, except for the memory with many markers. See [Troubleshooting](https://github.com/GiggleX/LeonidaCollectibles/blob/main/docs/troubleshooting.md#known-issues).

### Planned for 1.5

This is a plan and not part of 1.4.0.

**A map overhaul.** When the map is zoomed out, icons that are close together will be combined, and they will expand step by step as you zoom in. The combined icon will show what is inside. This makes the map clearer, and less is drawn at once. If it works as planned, the limits on how much can be on the map at the same time will no longer apply, however many lists you track.

## 1.3.0

The mouse add-on is now part of the mod, and the menu and map cards also work where VISE's own drawing layer is off. The menu has a new look, and the mod does less work at once.

**To update:** close the game and run `update.bat` if you have 1.1.0 or newer, or the new `install.bat` from any version. Your progress, settings and keybinds are kept. VISE 1.1.0 or newer is now required. If you installed the mouse add-on separately, it is replaced.

**New file names:** the mod's files are now called `leonidacollectibles` instead of `completionist`. `install.bat` and `update.bat` move your progress, settings and keybinds to the new names, and keep the old files in `leonidacollectibles_backup`. See [Files with the old name](https://github.com/GiggleX/LeonidaCollectibles/blob/main/docs/troubleshooting.md#files-with-the-old-name-completionist).

**Antivirus warnings:** antivirus programs may wrongly report `leonida_collectibles_addon.asi`, because it reads mouse input. See [Antivirus warnings](https://github.com/GiggleX/LeonidaCollectibles/blob/main/docs/mouse-add-on.md#antivirus-warnings).

**Network access:** the mod now contacts GitHub when the game starts and about every 30 minutes, to check for a newer version. Before, only the separate add-on did this. No information about you is sent. To stop it, turn off **Settings > Help & About > Update Notice**. See [Privacy and network access](https://github.com/GiggleX/LeonidaCollectibles/blob/main/docs/privacy.md).

### Added

- Mouse support, the update notice and link copying are included. They no longer need a separate download.
- The menu and the map cards are also shown where VISE's drawing layer is off, for example with its default setting for frame generation. If you changed `frame_gen_compat` as a workaround, you can [change it back](https://github.com/GiggleX/LeonidaCollectibles/blob/main/docs/troubleshooting.md#changing-frame_gen_compat-back).
- `install.bat` explains when to pick which mod loader, including the normal and native versions of Darner and Tequila, and shows which one you played with last if it can tell.
- A message if icons cannot be shown on the map. It names the affected lists. See [Icons are missing on the map](https://github.com/GiggleX/LeonidaCollectibles/blob/main/docs/troubleshooting.md#icons-are-missing-on-the-map).
- A short welcome message when the mod starts for the first time.
- Separate forms on GitHub for problem reports and feature requests.

### Changed

- New look of the menu.
- The settings are divided into new groups, such as **Counting**, **Map** and **Help & About**. Their names are the same.
- The button hints also follow the mouse.
- **Nearby Messages** is off by default. The update also turns it off once for everyone. You can turn it on again under **Settings > Nearby & Routes**.
- In a new installation, all lists of the Collectibles page are on the map, and entries appear on the minimap within 300 m instead of 100 m. Existing settings are kept.
- Up to 2,000 icons can be on the map at once, instead of 900.
- The mod does less work while the large map is open.
- `report.bat` opens the new form for problem reports.
- Test builds of this version ran in the game with Vodka-continued, Tequila and Darner. The final build was not tested in the game before its release.

### Fixed

VISE stops a script that does too much work in one go. The limit is 120,000 steps, and several of these problems were related to it. Open **Cause** under an entry to read what went wrong.

- With many entries marked by hand, the mod could do too much work at once. VISE then stops it, so that entries are no longer marked and the menu does not open. This is the likely cause of [issue 3](https://github.com/GiggleX/LeonidaCollectibles/issues/3), although the reported case could not be reproduced exactly.

  <details>
  <summary>Cause</summary>

  Since 1.2.0, the mod compares the entries you marked by hand with the game. Some watches can lie in several places. To find the other places of such a watch, the mod went through its whole list of about 4,600 entries, once for each watch and all in one go. In a measurement outside the game, this alone took up to about 46,500 of the 120,000 steps. The log in issue 3 shows that the limit was reached during this search. What used up the rest is not known. The mod now finds these places directly and spreads the comparison out over time.

  </details>

- Teleporting from the menu failed and opened the old, simple menu instead. Thanks to neoskynet89 for the report in [issue 4](https://github.com/GiggleX/LeonidaCollectibles/issues/4).

  <details>
  <summary>Cause</summary>

  The menu is loaded before the part of the mod that teleports. It took over the teleport function at a moment when that function did not exist yet, so confirming a teleport called nothing and caused an error. After an error in the menu, the mod switches to the simple menu. Teleporting from a card on the map was not affected, because it looks up the function only when it is used. The menu now does the same.

  </details>

- Shortening long names in the simple menu could stop the mod.

  <details>
  <summary>Cause</summary>

  To shorten a name, the mod removed one character, counted the whole name again, and repeated this until the name fit. With many long names on a page, this could take more than the 120,000 steps VISE allows. The mod now works out how much to remove and does it at once.

  </details>

- With Darner, the camera moved with the mouse while the menu was open.

  <details>
  <summary>Cause</summary>

  The add-on keeps mouse movements away from the game while the menu is open. To do that, it steps in where the mod loader asks Windows for the mouse. Darner gets hold of the same Windows function in a different way, which the add-on did not cover. Now it covers both.

  </details>

- Loading another save with many found entries on the map could stop the mod.

  <details>
  <summary>Cause</summary>

  Another save can have hundreds of entries with a different state. Each of them needs a new icon, and the mod replaced all of them in one go. It now replaces up to 48 at a time.

  </details>

- With a full map, the mod tried again and again to add the missing icons.

  <details>
  <summary>Cause</summary>

  About every five seconds, the mod checks whether icons are missing from the map and adds them again. It did not take into account that the map can be full, so it kept trying. Now it waits a minute before it tries again.

  </details>

- With found entries shown and more than 32 lists on the map, lists could lose their own icons. Each list now keeps its icon, and all found entries share a grey check mark if necessary.

  <details>
  <summary>Cause</summary>

  VISE has room for 64 different icon pictures. Lists use one for open entries and a second one for found entries, so 32 lists fill it completely.

  </details>

- After loading, the minimap could show icons for a moment that then vanished. It still only shows lists that are shown on the large map.

  <details>
  <summary>Cause</summary>

  The minimap shows the lists you have on the large map, or nearby entries of every list if you have none there. After loading, the mod puts your lists back on the large map one after another. The minimap did not wait for that, so it first showed entries of every list and then removed the ones that did not belong there. Now it waits.

  </details>

- Opening and sorting long lists, searching, finding the nearest entry and **Reset Settings** also need less work at once.

### Known issues

- The game has its own limit for icons. In one test with Darner, it took about 2,400 in total. Other launchers were not measured.
- With very many icons on the map, the mod uses almost all of the memory VISE allows. It then adds no more icons and may show no new hover cards for a moment.
- The update to the new file names was tested in test folders with versions 1.0.0, 1.2.0, 1.2.1 and 1.2.2, but not with 1.1.0. If `update.bat` does not work, run the `install.bat` of the new version.
- The removal of the add-on by an actual antivirus program has not been tested.
- The known issues of 1.2.2 still apply. See [Troubleshooting](https://github.com/GiggleX/LeonidaCollectibles/blob/main/docs/troubleshooting.md#known-issues).

## 1.2.2

This version makes the installer easier to use and fixes the button icons of some controllers. Lists and tracking are unchanged.

**To update:** close the game and run `update.bat` if you have 1.1.0 or newer, or the new `install.bat` from any version. Your progress and settings are kept. The mouse add-on has not changed.

### Changed

- `install.bat` finds mod loaders in more places, lists them with their full paths, and asks which one to use.
- `update.bat`, `uninstall.bat` and `report.bat` ask which mod loader you mean if the mod is installed in several.
- The mod uses about 0.5 MB less memory.
- This version was tested in the game with VISE 1.2.0 on Vodka-continued.

### Fixed

- The menu and the map cards could show the wrong controller buttons, for example PlayStation buttons for an 8BitDo controller. With **Button Names** set to **Automatic**, they now follow the controller in use.

### Known issues

- The new search for mod loaders has only been tested with test folders, not with every kind of mod loader. If yours is not found, you can select its folder.
- The known issues of 1.2.1 still apply. See [Troubleshooting](https://github.com/GiggleX/LeonidaCollectibles/blob/main/docs/troubleshooting.md#known-issues).

## 1.2.1

This version fixes a problem that could keep 1.2.0 from loading after a restart. Lists, tracking and settings are unchanged.

**To update:** close the game and run `update.bat` if you have 1.1.0 or newer, or the new `install.bat` from any version. Your progress and settings are kept. The mouse add-on has not changed.

### Changed

- The instructions in `README.txt` have been rewritten, and the [documentation on GitHub](https://github.com/GiggleX/LeonidaCollectibles#documentation) has a new structure.
- This version was tested in the game with VISE 1.2.0 on Vodka-continued.

### Fixed

- The mod could fail to load after a restart if a language other than English was selected manually, or if a very large number of entries, about 1,500 or more, had been marked as found. The mod now loads in several smaller steps. The failure was found in VISE's test runner, and no case in the game is known.

### Known issues

- The known issues of 1.2.0 still apply. See [Troubleshooting](https://github.com/GiggleX/LeonidaCollectibles/blob/main/docs/troubleshooting.md#known-issues).

## 1.2.0

Far more ticks itself now, also what you found before you had the mod. The F3 menu has a new layout with a search, and ticks no longer carry over into a new game.

**To update:** close the game and run `update.bat` if you have 1.1.0, or the new `install.bat` from any version. Your ticks and settings stay.

### New: the menu

- Laid out anew: categories, their lists and the entries stand side by side. D-pad or stick go through all three, LB and RB (Q and E) change the category from anywhere. New categories: Crime, Vehicles & Weapons, Nature & Sea, and Misc. New colours for all themes. The old narrow menu is no longer a setting. It only opens if the new one can't be drawn or has an error.
- Completionist Mode (Settings, on at first): counts and bars are gold and count everything there is. Off, they are green and only show what 100% needs, and Hide Extras takes away the lists that 100% doesn't need, also on the map and the minimap. Missables, Clothing and Trophies are always gold.
- Vehicles, Standout Vehicles, Weapons, Weapon Variants, Animals, Luxury Watches and WAiNK Locations lie in groups that open and close, or show as one list.
- Search is the first row of the menu: type, and the matches follow each letter. It looks through all lists, the missables and every piece of clothing. With a keyboard it is experimental: other mods also react to the keys you type, and the menu says so.
- UI Scale (75, 100 or 125 %) for the menu and the cards on the map, and Reset Settings. Resetting asks first and leaves your ticks alone.
- Menu Guide, the first entry of the settings: what the colours and signs mean, which version this is, and a button that looks for a newer one (with the mouse add-on).
- The filter (to find, found, all) also works from the left column.

### New: keybinds

- Press any key or button you like for every action of the mod, also for the one that opens the menu. All hints and the cards on the map show the keys you picked. A setting is picked first and changed then, so the D-pad no longer changes one by accident.
- A file for the keybinds, `scripts/lib/completionist_keys.luau`, for changing them before the game starts. Updates leave it alone.
- F5, F6 and F8 to F11 can't be picked, as VODKA uses them itself. A shortcut that was on one goes back to its first key, with a message.
- With Teleport on, the cards on the map have a key for it too (T, or X): press it twice, then close the map.

### New: what ticks itself, also from before you had the mod

- Flamingos and most meteorites, one by one, and every standout vehicle. In 1.1 flamingos only ticked while you played, and 15 standouts could not be told apart.
- Banks, payday loans, smash 'n' grabs, stick ups, garages, book swaps, and 8 of the 10 gym memberships. Kenton's dive sites and Wyman's cars tick once they are complete.
- Magazines & Books, by title: the game's 27. A title that lies in several places counts once.
- Races: all 40 with their names, at the place where they start. The 17 meeting places are gone, and ticks by hand on those are not used any more.
- New lists: Challenges (all 80, in 8 groups) and Messages in a Bottle (6, with approximate places).
- Video Games, Pool and Mini Golf. Only the 7 pool tables and 2 courses the game counts are in the count.
- Races, challenges, video games, pool, mini golf and bottles only tick while the single ones add up to the game's own total. If they don't, the menu says so and leaves them to you.
- SCOOP containers tick when you open them (game version 1.0.2.1), and those from before if the game still has them in its list. Look through the rest yourself.
- 39 more missables. 26 of them come from records nobody has seen working yet: they say so, and a tick you take away stays away.
- Meditation Spots count like the game: Learn to Meditate (Jason alone) and Ascent once, all others once for each of the two.

### New: ticks and the game agree

- Manual Ticks (Settings, off at first): entries that surely tick themselves can't be ticked by hand any more, and say why. Turn it on to tick everything by hand.
- While it is off, ticks made by hand are compared with the game after loading and every few minutes, where the game can answer for that very entry. A tick goes when the game says no twice. A copy of the ticks is kept first, and `vise.log` names each one.
- How a list ticks itself is explained once, at the list, and lists without a total in the game show how many the game says you have.

### New: missables, missions and clothing

- 24 more missables, 118 in all, and 62 corrected. Numbered steps where it takes several, a warning that says what is uncertain, and a link to the guide for glitches (with the mouse add-on, a key copies it).
- Missables has a Timeline: what you can do now, and before which mission each thing is gone. Messages say what the thing is, for whom and what to do, and when something that can be missed has just opened. A setting takes the page and its messages away.
- Story missions and Optional Tasks say where they start, who plays, how they start, time of day and tips, with a route to the start. Nothing of it shows while a mission's name is hidden. (English only for now.)
- Clothing is tracked from chapter 2 on, as clothes of chapter 1 may be lost.

### New: the map

- The cards count like the menu: one number and one bar, gold or green, with a check once the list is full. They have the new colours too.
- "Also near this place" only names lists that are on the map. The message at the start no longer counts the icons.

### New: install and help

- `install.bat` can install VISE where it is missing (experimental). It asks first and uses VISE's own release and installer.
- `report.bat` puts your newest save, `vise.log` and the mod's own files into one zip for a bug report. It explains every file and what becomes public first, lets you leave files out, and sends nothing.
- A message when VISE's settings keep pictures from showing (`frame_gen_compat` in `vise.ini`), with what to change.

### New: the optional mouse add-on, 1.1.0

- It copies a guide's link to the clipboard. It takes only https links and never reads the clipboard.
- The mouse in the menu also works when another mod has switched off the mouse lock of VODKA Continued.
- `update.bat` doesn't update the add-on: download it below and run its own `install.bat`.

### Changed lists

- Misc: Arcade Machines, SCOOP Containers, both kinds of safes, Towable ATMs, Drive-Throughs and Secrets. They help you find the way and count for nothing.
- Stick Ups has exactly the 91 stores of the game's own list: Tropik Haze (clothes) and a burger stall are gone, Marbles in Key Lento is new. The 16 drive-throughs have their own list under Misc and keep their ticks.
- Gang Operations: the Backroom Weed Front is in, the Illegal Goods Store, which the game doesn't count, is out. An operation shows how many things you have taken, even when the game doesn't say which ones.
- Styles only lists the 45 style magazines. The watches the game adds to its total stay in Luxury Watches.
- Fleeca - Ocean Beach is the eighth bank with a vault. Arcade Machines has 12 more places. Five story missions that were missing are in.

### Fixed

- A new game or another save no longer starts with the ticks of the one before, for everything the mod ticks itself (Wyman's Cars, Missables, ticks by hand). They come back when you load the old save. This was the known issue of 1.1.0.
- Two menus on one key: `install.bat` and `update.bat` look for other copies of this mod, whatever their name, and offer to move them to `completionist_backup`. The mod says so when it runs twice. With several mod loaders, `install.bat` asks which one you play with.
- `install.bat` reads the game's folder from the VODKA launcher's settings, and `update.bat` finds more mod loaders.
- The Mutated Strawberry ticks when Lucia ate it, not only Jason.
- "Last chance" and "Closing soon" count only the missions that lead to the closing one, and warn before the last one you start yourself.
- "Needed to complete" says for every item if it is taken, not taken, or not known.
- Optional Tasks shows the game's own number, also past the 100 it asks for. At least 273 different ones are known; the game shows no total.
- Fish Species and Animals: the button sets a route to the closest place and shows the areas on the map. Fish no longer make the Animals count look wrong.
- Standard weapons say where they are sold.
- '67 Transgressor, Swamp Blaster and Streamer 216-C tick themselves.
- With the mouse add-on, Escape and VISE's own menu close this menu and give the mouse back.

### Known issues

- An empty black box can show next to the icon under the cursor on the map while the mod's cards are on. It only looks wrong. H (or holding Y on a controller) turns the cards off.
- Homestead and the mouse: after you open and close Homestead, the mouse may no longer turn the camera. Press F6 once (the mouse lock of VODKA Continued). It seems to come from Homestead itself, not from this mod, and was reported to its author.
- The ratings of standout vehicles still say TBD.
- The texts of missions, missables and challenges are in English only.
- Safes, Towable ATMs, Secrets, Arcade Machines, Kirk's Effigies and 40 of the 118 missables can't be read from the game: tick them by hand.

### Not seen in the game yet

- Built from the game's own data and tried without the game, but nobody has watched them tick while playing: messages in a bottle, pool, mini golf, the 26 missables marked as not certain, and Ascent among the meditation spots.
- A tick being taken away because the game says no, and VISE being installed by `install.bat`, were only tried in test folders.
- The mod was tried with one player's saves on Vodka-continued with VISE 1.1.0.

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
