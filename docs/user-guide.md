# User guide

This page explains the features of Leonida Collectibles. For installation, see the [README](../README.md#installation). For shortcuts and options, see [Controls and settings](controls-and-settings.md).

- [Terms used in this documentation](#terms-used-in-this-documentation)
- [Map](#map)
- [Menu](#menu)
- [Completion modes](#completion-modes)
- [Routes and tours](#routes-and-tours)
- [Gang operations and robberies](#gang-operations-and-robberies)
- [Missables](#missables)
- [Story missions and spoilers](#story-missions-and-spoilers)
- [Clothing](#clothing)
- [Vehicles](#vehicles)
- [Trophies](#trophies)
- [Teleport](#teleport)

> [!NOTE]
> The pictures show version 1.3.0 with example progress. The menu pictures were created from the mod's code, not taken in the game. The map pictures are screenshots of the game's map with the current card drawn on top.

## Terms used in this documentation

- **Category:** a page of the menu, such as Crime or Collectibles.
- **List:** a group of things to find, such as Flamingos.
- **Entry:** a single item in a list.
- **Marked as found:** the entry is complete. The mod's menu also calls this mark a *tick*.

## Map

Each list has its own icon and colour. If you show found entries on the map, their icons are grey. With very many lists on the map, they share a grey check mark. While the map is open:

- **Hover cards** show the picture, clue, distance and list progress of the icon under the cursor.
- **Also near this place** names other open entries close by, from the lists shown on the map.
- You can mark an entry as found directly on its card. Press the key twice to confirm.
- Up to 2,000 icons of the mod can be shown at once. If icons do not fit, a message names the affected lists. See [Icons are missing on the map](troubleshooting.md#icons-are-missing-on-the-map).
- You can hide and show all icons of the mod. The game's own icons are not affected.

Entries you still need, from the lists shown on the map, also appear on the minimap when you are within 300 m. If you updated from an older version, your previous distance is kept, which is 100 m unless you changed it. You can change the distance or turn this off under **Settings > Nearby & Routes**.

When you find something nearby, its icon usually disappears within two seconds.

## Menu

The menu shows categories, lists, entries and details from left to right.

| Category | Contents |
|---|---|
| What Next | Overall progress and the lists you have almost completed |
| Story & Tasks | Story missions and optional tasks. [Hidden by default](#story-missions-and-spoilers) |
| Crime | Gang operations, robberies, vaults, labs, fenced goods |
| Activities | Races, challenges, stunts, shooting ranges, sports, meditation, gyms |
| Vehicles & Weapons | Vehicles, standout vehicles, weapons, weapon variants, garages |
| Nature & Sea | Animals, fish, underwater finds, dive sites, meteorites |
| Collectibles | Trading cards, books, styles, flamingos, playlists, watches, street art |
| Missables | Things you can miss permanently |
| Clothing | Stores and every piece of clothing |
| Trophies | All 55 trophies |
| Misc | Safes, ATMs, arcade machines, containers, drive-throughs, secrets. These lists do not count towards any percentage. |
| Settings | Options, keybinds, menu guide, problem report |

![The What Next page with the closest open entries, nearly completed lists, and what is within 500 m](images/menu-what-next.jpg)

- **Search** is the first row of the menu. It covers all lists, missables and clothing. Typing with a keyboard is experimental, because other mods also react to the keys.
- **Groups** divide trading cards, vehicles, weapons, animals, watches and WAiNK locations. You can open and close them, or show a single list.
- **Filters** switch between entries to find, found entries and all entries.
- **Menu Guide**, under **Settings > Help & About**, explains the colours and symbols and shows the installed version.

![The Collectibles page with lists, the trading cards of a set and details](images/menu-collectibles.jpg)

![Animals divided into groups such as birds and wild mammals, with pictures](images/menu-animals.jpg)

![Search results for "Rockridge" from several lists](images/menu-search.jpg)

## Completion modes

**Completionist Mode** in the settings decides what the menu counts:

| Setting | Colour | Counts |
|---|---|---|
| On (default) | Gold | True completion: everything except the lists under Misc |
| Off | Green | Only what the game requires for 100% |

With Completionist Mode off, **Hide Extras** also removes the lists that 100% does not need from the menu, the map and the minimap.

A **!** next to a list means that the game's total and the marked entries differ, or that something else needs your attention. Open the list to see the reason.

## Routes and tours

- **Route:** choose an entry to set the game's route to it. By default, the closest entry of the same kind becomes the next destination once you have found it.
- **Nearest entry:** jump to the closest open entry of a list from the menu. R3 + D-pad up does this for the lists on your map while the menu is closed. Press it again for the next one.
- **Tour:** leads you past the closest entries of a list, 10 stops by default.
- **Hint Area:** shows a circle of 5 to 150 m instead of the exact location, if you want to search yourself. This is off by default.

## Gang operations and robberies

A gang operation, bank, payday loan store or smash 'n' grab only counts as complete once you have taken everything the game asks for. The mod lists these requirements and shows whether each item is taken, not taken or not known.

![A gang operation with four required items, three of them taken](images/menu-jobs.jpg)

The requirements were compiled from players' guides. What you have taken comes from the game. Where guides disagree, the entry is marked as not certain.

## Missables

The Missables category covers 118 things that can become permanently unavailable, sorted by chapter.

- **Timeline** shows what you can do now, and before which mission each entry closes.
- Entries include steps where several are needed, and a note where information is uncertain.
- Some entries link to an external guide. You can copy the link.
- A warning appears three story missions before something closes, and again when that mission is next. **Missables: Warning** changes this or turns it off. While missions are hidden, warnings do not name them.
- Later chapters stay hidden until you reach them, unless you change **Missables: Later Chapters**.

![The Missables page with the timeline and an entry that is marked as not certain](images/menu-missables.jpg)

> [!IMPORTANT]
> 51 of the 118 entries contain information that is marked as uncertain. Countdowns are approximate, because the story is not played in a strict order. See [Accuracy of missables](progress-tracking.md#accuracy-of-missables).

You can edit the entries in `scripts\lib\leonidacollectibles_missables.luau` in your mod loader's folder. Updates replace this file, so keep a copy.

## Story missions and spoilers

Story missions and optional tasks are hidden and not counted by default. Two settings control them:

- **Story & Tasks** adds the category to the menu.
- **Mission Spoilers** shows the names of missions you have not completed. While it is off, you can reveal missions one at a time.

For visible missions, the mod shows where and how they start, which character plays, the time of day and tips. These texts are only available in English.

## Clothing

The mod lists the clothing stores and every piece of clothing for Lucia and Jason. A store disappears from the map once both characters own everything it sells.

The game only exposes the wardrobe of the character you are playing. The other character's status appears as **?** until you have played them once with the mod installed. Clothing is tracked from chapter 2, because clothes from chapter 1 may be lost.

![The Clothing page with stores, the count for each character and the missing pieces](images/menu-clothing.jpg)

## Vehicles

The vehicle lists work as a reference, including vehicles you have not found. They show the picture, the game's description and its ratings, where available. You can filter vehicles by type and sort them by their ratings.

![Vehicles by type, with the picture and the ratings of the selected one](images/menu-vehicles.jpg)

Standout vehicles have their own ratings, which the mod does not know yet. They show **TBD**.

![Standout vehicles by class, with the picture and location of the selected one](images/menu-discovery.jpg)

## Trophies

The Trophies category lists all 55 trophies, with your progress where the game provides it.

![The Trophies page with the progress of each trophy](images/menu-trophies.jpg)

## Teleport

Teleport is off by default and does not appear in the menu until you turn it on in the settings. It then works from an entry in the menu and from a hover card. It asks for confirmation and is not available during missions. From a card, close the map after confirming.
