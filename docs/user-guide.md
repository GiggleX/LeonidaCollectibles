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
- [Vehicles and weapons](#vehicles-and-weapons)
- [Trophies](#trophies)
- [Teleport](#teleport)
- [Languages](#languages)

> [!NOTE]
> The pictures show example progress. The menu and the cards were created from the mod's code, not taken in the game. The map pictures are older screenshots of the game's map, with the current cards drawn on top at a **UI Scale** of 125%.

## Terms used in this documentation

- **Category:** a page of the menu, such as Crime or Collectibles.
- **List:** a group of things to find, such as Flamingos.
- **Entry:** a single item in a list.
- **Collected** or **done:** the entry is complete. Places, vehicles and other things you find are *collected*. Missions, races, stunts and trophies are *done*.
- **Marker:** an icon of the mod on the game's map.

## Map

Each list has its own icon and colour. If you show collected entries on the map, their icons are grey. With very many lists on the map, they share a grey check mark.

In the menu, a map sign behind the count of a category or list shows whether it is on the map: filled when it is, a bright outline when only a part of it is, and a pale outline when it is off. **List all on map** turns all lists of a category on or off at once.

While the map is open:

- **Hover cards** show the picture, clue, distance and list progress of the icon under the cursor. They also say how far the place is above or below you, from a difference of about 5 m and where the exact height is known. If memory is short, a card with only the name appears.
- **Also near this place** names other open entries close by, from the lists shown on the map.
- You can mark an entry as collected directly on its card. Press the key twice to confirm.
- You can hide and show all icons of the mod. The game's own icons are not affected.

| | |
|---|---|
| ![Hover card of a trading card with its picture, location and set](images/map-trading-card.jpg) | ![Hover card of a gang operation with its four requirements](images/map-gang-operation.jpg) |
| Trading card | Gang operation |
| ![Hover card of a standout vehicle with its picture, location and the progress of the list](images/map-standout-vehicle.jpg) | ![Hover card of a clothing store with the number of pieces Lucia and Jason still need, by type](images/map-clothing-store.jpg) |
| Standout vehicle | Clothing store |

![Hover card of a flamingo with a clue and the progress of the list](images/map-flamingo.jpg)

Entries you still need, from the lists shown on the map, also appear on the minimap when you are within 300 m. If you updated from an older version, your previous distance is kept, which is 100 m unless you changed it. You can change the distance or turn this off under **Settings > Nearby & Routes**.

When you collect something nearby, its icon usually disappears within two seconds.

### Many lists on the map

All lists can be on the map at the same time. The game can hold about 2,450 markers in total, including its own and those of other mods. The mod therefore stays below 2,350 in total. **Map markers** in the menu shows how many of the mod's markers are in use and how many there is room for. While markers are being placed, it says **Loading, please wait**.

If your lists have more places than that:

1. Places of the same list that are at most 100 m apart are **combined** into one marker. Its card lists them, and <kbd>N</kbd> or a short press of X goes to the next one. If you already use X on the map for something else, the mod picks another free button. The card shows which one.
2. Within 2 km of you, and on the minimap, every place keeps a marker of its own.
3. What still does not fit is left out, the farthest first, and a message says so. See [Icons are missing on the map](troubleshooting.md#icons-are-missing-on-the-map).

With **Settings > Map > Too Many Markers** set to **Single ones and a warning**, nothing is combined.

### Experimental map settings

Both settings are off by default, need the [included add-on](mouse-add-on.md) and change the game's memory while it runs. They do not change the game's files or your savegames. A crash is possible.

- **Higher Map Marker Limit** raises the number of markers to 3,100. It takes effect after a restart of the game and is set separately for each launcher. It was only tested in short sessions with Darner. If the add-on recognises that the game crashed with more than 2,400 markers, or that a start with the higher limit failed, it turns the setting off.
- **Split Markers** splits combined markers up while you zoom in on the open map, and combines them again when you zoom out. **Circle Size** and **Hint Area** have to be set to no circles. It was only tested in short sessions with Darner.

## Menu

The menu shows categories, lists, entries and details from left to right.

| Category | Contents |
|---|---|
| What Next | Overall progress and the lists you have almost completed |
| Story & Tasks | Story missions and optional tasks. [Hidden by default](#story-missions-and-spoilers) |
| Crime | Gang operations, robberies, vaults, labs, fenced goods |
| Activities | Races, challenges, stunts, shooting ranges, sports, meditation, gyms |
| Vehicles & Weapons | Vehicles, standout vehicles, weapons, weapon variants, garages |
| Nature & Sea | Animals, fish species, underwater finds, dive sites, gold doubloons |
| Collectibles | Trading cards, books, styles, flamingos, playlists, watches, street art |
| Missables | Things you can miss permanently |
| Clothing | Stores and every piece of clothing |
| Trophies | All 55 trophies |
| Misc | Safes, ATMs, arcade machines, containers, drive-throughs, fishing spots, Kirk's effigies, meteorites, secrets. These lists do not count towards any percentage. |
| Settings | Options, keybinds, menu guide, problem report |

![The What Next page with the closest open entries, nearly completed lists, and what is within 500 m](images/menu-what-next.jpg)

- **Search** is the first row of the menu. It covers all lists, missables and clothing, and finds both the English and the translated name. Typing with a keyboard is experimental, because other mods also react to the keys.
- **Groups** divide trading cards, vehicles, weapons, animals, watches and WAiNK locations. You can open and close them, or show a single list.
- **Filters** switch between entries to collect, collected entries and all entries.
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

- **Route:** choose an entry to set the game's route to it. By default, the closest entry of the same kind becomes the next destination once you have collected it.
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
- Warnings are optional. In a new installation they are off. To turn them on, set **Settings > Story & Missables > Missables: Warning** to a number of story missions. A warning then appears that many missions before something closes, and again when that mission is next. If you update from an earlier version, your setting is kept, which is three missions unless you changed it. While missions are hidden, warnings do not name them.
- Later chapters stay hidden until you reach them, unless you change **Missables: Later Chapters**.

![The Missables page with the timeline and an entry that is marked as not certain](images/menu-missables.jpg)

> [!IMPORTANT]
> 51 of the 118 entries contain information that is marked as uncertain. Countdowns are approximate, because the story is not played in a strict order. See [Accuracy of missables](progress-tracking.md#accuracy-of-missables).

You can edit the entries in `scripts\lib\leonidacollectibles_missables.luau` in your mod loader's folder. Updates replace this file, so keep a copy.

## Story missions and spoilers

Story missions and optional tasks are hidden and not counted by default. Two settings control them:

- **Story & Tasks** adds the category to the menu.
- **Mission Spoilers** shows the names of missions you have not completed. While it is off, you can reveal missions one at a time.

For visible missions, the mod shows where and how they start, which character plays, the time of day and tips.

## Clothing

The mod lists the clothing stores and every piece of clothing for Lucia and Jason. A store disappears from the map once both characters own everything it sells.

The game only exposes the wardrobe of the character you are playing. The other character's status appears as **?** until you have played them once with the mod installed. Clothing is tracked from chapter 2, because clothes from chapter 1 may be lost.

![The Clothing page with stores, the count for each character and the missing pieces](images/menu-clothing.jpg)

## Vehicles and weapons

The vehicle lists work as a reference, including vehicles you have not collected. They show the picture, the game's description and its ratings, where available. You can filter vehicles by type and sort them by their ratings.

![Vehicles by type, with the picture and the ratings of the selected one](images/menu-vehicles.jpg)

**Standout vehicles** and **weapon variants** also list the parts that no shop sells, what each part does to the ratings, and how that compares with the best part you can buy. Parts that only change the looks are listed separately.

- 240 of the 281 standout vehicles have ratings. The others, such as planes, boats and bicycles, say **No ratings in the game**.
- Standout vehicles have a warning that names the parts you should not replace. Weapon variants cannot be modified.
- A weapon variant also shows how it differs from its normal gun.
- Values that are not confirmed show **TBD**.

![Standout vehicles by class, with the picture, location and ratings of the selected one](images/menu-discovery.jpg)

## Trophies

The Trophies category lists all 55 trophies, with your progress where the game provides it.

![The Trophies page with the progress of each trophy](images/menu-trophies.jpg)

## Teleport

Teleport is off by default and does not appear in the menu until you turn it on in the settings. It then works from an entry in the menu and from a hover card. It asks for confirmation and is not available during missions. From a card, close the map after confirming. On a controller, hold X on the card for about half a second, because a short press goes to the next place of a combined marker. Then press X again to confirm.

The exact height of some places is not known, so the mod estimates it from the closest known place. If you teleport on foot and fall because there is no ground, the mod puts you back where you came from and says so. This was tested with Darner. Because many heights are estimates, you can also be put back from a place that has ground, or land in the water beside a boat.

After a teleport with a very full map, it can take several seconds until all markers are placed again.

## Languages

The mod's own texts are available in English, German, Spanish, Brazilian Portuguese, Romanian and Russian. Text without a translation appears in English. Russian is almost complete. The other translations cover the menu, the settings and part of the other texts, but few clues and few texts about missions and missables.

Names of vehicles, weapons, clothing, missions, places and more are read from your own copy of the game, in the language it uses, even if the menu is not translated to that language. The installer takes some of these names out of the game's files. The names of the clothing groups are only available in English.

To improve a translation or add a language, see [Translating Leonida Collectibles](../translations/README.md).
