# Changes

Versions look like 1.2.3. The last number goes up for fixes, the middle one for new lists or features, and the first one when an update can't keep your marks or settings.

## 1.5.2

<!-- news
en: The Setup page works with the mouse again.
de: Die Einrichtung beim ersten Start funktioniert wieder mit der Maus.
es: La configuración inicial vuelve a funcionar con el ratón.
pt: A configuração inicial volta a funcionar com o mouse.
ro: Configurarea inițială funcționează din nou cu mouse-ul.
ru: Первая настройка снова работает с мышью.
-->

What you collected, your settings and your keybinds are kept.

### Fixed

- Clicking a row on the **Setup** page with the mouse caused an error, and the message "The menu can't be shown" appeared ([issue 19](https://github.com/GiggleX/LeonidaCollectibles/issues/19)). Now a click selects the row, and another click on it changes its value. The arrows still do both with one click.
- `update.bat` stopped with "There is nothing to do" when the newest version was installed but pictures from the game were missing. Now it installs that version again and takes the pictures out of your game.
- `update.bat` also works when the mod's files were copied into the mod loader by hand. To get from 1.5.1 or older to this version, such a copy needs `install.bat` once.

## 1.5.1

<!-- news
en: Fixes for potential crashes and lost progress.
de: Behebt mögliche Abstürze und verlorenen Fortschritt.
es: Corrige posibles cierres del juego y progreso perdido.
pt: Corrige possíveis travamentos e progresso perdido.
ro: Repară posibile închideri neașteptate și progres pierdut.
ru: Исправлены возможные вылеты и потеря прогресса.
-->

The main reason to update: if you play with more than one savegame, loading another one could mix up your progress. This version fixes that, and adds a new settings page. What you collected, your settings and your keybinds are kept.

### Fixed

**Your progress**

- Loading another savegame could mix up your progress: entries you marked as collected by hand, and a few that the mod remembers itself, such as safes. Everything else is read from your save again each time and was not affected. If collected entries from before the update are wrong or missing, correct them by hand or [go back to an older copy](https://github.com/GiggleX/LeonidaCollectibles/blob/main/docs/troubleshooting.md#your-progress-seems-to-be-gone).
- After one error while reading the savegame, newly collected entries were gone after a restart. They are kept now.
- If the file with your progress can't be read, a message says so when the mod starts. Before, the mod looked like a new installation.
- `install.bat` and `update.bat` no longer replace the last copy of your progress. Older copies stay in `scripts\.data`, with their date in the name. A copy contains only what you had collected when it was made ([how to go back to a copy](https://github.com/GiggleX/LeonidaCollectibles/blob/main/docs/troubleshooting.md#your-progress-seems-to-be-gone)).
- `install.bat` no longer replaces the good copy of your progress with a damaged or empty file. It brings the good copy back and keeps the damaged file next to it. What you collected after the last installation is missing then.

**Mod stops working**

- One error, or too much work at once, could switch off the whole mod until the next start of the game. Now the affected part rests and is tried again, and the rest of the mod goes on. If it keeps failing, a message asks you to send a report.
- If the mod can't start, a message says so.

**Crashes**

- We checked the mod for possible crashes, just in case, and found a few ways it could close the game. They are fixed. We only saw them by forcing errors in tests, and nobody has reported one from 1.5.0, so most players would probably never have run into them.
- If something goes wrong in one of the add-on's own threads, only that part of the add-on stops now, and the game goes on. Errors inside VISE or the game are not covered.

**Map and menu**

- With many subcategories on the map, some of them had the same pink icon on the minimap, for example Magazines & Books. Each subcategory has its own icon now. Only groups of the same subcategory, such as the kinds of stores, can still share one there.
- Your own icon on the map no longer shows the marker card of an entry close to you.
- A missables warning is gone once you have opened one of its entries, or **Closing soon**, and closed the menu again. Before, you had to hold the key that opens the menu. The next warning still appears.
- After loading a savegame, the message "Nothing here yet" no longer appears for a subcategory that is complete in it, and the subcategory stays selected.
- Right (D-pad, stick or arrow key) opens every row with ">", also in the settings and under **Needed to complete**. Left leads back from there. In the settings, rows that open nothing, such as **Clear the Map**, no longer show ">".

### Added

- **Distance Units** in **Settings > Menu**: metric, imperial, or as set in the game.
- **Message Position** in **Settings > Menu** moves the mod's messages to another corner or to the top of the screen.
- **Ask Before Marking** in **Settings > Progress**. With it off, one press marks an entry as collected. Removing an entry from **Collected** still asks.
- Five missables: Red Tiger Print Hawaiian Shirt, Cereza Manana, Skulls Dominator, AudaCity Sandking and Fingerless Black Gloves. The details say what is uncertain about them.
- **Back to default** for a single setting, **Reset Keybinds** and **Reset Icon Colors**. Settings that differ from their default have a gold dot.

### Changed

- The settings have a new order, with eight groups. Rows show what they do: a switch, a value with ">", or a button with a word on it. Settings that have no effect at the moment are pale, and their details say why. All your settings are kept.
- **Completion Goal** in **Settings > Progress** replaces **Completionist Mode** and **Hide Completionist**, with one choice for what the menu counts and shows.
- Some settings have a shorter name: **Later Missables** (Missables: Later Chapters), **Entries per Subcategory** (Entries on the Map), **Map Rows** (Subcategories Show In) and **Higher Map Marker Limit**.
- 13 missables have corrected or clearer texts. Among them, **This Is a Free Call From...** is announced from South Leonida Real Estate on, Lucia's Necklace closes with Coming Home, and the Beast Chino and Kyle are listed from chapter 2.
- The update check moved from the **Menu Guide** to a row of its own, **Settings > Help & About > Check for Updates**.
- Each savegame has its own subcategories on the map. What you turn on or off belongs to the savegame you play, and it comes back when you load it. After the update, every savegame starts with the subcategories you have on the map now.
- The message about a newer version says in a few words what is new, and where to turn the message off: **Settings > Help & About > Update Notice**. Version 1.5.0 and older still show the short message, so you see this from the next update on.

## 1.5.0

Every subcategory fits on the map now. Markers combine as you zoom out and separate as you zoom in, so no entry has to be left out ([how the new map system works](https://github.com/GiggleX/LeonidaCollectibles/blob/main/docs/performance.md#how-the-map-works)). The mod covers 18 more subcategories with more than 3,800 entries, marks more of them automatically, and puts its markers on the map several times faster.

**To update:** close the game and run `update.bat` if you have 1.1.0 or newer, or the new `install.bat` from any version. What you collected, your settings and your keybinds are kept. When you open the menu for the first time, a page shows the new choices. Nothing changes until you confirm it.

### The add-on is now required

The add-on (`leonida_collectibles_addon.asi`) is a required part of the mod from this version on. It has been in the download since 1.3.0, and `install.bat` and `update.bat` install it for you, so there is nothing extra to do.

The game holds all scripts while the map is open, and that is when the new map system does its work. The add-on keeps running.

**If it is missing or blocked,** your subcategories are not on the map, and a message says so. Tracking still works. The menu and the marker cards work as long as VISE's own drawing layer is on.

### Performance

The map system was rebuilt. Almost all of the waiting in 1.4.0 came from the mod itself, not from the game, and most of it is gone.

| Nearly all subcategories on the map | 1.4.0 | 1.5.0 |
| :--- | ---: | ---: |
| Entries in this test | 4,451 | 5,212 |
| Entries left out | about 2,210 | **0** |
| Everything on the map after the mod starts | 19.5 s | **6.4 s** |
| Another save loaded | 6.7 s | **2.4 s** |
| One subcategory turned on or off | 1.5 s | **0.1 s** |
| Map up to date after a 3 km drive | 4.0 to 4.3 s | **1.4 to 1.6 s** |

Both versions ran the same test in VISE's test runner, outside the game, at 50 ticks a second and with 350 markers of the game and other mods. Subcategories with very many entries, such as loot boxes and shops, were off. In a calculation with all 8,486 entries that have a location, none is left out either. The start includes the time the test takes to load a save. The times in the game depend on your PC.

The technical write-up explains [how the new map system works](https://github.com/GiggleX/LeonidaCollectibles/blob/main/docs/performance.md#how-the-map-works), [how this was measured](https://github.com/GiggleX/LeonidaCollectibles/blob/main/docs/performance.md#comparison-with-140) and [what was not measured](https://github.com/GiggleX/LeonidaCollectibles/blob/main/docs/performance.md#what-was-not-measured).

### Added

**Map**

- Markers that are close together combine into one with a plus while the map is zoomed out, and separate when you zoom in. The marker card shows one entry of a combined marker at a time, and a shortcut goes on to the next. [How the new map system works](https://github.com/GiggleX/LeonidaCollectibles/blob/main/docs/performance.md#how-the-map-works)
- **Settings > Map > Combine Distance** sets how close markers have to be to combine. **Automatic** combines them where they would overlap. **Only when needed** combines only what the game has no room for. **Automatic, tidier** combines earlier the more subcategories you show. **Small** to **Very large** are fixed distances.
- **Settings > Map > Combined Subcategories** sets which related subcategories can combine with each other, for example the four kinds of stunts.
- The number of markers stays below the game's limit, with or without **Higher Map Marker Limit**. If your choices need more, entries combine from further apart. If that would make the map too coarse, related subcategories combine as well, and the marker card says why.
- **Settings > Map > Icon Colours** has an **Own Colour** for each subcategory, which takes any colour code, such as `#FF8800`.
- **Settings > Map > Restore Last Selection** puts back the subcategories that **Clear the Map** or **All off the map** removed last.
- The marker card of a safe has its code, hidden until you press <kbd>C</kbd> or the left stick. The message when you reach a safe now opens the menu at that safe.

**Subcategories and entries**

- **Completionist:** Map Regions, Equipment and Unique Clothing. They count towards true completion, so that percentage can go down. The 100% total stays the same.
- **Extras:** Cheats, Yellow Loot Boxes, Hidden Packages, Likely Decoration, Golf Courses, Parachutes & Body Armor, Hunting Areas, Random Events, Scenery, Hair Salons & Tattoo Parlors, Food & Drink, Stores, Vehicle Services, Banks & ATMs and Leisure. Most locations were read from the game files.
- Two new categories, **Events & Secrets** and **Shops & Services**.
- Yellow Loot Boxes, Hidden Packages, Likely Decoration and the subcategories of Shops & Services are off at first, because they would fill the map. **Show all on map** leaves them out, except in Shops & Services itself.
- **Peewees Billboards** is a subcategory of its own under Collectibles. The four billboards also stay in WAiNK Locations, where the game counts them for 100%.
- 289 more entries in **Secrets & Easter Eggs**, and hints for 114 older ones that had none. Five of the new ones are not identified yet, and their notes say so.
- **Scenery** shows 121 special objects from the game files. 64 of them are not identified yet. The shortcut **Copy the guide's link** copies the address of Fluxer or GitHub there, so you can tell us what you found out.
- **Likely Decoration** shows 472 more SCOOP containers, safes, arcade machines and ATMs that are probably only there to be seen. They don't change the numbers of the other subcategories.
- Two more **Stick Ups**, in the food court of Ocean Beach. Stick Ups and Drive-Throughs list what has to be taken: how many cash registers, and a safe or lockbox where there is one.
- 21 entries that had no location have one now: nine pieces of unique clothing, six animals, four bars, the weapon variant Assassin Nipper .38 and the standout vehicle Cellerica Caddy. 13 more have a hint. The hint says when a location is approximate or not confirmed.
- 136 more entries have a picture, among them the ordinary weapons.

**Automatic tracking**

- All 312 meteorites can be marked automatically. 14 of them couldn't be told apart before, and one was missing. Two share one record in the game: if you collected one of these while the mod was not running, you mark the right one yourself.
- Safes are marked when you take the money from them, and when the game shows that you emptied the safe of a gang operation, bank or store. 99 of these are linked to their safes. For 31 more it is not certain which safe is meant, so you mark those yourself if the mod does not.
- 100 of the 136 random events and 15 easter eggs should be marked once you have taken part in them. For twelve events the menu adds that this is not certain. You can take every one of these marks back.
- Trophies are marked automatically. For 28 of them, the menu adds that this is not certain, and you can take the mark back. Trophies you already have stay marked after a new game.
- Hunting Areas should be marked once you have discovered them, and Peewees Letters once the puzzle is solved.
- The mod asks the game whether you have the Ultimate Edition, the Vintage Vice City Pack and GTA+. Entries of one you don't have are hidden and not counted. **Settings > Counting > Content You Don't Have** shows them anyway, with a note on what is missing.

**Missables**

- Ten more missables, 128 in total. Seven more are marked automatically, three of them with a note that this is not certain.
- The warning before a missable closes stays on the screen until you close it, by holding the key or buttons that open the menu. **Settings > Story & Missables > Missables: Warning Style** has two looks: **Detailed** shows each entry with picture and guide, **Compact** is a small strip that opens a page with pictures of what closes next.

**Menu**

- A one-page setup on the first start: 100% or Completionist, the missables warning, story missions, nearby messages and whether meteorites count. **Settings > Help & About > Setup** opens it again.
- <kbd>Y</kbd>, or Y on the controller, changes the sorting of a subcategory.
- The items under **Needed to complete** lead to their own entry, for example from a gang operation to its vehicle, weapon, watch or safe. Press right to move into the list, then <kbd>Enter</kbd> or A to open the selected entry. <kbd>Backspace</kbd> or B returns to where you were. Hunting Areas do the same with the animals that live there.
- A gang operation also counts a safe that is marked but that the game has not counted for the operation yet, and says so.
- **Equipment Spoilers** and **Cheat Spoilers** in **Settings > Story & Missables**. Tools and cheats stay hidden until you have them, and no other text names a tool before that.
- Bank Jobs, Payday Loan Jobs and garages say when they are not available yet.
- Distances follow the measurement system in the game's settings: metres and kilometres, or feet and miles.
- The menu says "Stop the vehicle first." when you tap LT or RT while driving. Before, nothing happened.
- The link to the mod on [Fluxer](https://fluxer.gg/SzqBWJoo), in the setup and in **Settings > Help & About**.
- The menu, the settings, the messages, the missables, and the names and notes of entries are translated into German, Spanish, Brazilian Portuguese, Romanian and Russian, including everything new in 1.5. Most clues and the texts about missions are still in English, in Russian only the clues of random events and of other new finds.

### Changed

**Map**

- While the map is closed, only entries close to you have a marker, for the minimap. The others get theirs when you open the map.
- When something is marked as collected, only its own marker changes.
- "Loading, please wait" shows a percentage. There is one message for all the subcategories you switch, and none when it only takes a moment. If you open the map before everything is there, a message on the map says so.
- A waypoint you set on a combined marker goes to the entry its marker card shows, and moves along when you go to the next entry. Before, it always went to the first entry of the marker.
- When you collect the entry your waypoint is on, the waypoint is removed. This applies to waypoints set on one of the mod's markers or with **Set route** in the menu.
- A route to one location of an animal or event shows only the circle of that location. The marker in its middle says what the circle is for and can remove it, together with its route and waypoint. The circle also disappears once you close the map, or when you remove its route or set another one.
- **Circle Size** now only applies to tours and **Show on map**. Whole subcategories have markers only.
- Markers of animals have the height of their own location, and distances to animals and events are measured to the middle of the location.

**Menu**

- The subcategories stand under three headings: **Needed for 100%**, **Completionist** and **Extras**. The category Misc is gone, and its subcategories are Extras in the category they belong to. Hunting Areas is an Extra now, and **Crime** is called **Crime & Loot**.
- The menu has a new layout: a 16:9 window, smaller text and twice as many entries in view. The details keep the same parts in the same place for every entry of a subcategory. A value that is not known shows `-`.
- Descriptions, hints and information such as when something becomes available are separate, in the menu and on the marker cards. The names of missions, tools, apps, rewards, editions and settings are bold there. The texts of the categories, subcategories and groups say more exactly what to do, how much 100% needs and what you have to mark by hand.
- Entries with several locations, such as animals, list all of them, with the closest first. Pick one to set the route to it. This replaces the shortcut **Next location**.
- The details of a clothing store have one table for Lucia and one for Jason, with how many pieces of each of the eleven kinds of clothing are missing.
- The entries under **Needed to complete** have the icon and colour of their own subcategory, also on the marker cards.
- The menu shows the same icons as the map, in the colour you picked for the subcategory. The large icon on the right is sharp on large screens.
- **Nearest** in the menu has moved from Y to the left stick button on the controller, because Y now changes the sorting. Buttons you had changed yourself stay.
- The search lists collected entries among the other matches, not only after all open ones. The best matches come first.
- Other open entries close by are no longer listed in the menu at first. **Settings > Nearby & Routes > Also Nearby** brings them back.
- All messages on the screen are aligned to the left and use one size for headings and one for text.
- The menu, the translations and the documentation use the same words for the same things: category, subcategory, group, entry, location, marker, combined marker, marker card and waypoint. What you set stays. These settings have new names:

  | Before | Now |
  | :--- | :--- |
  | Auto Next Destination | Auto Next Waypoint |
  | Collectibles on Map | Markers on Map |
  | Hide Extras | Hide Completionist |
  | Hover Cards | Marker Cards |
  | Menu Pages | Menu Categories |
  | Sort Lists | Sort Entries |
  | Sort Pages | Sort Subcategories |
  | Spots on the Map | Entries on the Map |

**Marking by hand**

- Entries of 13 more subcategories that the mod tracks automatically can't be marked by hand any more: Gold Doubloons, Ocio Wreck, Vehicles, Stick Ups, Race Challenges, Shooting Ranges, Drone Trials, Video Games, Ahol Street Art, No Flusher Tags, Bret's Decks, Kitty Litter Labs and Playlists. Two entries can still be marked by hand: Hank's Waffles and A&L Surf Mart. Marks you already made stay. **Settings > Counting > Manually Mark as Collected > Everything** still lets you mark everything.
- Marking fits the kind of entry: shops, services, scenery, hunting areas and fishing spots are visited, secrets and effigies are found, and the contents of safes and containers are collected. Before, all of these said "done".

### Fixed

- The game could crash when another mod filters the mouse as well, for example Kerosene, and the F3 menu was opened again after that mod had started. The add-on and the other mod then called each other without end. The add-on no longer takes over a place it already had, and ends such a loop if one comes up in another way.
- The empty black box next to the selected marker, a known issue since 1.2.0, is gone.
- The check for opened SCOOP containers caused a short spike of up to 3 ms every 2 seconds. The mod now only looks while you are near one, and every 5 seconds. It can take a few seconds longer until a container is marked.
- Meteorites marked from the game's records could all disappear after loading a save, once you had collected one the mod couldn't recognise.
- The 35 fishing spots had the names of the wrong fish, and seven of them were outside the game's fishing area. They now have the fish and the locations of the game files. The same mix-up is corrected in the areas of the fish species. Your marks stay with their entries.
- The eighth vault was listed at Lombank - Ocean Beach, but it is in ShoreFront - Ocean Beach. It is now listed there and can be marked automatically. If you had marked it by hand, the mark is kept.
- Burger Shot - Ocean Beach was checked with the record of another store.
- Teleporting and marking from the map now work on a marker with a waypoint on top of it. Before, pressing a second time to confirm did nothing.
- The teleport knows the height of 23 more locations, measured in the game. Before, it could put you below the ground there.
- **Set route** in the menu could change back right away for animals and events, because the mod measured the distance to the closest area instead of the one you picked.
- A route to an entry that is already marked as collected stays. Before, it was removed right away, or replaced by one to the next entry.
- The marker card stays next to its marker instead of following the mouse. It is always on the right side of the marker, except where the screen ends.
- The marker card of a combined marker was in English in every language.
- Driving around no longer makes the map say that it is still loading.
- It took several presses to leave the search field, and some keys did nothing there. Left and Back now lead to the category that was open with one press.

### Removed

- The subcategory **Drug Labs**. All of its locations are also in **Gang Operations**, which tracks them.
- **Hint Area**. It showed a circle instead of the exact location, and circles can't combine and separate with the markers. If you like to search yourself, turn off **Settings > Map > Markers on Map** and set a short range for **Settings > Nearby & Routes > Nearby on Minimap**. You then only see what is close to you.
- **Too Many Markers** and **Split Markers**. The map now always does what they were for.
- The count of map markers below the subcategories in the menu. The mod keeps to the limit by itself.
- The experimental installer for Linux with PengVIn. The map in 1.5 depends on the add-on, which only runs on Windows, so your subcategories would not be on the map. We also have no Linux PC, and our search for testers found nobody, so the installer was never tested. We will look at Linux again later. If you use Linux and want to help test, please [open an issue](https://github.com/GiggleX/LeonidaCollectibles/issues/new/choose) on GitHub or write to us on [Fluxer](https://fluxer.gg/SzqBWJoo).

### Known issues

- If you open the map again and go through the entries of a combined marker that already has your waypoint, the waypoint only moves once you close the map. To move it right away, remove it and set it again.
- VISE has room for 64 icons of the mod. On the map every subcategory has its own icon all the same. On the minimap, subcategories that you turn on after that share one.
- **Higher Map Marker Limit** is still experimental and off by default. A crash is possible.
- After closing the Homestead mod, the mouse may no longer turn the camera. Press <kbd>F6</kbd> to restore it.

[Troubleshooting](https://github.com/GiggleX/LeonidaCollectibles/blob/main/docs/troubleshooting.md) lists all known issues. If something isn't marked, please [report it](https://github.com/GiggleX/LeonidaCollectibles/issues/new/choose).

### Planned features, no ETA

This is what we would like to do next. The map UI comes first. The order of the rest is not fixed, there are no dates, and plans can change or be dropped if something doesn't work out.

**Major feature for 1.6: an interactive UI directly on the map**

Today, the map shows your markers and their cards, and everything else happens in the menu. In 1.6, we want to put controls on the map itself, so that you don't have to close it for every change. In theory, this would make it possible to:

- Search and filter by typing, and see only the markers that match
- Turn subcategories and groups on and off, with the markers changing right away
- Use a small menu on the map, in the look of the mod's menu, with progress bars and buttons. It can be hidden and works with mouse, keyboard and controller
- Use any key or button for the mod on the map, not only those the game leaves free there
- Pick an entry from the list of a combined marker, instead of going through its entries one by one
- Open the details of an entry, such as its hint, its steps or what it needs, next to its marker
- Choose several markers and plan a route through them

An early test in the game showed that the add-on can take typing and clicks while the map is open, without the game reacting to the buttons. It did not change any markers yet, and holding back controller buttons has not been tried. Everything else on this list still has to be tried, so some of it may work differently or not at all.

**Major feature for a later version: a deep dive into missables**

1.5 corrects and adds missables. A later version will go through all of them again from the ground up:

- Every existing missable checked and updated
- A dedicated search for missables that nobody has listed yet
- Clearer texts
- More automatic tracking, where the game records it
- A new presentation

**On the map**

- One route through everything still open around you, across all subcategories you track

**In the menu**

- A list of what you collected recently, with undo for entries you marked by hand
- A "Later" mark, to skip an entry for now

**While you play**

- A message when a subcategory is complete
- Your pace, and goals for a session
- A reminder at the mod shop when your special car has parts that no shop sells

**Under the hood**

- Room for many more entries without running out of memory
- Better recovery when something goes wrong
- Problem reports straight from the menu. Nothing would leave your PC without you seeing it and agreeing.
- A progress page that you can open outside the game

### Technical background: the add-on

This part explains why the mod has an add-on, what it does and what it could do later. It is background reading for anyone who is curious.

<details>
<summary><b>1. Script and add-on: who does what?</b></summary>

Most of the mod is a script that runs in VISE. The add-on is a small program that VISE loads into the game. Both have their strengths:

| | Script | Add-on |
| :--- | :--- | :--- |
| While the map is open | its ticks are paused; it can only draw and read | keeps running |
| Memory | VISE allows 16 MB for each script | not counted toward that limit |
| Work in the background | no, all work is part of a frame | yes, in threads of its own |
| If something goes wrong | VISE stops the script, and the game goes on | a serious error can crash the game |

A **tick** is one run of the script, normally once per frame.

The last row is why we don't simply move everything. The script stays in charge of the subcategories, your progress and the menu. The add-on gets the jobs that a script can't do, or can't do well. [Performance and map system](https://github.com/GiggleX/LeonidaCollectibles/blob/main/docs/performance.md) shows how the two share the work on the map.

</details>

<details>
<summary><b>2. How it became required</b></summary>

1. **At first,** the add-on was a separate, optional download for the mouse and the update notice.
2. **1.3.0** put it into the mod's download.
3. **1.4.0** gave it two experimental map settings: **Split Markers** and **Higher Map Marker Limit**. Both were off by default. Split Markers showed that markers can be moved while the map is open.
4. **1.5** builds the whole map system on that. The script keeps a supply of markers and tells the add-on which entries there are. The add-on decides which markers the current view needs.

We could have kept the old map system as a second way for players without the add-on. That would mean two map systems to build, test and keep in memory, and the old one left entries out when many subcategories were on. So 1.5 has one map system, and it needs the add-on.

</details>

<details>
<summary><b>3. How the two talk while the map is open</b></summary>

Normally, script and add-on send each other events. Events only arrive on ticks, so they don't work while the map is open. There are two other ways:

- **From the add-on to the script:** the add-on keeps a table in memory that says which entries each marker stands for. The script reads it while it draws the marker card.
- **From the script to the add-on:** the script can read memory, but not write to it there. So the add-on keeps 21 memory pages that nobody uses. The script reads from some of them, and the add-on asks Windows which ones were read. That pattern is a number, and the number says which entry the waypoint should go to.

We call the second way the **bell**. It carries one number up to 1,048,575. That is enough to say "this entry", and would also be enough to turn a subcategory on or off, or to mark an entry as collected. It is not enough for typed text, but the add-on can read the keyboard itself. If the bell doesn't work on a PC, the waypoint moves when the map closes instead.

</details>

<details>
<summary><b>4. What the add-on could do next</b></summary>

These are ideas, not promises. We checked them against the code of the add-on. Only typing and clicking on the map has been tried in the game so far, and that test is not part of 1.5.

| Idea | Status | Why |
| :--- | :--- | :--- |
| Turning subcategories on and off on the map | possible according to the code | a marker can already take on the look of any subcategory |
| Markers change as soon as you mark an entry as collected | possible according to the code | a marker's look can already be changed there |
| Search, sorting and the nearest entries worked out in the add-on | possible according to the code | it takes work and memory off the script |
| Typing or clicking a filter on the map | worked in an early test | the add-on kept the keys and clicks from the map |

**What stays impossible,** as far as we know today:

- **New markers on the map while it is open.** The add-on can only move and change the ones that exist.
- **Calling the game's own functions while the map is open.** Most automatic tracking therefore goes on after you close it.

</details>

<details>
<summary><b>5. What the add-on changes, and what it doesn't</b></summary>

- **On the map,** it moves the mod's own markers and changes their icons in the game's memory. When the map closes, it puts everything back.
- **The empty black box** next to the selected marker is no longer drawn. The add-on replaces one drawing function of that label in memory for this.
- **Higher Map Marker Limit** changes one instruction of the game in memory while the game starts. It is off by default. If the game crashes with more than 2,400 markers, the add-on turns it off at the next start.
- **It does not change** the game's files, your savegames or the markers of other mods.
- **On the network,** it asks GitHub for the number of the newest version while **Update Notice** is on, or when you select the update check. It sends no information about you. As with any website, GitHub sees your IP address.
- **The clipboard** is only written to, and only when you copy a guide link.
- **The source code** is public, in the `addon` folder of the repository.

</details>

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

- Races, challenges, video games, pool, mini golf and messages in a bottle are only marked while the single records add up to the game's total. If one isn't marked, please report it.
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
- A message if icons cannot be shown on the map. It names the affected lists. See [Markers are missing on the map](https://github.com/GiggleX/LeonidaCollectibles/blob/main/docs/troubleshooting.md#markers-are-missing-on-the-map).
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
