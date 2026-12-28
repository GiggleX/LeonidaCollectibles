# Controls and settings

The bottom of the menu shows the controls that are available at that moment. This page lists the defaults.

- [General shortcuts](#general-shortcuts)
- [Menu controls](#menu-controls)
- [Map controls](#map-controls)
- [Changing shortcuts](#changing-shortcuts)
- [Settings](#settings)

On controllers, **LS** and **RS** mean pressing the left or right stick. PlayStation names: LB/RB are L1/R1, LT/RT are L2/R2, and LS/RS are L3/R3.

## General shortcuts

| Action | Keyboard | Controller |
|---|---|---|
| Open or close the menu | <kbd>F3</kbd> | R3 + D-pad down |
| Go to the nearest open entry, with the menu closed | Not assigned | R3 + D-pad up |

## Menu controls

| Action | Keyboard | Xbox | PlayStation |
|---|---|---|---|
| Move | Arrow keys | D-pad or left stick | D-pad or left stick |
| Previous or next category | <kbd>Q</kbd> / <kbd>E</kbd> | LB / RB | L1 / R1 |
| Open, set a route | <kbd>Enter</kbd> | A | Cross |
| Back, close | <kbd>Backspace</kbd> | B | Circle |
| Mark as found, or remove the mark | <kbd>Space</kbd> | X | Square |
| Start a tour (on a list) | <kbd>Space</kbd> | X | Square |
| Search (in the first column) | <kbd>Space</kbd> | X | Square |
| Go to the nearest entry | <kbd>F</kbd> | Y | Triangle |
| Show a list on the map, or remove it | <kbd>M</kbd> | LT | L2 |
| Filter: to find, found, all | <kbd>V</kbd> | View | Share |
| Switch between groups and one list; category and sorting of vehicles | <kbd>G</kbd> | RS | R3 |
| Next location of the same entry | <kbd>N</kbd> | RS | R3 |
| Reveal a hidden mission (press twice) | <kbd>R</kbd> | RS | R3 |
| Show a safe code | <kbd>C</kbd> | LS | L3 |
| Copy a guide's link ([mouse add-on](mouse-add-on.md) required) | <kbd>L</kbd> | RS | R3 |
| Teleport (press twice, if [turned on](user-guide.md#teleport)) | <kbd>T</kbd> | RT | R2 |

In a vehicle, LT and RT only work while it is standing still.

## Map controls

These work while the game's map is open.

| Action | Keyboard | Controller |
|---|---|---|
| Mark the selected entry, or remove the mark (press twice) | <kbd>Y</kbd> | Y / Triangle |
| Turn hover cards on or off | <kbd>H</kbd> | Hold Y / Triangle |
| Hide or show the mod's icons | <kbd>J</kbd> | L3 + R3 |
| Teleport (press twice, then close the map; if turned on) | <kbd>T</kbd> | X / Square |

With the map closed, R3 + D-pad right also turns hover cards on or off.

## Changing shortcuts

### In the menu

1. Open **Settings > Keybinds** and choose an action.
2. Press <kbd>Enter</kbd> or A, then press the new key or button.

<kbd>Backspace</kbd> or B cancels. <kbd>Delete</kbd> or LB alone turns the shortcut off. The shortcut that opens the menu has to be pressed a second time to confirm it.

If two actions use the same key in the same place, the upper one works. The lower one is highlighted and stays off until you choose another key.

Some keys are reserved:

- The functions of the arrow keys, <kbd>Enter</kbd>, <kbd>Backspace</kbd>, A, B, LB and RB in the menu cannot be changed.
- <kbd>F4</kbd> (used by VISE), <kbd>F5</kbd>, <kbd>F6</kbd> and <kbd>F8</kbd> to <kbd>F11</kbd> (used by VODKA) cannot be assigned.

### In a file

If you cannot open the menu because <kbd>F3</kbd> is already in use, edit this file in your mod loader's folder before you start the game:

```text
scripts\lib\completionist_keys.luau
```

The file explains the format and lists all actions. For example, this line changes the key that opens the menu to F7:

```lua
open_menu = "F7",
```

The most recent change applies, whether you made it in the file or in the menu. Updates do not overwrite the file.

## Settings

### Main settings

| Setting | Default | Description |
|---|---|---|
| Language | Automatic | Follows the game's language, or uses the one you select. |
| Manual Ticks | Where needed | Decides whether you can mark entries that the game tracks. See [Manual marks](progress-tracking.md#manual-marks). |
| Missables | On | Shows the Missables category and its messages. |
| Missables: Warning | 3 missions | How many story missions in advance a warning appears. |
| Missables: Later Chapters | Hidden | Shows missables of chapters you have not reached. Contains spoilers. |
| Completionist Mode | On | Counts everything, or only what 100% requires. |
| Hide Extras | Off | Hides lists that 100% does not require. Only works with Completionist Mode off. |
| Story & Tasks | Hidden | Shows story missions and optional tasks. |
| Mission Spoilers | Hidden | Shows the names and descriptions of missions you have not completed. |
| UI Scale | 100% | Size of the menu and hover cards: 75, 100 or 125%. |
| Sort Lists | Closest | Sorts entries by distance, name or group. |
| Sort Pages | Standard | Order of the lists within a category. |
| Teleport | Off | Adds teleport to the menu and the hover cards. |
| Auto Next Destination | On | Continues to the closest entry of the same kind. |
| Tour Length | 10 stops | 5, 10, 15 or 20 stops. |
| Progress Box | Off | Shows a small progress display on the screen. |
| Theme | Vice | One of six colour themes. |
| Button Names | Automatic | Xbox or PlayStation button icons. **Automatic** shows Xbox buttons if VISE detects a compatible controller while the mod loads, and PlayStation buttons otherwise. |
| Update Notice | On | Only with the [mouse add-on](mouse-add-on.md). Checks GitHub for a newer version. |

**Menu Pages** hides categories or changes their order. Hidden categories are still tracked. **Reset Settings** restores all settings and keybinds and leaves your progress unchanged.

### Map settings

These are under **Settings > Map**.

| Setting | Default | Description |
|---|---|---|
| Hint Area | Exact spot | Shows a circle of 5 to 150 m instead of the exact location. |
| Nearby on Minimap | 100 m | Distance at which open entries appear on the minimap, or off. |
| Nearby Messages | On | Shows a message when an entry appears on the minimap. |
| Spots on the Map | All of them | Limits how many open entries of a list are shown, closest first. |
| Lists Show In | Story + own row | Which row of the game's map legend contains the lists. If the map flickers, choose **Story row**. |
| Collectibles on Map | On | Shows your lists on the large map. |
| Hover Cards | On | Shows the cards on the map. |
| Circle Size | 60 m | Size of the circles around entries, or off. |

The same page has two actions: **Everything for 100%** shows the 200 closest entries that still count for 100%, and **Clear the Map** removes all lists. The colour of each list is under **Settings > Icon Colours**.
