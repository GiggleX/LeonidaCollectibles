# Progress tracking

The mod can only track what the game records. For some things the game remembers each item, for others only a total, and for some nothing at all. This page describes what that means for each list.

- [Tracking by list](#tracking-by-list)
- [Items found before installation](#items-found-before-installation)
- [Manual marks](#manual-marks)
- [Accuracy of missables](#accuracy-of-missables)
- [Not yet confirmed in the game](#not-yet-confirmed-in-the-game)
- [Clothing](#clothing)
- [Savegames](#savegames)

## Tracking by list

### Automatic

These lists read a record of each entry from the game:

- **Collectibles:** trading cards, flamingos, WAiNK locations and other posters, street art, playlists, luxury watches, style magazines, magazines and books, book swaps
- **Crime:** gang operations, banks, vaults, payday loans, smash 'n' grabs, stick ups, drive-throughs, drug labs, Kitty Litter labs
- **Activities:** hoops, stunts, race challenges, drone trials, meditation spots
- **Vehicles and weapons:** vehicles, standout vehicles, weapons, weapon variants, garages
- **Nature and sea:** animals, Bret's decks, fish, underwater finds, gold doubloons, Ocio wreck

Some entries count together:

- A watch or playlist that can be found in several places counts once.
- Magazines and books are tracked by title. A title that exists in several places counts once.
- Robberies count as complete once you have taken everything the game asks for, not when you first rob the place.

### Automatic, checked against the game's total

Races, challenges, video games, pool, mini golf, messages in a bottle and meteorites are only marked while the individual records add up to the game's own total.

If they do not add up, the mod does not guess. The menu shows this, and you mark the entries yourself. Meteorites are the exception: the mod then marks the closest one when the game's total goes up while you play.

### Automatic once a group is complete

- **Kenton's dive sites:** when you have found all treasures of a wreck.
- **Wyman's cars:** when you have completed all locations of a car.

### Partly automatic

| List | Tracked automatically |
|---|---|
| Missables | 78 of 118 |
| Gym memberships | 8 of 10 |
| Shooting ranges | The 12 with medals |
| Meteorites | 297 of 311 can be told apart |
| SCOOP containers | When you open them |

### Manual

The game has no usable record of these, so you mark them yourself:

- Safes, with and without a code
- Towable ATMs
- Arcade machines
- Kirk's effigies
- Secrets and easter eggs
- 40 of the missables

## Items found before installation

Most automatic lists also recognise what you found before you installed the mod. There are three exceptions:

- **Gold doubloons:** in the savegame used for testing, the game counted six, but had no record of which ones. The cause is unknown. If the game's total is higher than the number of marked entries, mark the missing ones manually.
- **SCOOP containers:** earlier ones are only recognised if the game still keeps them in its list. Check the rest yourself.
- **Manual lists** start empty.

## Manual marks

By default, you cannot manually mark an entry that the mod tracks reliably, because a wrong mark would hide something you still need. To mark any entry, set **Manual Ticks** to **Everything** in the settings.

With the default setting, the mod also compares your manual marks with the game, after a savegame is loaded and every few minutes:

- If the game reports twice that you do not have an entry, its mark is removed.
- This only happens where the game has a record of that exact entry.
- If the game confirms none of the marks in a list, the whole list is left unchanged.
- A copy of your marks is kept in `completionist.json` before the first one is removed, and `vise.log` names each removed mark.

The removal of marks has only been tested outside the game.

## Accuracy of missables

- Of the 78 missables that are tracked automatically, 52 are considered reliable. The other 26 show **Ticked, but not certain**, because nobody has confirmed them in the game yet. If you remove such a mark, the mod does not set it again.
- 51 entries contain information that is marked as uncertain, for example when something closes.
- Countdowns are approximate, because the story is not played in a strict order.

Do not rely on the mod alone for something you do not want to miss.

## Not yet confirmed in the game

The following should work according to the game's data, but nobody has seen it happen while playing:

- Automatic tracking of messages in a bottle, pool and mini golf
- The 26 missables described above
- The meditation spot Ascent

The mod has been tested with the savegames of one player.

## Clothing

Clothing is tracked separately for Lucia and Jason and cannot be marked manually. The game only exposes the wardrobe of the character you are playing, so play each of them once with the mod installed. Tracking starts in chapter 2, because clothes from chapter 1 may be lost.

## Savegames

- The mod reads your savegames but never writes to them.
- Progress is kept separately for each manual save. If you load another save, its marks are restored.
- The autosave is a single shared slot. Use manual saves if you have more than one playthrough.
- Marks, settings and session history are stored in `scripts\.data\completionist.json` in your mod loader's folder.
