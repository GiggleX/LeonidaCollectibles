# User guide

This page explains the features of Leonida Collectibles. For installation, see the [README](../README.md#installation). For shortcuts and options, see [Controls and settings](controls-and-settings.md).

- [Terms used in this documentation](#terms-used-in-this-documentation)
- [Setup](#setup)
- [Map](#map)
- [Menu](#menu)
- [Completion modes](#completion-modes)
- [Routes and tours](#routes-and-tours)
- [Gang operations and robberies](#gang-operations-and-robberies)
- [Missables](#missables)
- [Story missions and spoilers](#story-missions-and-spoilers)
- [Content you don't have](#content-you-dont-have)
- [Clothing](#clothing)
- [Vehicles and weapons](#vehicles-and-weapons)
- [Trophies](#trophies)
- [Teleport](#teleport)
- [Languages](#languages)

> [!NOTE]
> The pictures show example progress. The menu and the marker cards were created from the mod's code, not taken in the game. The map pictures are older screenshots of the game's map, with the current marker cards drawn on top at a **UI Scale** of 125%. The markers on them are those of an earlier version.

## Terms used in this documentation

- **Category:** the top level of the menu, such as Crime or Collectibles.
- **Subcategory:** what you turn on or off, such as Flamingos.
- **Group:** a part of a subcategory, such as one set of trading cards.
- **Entry:** one single thing to find or do.
- **Location:** where an entry is.
- **Collected** or **done:** the entry is complete. Vehicles, cards and other things you find are *collected*. Missions, races, stunts and trophies are *done*.
- **Marker:** what stands for an entry on the map or the minimap. The picture on it is its *icon*.
- **Combined marker:** one marker for several entries that are close together. It has a plus.
- **Marker card:** the information that appears when you point at a marker.

## Setup

The first time you open the menu in a new installation, it shows one page with a few choices. Nothing changes until you confirm with **Start playing**. **Skip for now** leaves everything as it is.

| Preset | Shows | On the map at first |
|---|---|---|
| 100% | Only what 100% requires. Subcategories that only count for true completion are hidden | Only collectibles that count for 100% |
| Completionist | Everything there is | All permanent collectibles, and clothing stores |

Below the presets are the missables warning and its style, story missions, nearby messages and whether meteorites count. A preset never changes these rows, your collected marks or your keybinds.

After an update that brings something to choose, a shorter page shows what is new, with your current settings. **Settings > Help & About > Setup** opens the full page again. There, the preset you use is selected. If you changed something since, none is. Nothing changes until you select another preset and choose **Save**. A preset then also replaces which subcategories are on your map. On the page after an update, a preset only changes what is shown and hidden, not your map.

The page also has the link to the mod on Fluxer. Copying it needs the mod's add-on.

## Map

Each subcategory has its own icon and color. If you show collected entries on the map, their markers are grey. With very many subcategories on the map, they share a grey check mark.

In the menu, a map sign behind the count of a category or subcategory shows whether it is on the map: filled when it is, a bright outline when only a part of it is, and a pale outline when it is off. **Show all on map** turns all subcategories of a category on or off at once.

While the map is open:

- **Marker cards** show the picture, the clue, the distance and the progress of the subcategory for the marker under the cursor. They also say how far the entry is above or below you, from a difference of about 5 m and where the exact height is known. If memory is short, a card with only the name appears.
- **Also nearby** names other open entries close by, from the subcategories shown on the map.
- The card of a safe has its code, hidden until you press the key for it.
- You can mark an entry as collected directly on its marker card. Press the key twice to confirm.
- You can hide and show all markers of the mod. The game's own markers are not affected.

| | |
|---|---|
| ![Marker card of a trading card with its picture, location and set](images/map-trading-card.jpg) | ![Marker card of a gang operation with its four requirements](images/map-gang-operation.jpg) |
| Trading card | Gang operation |
| ![Marker card of a standout vehicle with its picture, location and the progress of the subcategory](images/map-standout-vehicle.jpg) | ![Marker card of a clothing store with the number of pieces Lucia and Jason still need, by type](images/map-clothing-store.jpg) |
| Standout vehicle | Clothing store |

![Marker card of a flamingo with a clue and the progress of the subcategory](images/map-flamingo.jpg)

Entries you still need, from the subcategories shown on the map, also appear on the minimap when you are within 300 m. If you updated from an older version, your previous distance is kept, which is 100 m unless you changed it. You can change the distance or turn this off under **Settings > Map**.

When you collect something nearby, its marker usually disappears within two seconds.

### Many subcategories on the map

All subcategories can be on the map at the same time. The game can hold about 2,450 markers in total, including its own and those of other mods, and there are more entries than that. So markers that are close together **combine** into one with a plus while the map is zoomed out, and separate when you zoom in. Every entry in view has a marker or is part of one.

The mod keeps a supply of markers and gives them to the entries you are looking at. It stays below 2,350 markers in total. [Performance and map system](performance.md) explains how this works.

After the game starts, a save is loaded or you turn on a subcategory, the menu can say **Loading, please wait** for a moment and shows how far it is in percent. The game holds all scripts while the map is open, so what is not ready by then follows once you close the map. A message on the map says so. The marker card of a combined marker lists its entries, and <kbd>N</kbd> or a short press of X goes to the next one. If you already use X on the map for something else, the mod picks another free button. The marker card shows which one. The minimap always shows single markers.

Entries of the same subcategory can always combine. **Settings > Markers > Combined Subcategories** sets which related subcategories can combine with each other. **Combine Distance** sets how close the markers have to be:

| Combine Distance | Effect |
|---|---|
| Automatic | Markers combine where they would overlap. |
| Only when needed | Every entry keeps its own marker, even where markers overlap, as long as there are enough markers. |
| Automatic, tidier | Like **Automatic**, but the more subcategories you show, the earlier markers combine while the map is zoomed out. |
| Small, Medium, Large, Very large | A fixed distance, from half a marker to about five markers. |

The limit always comes first. If your choices need more markers than there are, entries combine from further apart. If that would make the map too coarse, related subcategories combine as well, even if **Combined Subcategories** keeps them apart. The marker card then says so. Zoom in or show fewer subcategories to see single markers.

**Show all on map** leaves out Yellow Loot Boxes, Hidden Packages, Likely Decoration and Shops & Services, because several thousand entries more would fill the map. Turn them on one by one. For Shops & Services, use it in that category: it then shows all of them. **All off the map** removes them as well.

**Settings > Map > Restore Last Selection** puts back the subcategories that **Clear the Map** or **All off the map** removed last. Subcategories you have turned on since then stay on the map.

VISE has room for 64 icons of the mod until the game restarts. On the map every subcategory has its own icon all the same. On the minimap, subcategories that you turned on after that share an icon, and collected entries share a grey check mark.

This needs the [included add-on](mouse-add-on.md). Without it, the subcategories are not on the map, and a message says why.

### Experimental map setting

**Higher Map Marker Limit** raises the number of markers to 3,100. It is off by default, needs the [included add-on](mouse-add-on.md) and changes the game's memory while the game starts. It does not change the game's files or your savegames. A crash is possible. It takes effect after a restart of the game and is set separately for each launcher. So far it was tested in short sessions with Darner. If the add-on recognises that the game crashed with more than 2,400 markers, or that a start with the higher limit failed, it turns the setting off.

## Menu

The menu shows categories, subcategories, entries and details from left to right.

| Category | Contents |
|---|---|
| What Next | Overall progress and the subcategories you have almost completed |
| Story & Tasks | Story missions and optional tasks, [hidden by default](#story-missions-and-spoilers), map regions, equipment, cheats |
| Crime & Loot | Gang operations, robberies, vaults, labs, fenced goods, safes, containers, yellow loot boxes, hidden packages, likely decoration |
| Activities | Races, challenges, stunts, shooting ranges, sports, meditation, gyms, arcade machines, golf courses |
| Vehicles & Weapons | Vehicles, standout vehicles, weapons, weapon variants, garages, parachutes and body armor |
| Nature & Sea | Animals, fish species, underwater finds, dive sites, gold doubloons, hunting areas, fishing spots |
| Collectibles | Trading cards, books, styles, flamingos, playlists, watches, street art, unique clothing, meteorites |
| Events & Secrets | Random events, secrets and easter eggs, scenery, Kirk's effigies |
| Shops & Services | Hair salons and tattoo parlors, food and drink, stores, vehicle services, banks and ATMs, leisure |
| Missables | Things you can miss permanently |
| Clothing | Stores and every piece of clothing |
| Trophies | All 55 trophies |
| Settings | Options, keybinds, menu guide, problem report |

Within a category, the subcategories stand under three headings:

- **Needed for 100%:** what the game requires.
- **Completionist:** what true completion adds to that.
- **Extras:** things that are useful to find. They do not count towards any percentage.

![The What Next category with the closest open entries, nearly completed subcategories, and what is within 500 m](images/menu-what-next.jpg)

- **Search** is the first row of the menu. It covers all subcategories, missables and clothing, and finds both the English and the translated name. Collected entries are found as well, whatever the filter of the subcategories is set to. The best matches come first, and among equally good ones the open entries. Typing with a keyboard is experimental, because other mods also react to the keys.
- **Groups** divide trading cards, vehicles, weapons, animals, watches, WAiNK locations, cheats, random events, hidden packages and shops. You can open and close them, or show all entries without groups.
- **Filters** switch between entries to collect, collected entries and all entries.
- **Details** show the same parts in the same place for every entry of a subcategory: the picture, the name, the description, hints and requirements, and the ratings or values at the bottom. A value that is not known shows `-`. When the part in the middle is too long, it scrolls.
- **Locations** lists every location of an entry that has several, such as an animal, with the closest first. Press right to go into the list, and Enter to set a route to the location you picked.
- **Also Nearby**, under **Settings > Menu**, adds a list of other open entries close by to the details. It is off by default.
- **Menu Guide**, under **Settings > Help & About**, explains the colors and symbols and shows the installed version.

![The Collectibles category with subcategories, the trading cards of a set and details](images/menu-collectibles.jpg)

![Animals divided into groups such as birds and wild mammals, with pictures](images/menu-animals.jpg)

![Search results for "Rockridge" from several subcategories](images/menu-search.jpg)

## Completion modes

**Settings > Progress > Completion Goal** decides what the menu counts:

| Choice | Color | Counts |
|---|---|---|
| Completionist (default) | Gold | True completion: everything except the Extras |
| 100% | Green | Only what the game requires for 100% |
| 100%, rest hidden | Green | Only what the game requires for 100%. The subcategories under **Completionist** are also removed from the menu, the map and the minimap. The Extras stay. |

A **!** next to a subcategory means that the game's total and the marked entries differ, or that something else needs your attention. Open the subcategory to see the reason.

## Routes and tours

- **Route:** choose an entry to set the game's route to it. By default, the closest entry of the same kind becomes the next waypoint once you have collected it.
- **Sorting:** <kbd>Y</kbd>, or Y on the controller, changes the order of a subcategory between closest, name and, for cards and decks, set. The choice applies to all subcategories and is also under **Settings > Menu > Sort Entries**.
- **Nearest entry:** jump to the closest open entry of a subcategory from the menu. R3 + D-pad up does this for the subcategories on your map while the menu is closed. Press it again for the next one.
- **Tour:** leads you past the closest entries of a subcategory, 10 stops by default.
- **Searching yourself:** turn off **Settings > Map > Markers on Map** and set a short range for **Nearby on Minimap** under **Settings > Map**. Then you only see what is close to you. This replaces the former **Hint Area**.

## Gang operations and robberies

A gang operation, bank, payday loan store, smash 'n' grab, stick up or drive-through only counts as complete once you have taken all of the required loot. The mod lists these requirements and shows whether each item is taken, not taken or not known. When the game shows that a safe is empty and it is certain which safe is meant, the mod also marks it in its own subcategory.

![A gang operation with four required items, three of them taken](images/menu-jobs.jpg)

For stick ups and drive-throughs, the requirements are the cash registers, safes and lockboxes that the game files list for each store. The game does not say how many of several registers are empty, and it has no record of a lockbox, so these can show as not known. In one test, the game only counted a store a few seconds after the player had left it. The other requirements were compiled from players' guides. What you have taken comes from the game. Where guides disagree, the entry is marked as not certain.

Many of the requirements have an entry of their own, such as the vehicle, weapon or watch of a gang operation, the vault of a bank, or a safe. In the menu, press right to move into the list and select one of them. <kbd>Enter</kbd> or A opens its entry, and <kbd>Backspace</kbd> or B returns. A requirement without the arrow has no entry of its own.

## Missables

The Missables category covers 133 things that can become permanently unavailable, sorted by chapter.

- **Timeline** shows what you can do now, and before which mission each entry closes.
- Entries include steps where several are needed, and a note where information is uncertain.
- Some entries link to an external guide. You can copy the link.
- Warnings are optional. The [setup](#setup) of a new installation suggests three story missions; without the setup they are off. To change this, use **Settings > Story & Missables > Warning**. A warning appears that many missions before something closes, and again when that mission is next. If you update from an earlier version, your setting is kept, which is three missions unless you changed it. While missions are hidden, warnings do not name them.
- A warning stays on the screen until you close it, or until you have collected everything in it. Hold the key or buttons that open the menu to close it. A short press opens the menu at the entry instead. Once you have looked at one of its entries in the menu, or at **Closing soon**, the warning is gone when you close the menu. The warning is hidden during missions and cutscenes, and while the menu or the map is open.
- **Warning Style** has two looks. **Detailed** shows one entry at a time, with picture and guide, and changes every 8 seconds. **Compact** is a small strip that opens **Closing soon**, a page with pictures of what closes next. Where the mod cannot draw pictures or its own layer is missing, the warning is simpler.
- Later chapters stay hidden until you reach them, unless you change **Later Missables**.

![The Missables category with the timeline and an entry that is marked as not certain](images/menu-missables.jpg)

> [!IMPORTANT]
> 58 of the 133 entries contain information that is marked as uncertain. Countdowns are approximate, because the story is not played in a strict order. See [Accuracy of missables](progress-tracking.md#accuracy-of-missables).

You can edit the entries in `scripts\lib\leonidacollectibles_missables.luau` in your mod loader's folder. Updates replace this file, so keep a copy.

## Story missions and spoilers

Story missions and optional tasks are hidden and not counted by default. Two settings control them:

- **Story & Tasks** adds the category to the menu.
- **Mission Spoilers** shows the names of missions you have not completed. While it is off, you can reveal missions one at a time.

Two more settings hide things you have not unlocked. Both are set to **Hidden** at first:

- **Equipment Spoilers:** a tool appears once you have it. Until then, the hints of other entries say "a tool that you get later" instead of its name.
- **Cheat Spoilers:** a cheat appears once you have finished the story and unlocked it.

For visible missions, the mod shows where and how they start, which character plays, the time of day and tips.

## Content you don't have

Some entries need the Ultimate Edition, the Vintage Vice City Pack or GTA+. The mod asks the game which of them you have. The entries of one you don't have are hidden in the menu, on the map and in the search, and no total includes them. The numbers for 100% stay as the game has them.

**Settings > Progress > Content You Don't Have** shows these entries anyway. Each one then says which edition or pack isn't active in your game. You can't collect them, and they count for nothing until that edition or pack is active.

Which vehicles and weapons belong to an edition or pack was read from the game files: 13 vehicles and four weapons for the Ultimate Edition, one vehicle for the Vintage Vice City Pack, and one for GTA+. The detection of the Ultimate Edition and the pack was confirmed in the game, both with and without them. The detection of GTA+ works the same way. If the mod doesn't recognise what you have, please [report it](troubleshooting.md#reporting-a-problem).

## Clothing

The mod lists the clothing stores and every piece of clothing for Lucia and Jason. A store disappears from the map once both characters own everything it sells. The details of a store show for Lucia and for Jason how many of its pieces they own, and what is missing by type. Once five or fewer are missing, the pieces are named.

The game only exposes the wardrobe of the character you are playing. The other character's status appears as **?** until you have played them once with the mod installed. Clothing is tracked from chapter 2, because clothes from chapter 1 may be lost.

![The Clothing category with stores, the count for each character and the missing pieces](images/menu-clothing.jpg)

## Vehicles and weapons

The vehicle subcategories work as a reference, including vehicles you have not collected. They show the picture, the game's description and its ratings, where available. You can filter vehicles by type and sort them by their ratings.

![Vehicles by type, with the picture and the ratings of the selected one](images/menu-vehicles.jpg)

**Standout vehicles** and **weapon variants** also list the parts that no shop sells, what each part does to the ratings, and how that compares with the best part you can buy. Parts that only change the looks are listed separately.

- 240 of the 281 standout vehicles have ratings. The others, such as planes, boats and bicycles, say **No ratings in the game**.
- Standout vehicles have a warning that names the parts you should not replace. Weapon variants cannot be modified.
- A weapon variant also shows how it differs from its base weapon.
- Values that are not confirmed show `-`.

![Standout vehicles by class, with the picture, location and ratings of the selected one](images/menu-discovery.jpg)

## Trophies

The Trophies category lists all 55 trophies, with your progress where the game provides it. They are marked automatically. See [Progress tracking](progress-tracking.md#trophies).

![The Trophies category with the progress of each trophy](images/menu-trophies.jpg)

## Teleport

Teleport is off by default and does not appear in the menu until you turn it on in the settings. It then works from an entry in the menu and from a marker card. It asks for confirmation and is not available during missions. From a marker card, close the map after confirming. On a controller, hold X on the card for about half a second, because a short press goes to the next entry on a combined marker. Then press X again to confirm.

The exact height of some locations is not known, so the mod estimates it from the closest known one. If you teleport on foot and fall because there is no ground, the mod puts you back where you came from and says so. This was tested with Darner. Because many heights are estimates, you can also be put back from a location that has ground, or land in the water beside a boat.

For the meteorite in the beached whale, the teleport takes you to a location about 265 m away. The whale only appears when you come from outside its zone.

After a teleport, it can take a few seconds until the map is up to date. The markers from before stay until then.

## Languages

The mod's own texts are available in English, German, Spanish, Brazilian Portuguese, Romanian and Russian. Text without a translation appears in English. All five translations cover the menu, the settings, the messages, the missables, and the names and notes of entries.

Still in English:

- German, Spanish, Brazilian Portuguese and Romanian: the texts about missions and most clues
- Russian: the clues of random events and of other finds that are new in 1.5

Names of vehicles, weapons, clothing, missions, locations and more are read from your own copy of the game, in the language it uses, even if the menu is not translated to that language. The installer takes some of these names out of the game's files.

To improve a translation or add a language, see [Translating Leonida Collectibles](../translations/README.md).
