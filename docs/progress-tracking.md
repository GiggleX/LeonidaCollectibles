# Progress tracking

The mod can only track what the game records. For some things the game remembers each item, for others only a total, and for some nothing at all. This page describes what that means for each list.

The menu calls a completed entry **collected**, or **done** for missions, races, stunts and trophies. This page uses *marked* for both.

- [Progress from an existing save](#progress-from-an-existing-save)
- [Tracking by list](#tracking-by-list)
- [Manual marks](#manual-marks)
- [Accuracy of missables](#accuracy-of-missables)
- [Not yet confirmed in the game](#not-yet-confirmed-in-the-game)
- [Clothing](#clothing)
- [Savegames](#savegames)

## Progress from an existing save

You can install the mod at any point of a playthrough. After you load a save, the mod reads what the game has recorded and marks what you have already done. This can take a few minutes. You do not need to visit a place again.

| Filled in from an existing save | Lists |
|---|---|
| Yes, entry by entry | All lists under [Automatic](#automatic), except drive-throughs, which are under Misc |
| Yes, if the records match the game's total | Races, challenges, video games, pool, mini golf, messages in a bottle |
| Yes, once a group is complete | Kenton's dive sites, Wyman's cars |

That covers all 48 lists that count towards 100% or true completion, completely or in part. Missables are counted separately: the game has a record of 78 of the 118.

The ten lists under **Misc** in the menu are not included in these numbers, because they do not count towards 100% or true completion:

| Misc list | Filled in from an existing save |
|---|---|
| Drive-throughs | Yes |
| Meteorites | 297 of 311, if the records match the game's total |
| Kirk's effigies | Only the finished search as a whole. See [Kirk's effigies](#kirks-effigies). |
| Fishing spots | No. Spots are marked from now on, when you catch something there. |
| SCOOP containers | Only those the game still keeps in its list. Check the rest yourself. |
| Safes with a code, other safes, towable ATMs, arcade machines, secrets and easter eggs | No, marked by hand |

[Clothing](#clothing) is read separately for Lucia and Jason, so play each of them once with the mod installed.

This has been tested with the savegames of one player, on game version 1.0.2.1.

## Tracking by list

### Automatic

These lists read a record of each entry from the game:

- **Collectibles:** trading cards, flamingos, WAiNK locations and other posters, street art, playlists, luxury watches, style magazines, magazines and books, book swaps
- **Crime:** gang operations, banks, vaults, payday loans, smash 'n' grabs, stick ups, drive-throughs, drug labs, Kitty Litter labs
- **Activities:** hoops, stunts, race challenges, drone trials, meditation spots, shooting ranges, gym memberships
- **Vehicles and weapons:** vehicles, standout vehicles, weapons, weapon variants, garages
- **Nature and sea:** animals, Bret's decks, fish species, underwater finds, gold doubloons, Ocio wreck

Some entries count together:

- A watch or playlist that can be found in several places counts once.
- Magazines and books are tracked by title. A title that exists in several places counts once.
- Robberies count as complete once you have taken everything the game asks for, not when you first rob the place.
- Stunts have more places than you need: 397 in four lists, of which the game requires 300.

The list also shows places that do not count. Two of the ten gyms sell no membership, so eight count. Four of the 16 shooting ranges have no medals, so 12 count.

The 99 **gold doubloons** and **Kenton's treasures** are separate. The doubloons do not count towards 100%. Doubloons you collected before installing the mod are marked as well, which has been confirmed in the game with one doubloon.

### Automatic, checked against the game's total

Races, challenges, video games, pool, mini golf, messages in a bottle and meteorites are only marked while the individual records add up to the game's own total. For meteorites, 297 of the 311 can be told apart.

If they do not add up, the mod does not guess. The menu shows this, and you mark the entries yourself. Meteorites are the exception: the mod then marks the closest one when the game's total goes up while you play.

### Automatic once a group is complete

- **Kenton's dive sites:** when you have found all treasures of a wreck.
- **Wyman's cars:** when you have completed all locations of a car.

### Partly automatic

| List | Tracked automatically |
|---|---|
| Missables | 78 of 118 |
| SCOOP containers | When you open them |
| Fishing spots | When the game counts a catch while you are at the spot |
| Kirk's effigies | The finished search as a whole |

#### Kirk's effigies

There are nine places, and any three of them finish the search. The game only records that the search is finished, not which effigies you found. The list then shows 3 of 3. Until then, you mark the ones you find yourself.

### Manual

The game has no usable record of these, so you mark them yourself:

- Safes, with and without a code
- Towable ATMs
- Arcade machines
- Kirk's effigies, until the search is finished
- Secrets and easter eggs
- 40 of the missables

## Manual marks

By default, you cannot manually mark an entry that the mod tracks reliably, because a wrong mark would hide something you still need. To mark any entry, set **Settings > Counting > Manually Mark as Collected** to **Everything**.

With the default setting, the mod also compares your manual marks with the game, after a savegame is loaded and every few minutes:

- If the game reports twice that you do not have an entry, its mark is removed.
- This only happens where the game has a record of that exact entry.
- If the game confirms none of the marks in a list, the whole list is left unchanged.
- A copy of your marks is kept in `leonidacollectibles.json` before the first one is removed, and `vise.log` names each removed mark.

The removal of marks has only been tested outside the game.

## Accuracy of missables

- Of the 78 missables that are tracked automatically, 52 are considered reliable. The other 26 show **Marked as collected, but not certain**, because nobody has confirmed them in the game yet. If you remove such a mark, the mod does not set it again.
- 51 entries contain information that is marked as uncertain, for example when something closes.
- Countdowns are approximate, because the story is not played in a strict order.

Do not rely on the mod alone for something you do not want to miss.

## Not yet confirmed in the game

The following should work according to the game's data, but nobody has seen it happen while playing:

- Automatic tracking of messages in a bottle, pool and mini golf
- The finished search for Kirk's effigies
- Fishing spots
- The 26 missables described above
- The meditation spot Ascent

## Clothing

Clothing is tracked separately for Lucia and Jason and cannot be marked manually. The game only exposes the wardrobe of the character you are playing, so play each of them once with the mod installed. Tracking starts in chapter 2, because clothes from chapter 1 may be lost.

## Savegames

- The mod reads your savegames but never writes to them.
- Progress is kept separately for each manual save. If you load another save, its marks are restored.
- The autosave is a single shared slot. Use manual saves if you have more than one playthrough.
- Marks, settings and session history are stored in `scripts\.data\leonidacollectibles.json` in your mod loader's folder.
