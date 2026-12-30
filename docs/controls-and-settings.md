# Controls and settings

The bottom of the menu shows the controls that are available at that moment, for the mouse, keyboard or controller, whichever you used last. This page lists the defaults.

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
| Mark as collected or done, or remove the mark | <kbd>Space</kbd> | X | Square |
| Start a tour (on a list) | <kbd>Space</kbd> | X | Square |
| Search (in the first column) | <kbd>Space</kbd> | X | Square |
| Go to the nearest entry | <kbd>F</kbd> | Y | Triangle |
| Show a list on the map, or remove it (on a category: all its lists) | <kbd>M</kbd> | LT | L2 |
| Filter: to collect, collected, all | <kbd>V</kbd> | View | Share |
| Switch between groups and one list; category and sorting of vehicles | <kbd>G</kbd> | RS | R3 |
| Next location of the same entry | <kbd>N</kbd> | RS | R3 |
| Reveal a hidden mission (press twice) | <kbd>R</kbd> | RS | R3 |
| Show a safe code | <kbd>C</kbd> | LS | L3 |
| Copy a guide's link | <kbd>L</kbd> | RS | R3 |
| Teleport (press twice, if [turned on](user-guide.md#teleport)) | <kbd>T</kbd> | RT | R2 |

With the mouse, click to select, scroll to move through a list, and right-click to go back.

In a vehicle, LT and RT only work while it is standing still.

## Map controls

These work while the game's map is open.

| Action | Keyboard | Controller |
|---|---|---|
| Mark the selected entry, or remove the mark (press twice) | <kbd>Y</kbd> | Y / Triangle |
| Turn hover cards on or off | <kbd>H</kbd> | Hold Y / Triangle |
| Hide or show the mod's icons | <kbd>J</kbd> | L3 + R3 |
| Next place of a [combined marker](user-guide.md#many-lists-on-the-map) | <kbd>N</kbd> | X / Square, short press |
| Teleport (press twice, then close the map; if turned on) | <kbd>T</kbd> | Hold X / Square, then press it again |

The game uses some buttons on its open map itself. X, Y, LS and RS work there. LT, RT and the D-pad may not work, and **Settings > Keybinds** warns you if you pick one of them. If you had assigned X to another map action before version 1.4.0, the next place of a combined marker uses another free button.

With the map closed, R3 + D-pad right also turns hover cards on or off.

## Changing shortcuts

![The Keybinds page with keyboard and controller shortcuts](images/menu-keybinds.jpg)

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
scripts\lib\leonidacollectibles_keys.luau
```

The file explains the format and lists all actions. For example, this line changes the key that opens the menu to F7:

```lua
open_menu = "F7",
```

The most recent change applies, whether you made it in the file or in the menu. Updates do not overwrite the file.

## Settings

The settings are divided into groups. The pictures were created from the mod's code, not taken in the game.

![The General settings with the theme selected](images/menu-settings.jpg)

### General

| Setting | Default | Description |
|---|---|---|
| Language | Automatic | Follows the game's language, or uses the one you select. See [Languages](user-guide.md#languages). |
| Theme | Vice | One of six colour themes. |
| UI Scale | 100% | Size of the menu and hover cards: 75, 100 or 125%. |
| Button Names | Automatic | Xbox or PlayStation button icons. **Automatic** follows the controller in use. |
| Sort Pages | Standard | Order of the lists within a category. |
| Sort Lists | Closest | Sorts entries by distance, name or group. |
| Progress Box | Off | Shows a small progress display on the screen. |

The six themes, from left to right and top to bottom: Vice, Tide, Dusk, Paper, Night and Ember.

![The menu in all six colour themes](images/menu-themes.jpg)

**Menu Pages** hides categories or changes their order. Hidden categories are still tracked.

### Counting

| Setting | Default | Description |
|---|---|---|
| Completionist Mode | On | Counts true completion, or only what 100% requires. See [Completion modes](user-guide.md#completion-modes). |
| Hide Extras | Off | Hides lists that 100% does not require. Only works with Completionist Mode off. |
| Manually Mark as Collected | Where needed | Decides whether you can mark entries that the game tracks. See [Manual marks](progress-tracking.md#manual-marks). |

**Sessions** shows what you collected in this and earlier sessions.

### Story & Missables

| Setting | Default | Description |
|---|---|---|
| Story & Tasks | Hidden | Shows story missions and optional tasks. |
| Mission Spoilers | Hidden | Shows the names and descriptions of missions you have not completed. |
| Missables | On | Shows the Missables category and its messages. |
| Missables: Warning | Off | Shows a warning before something closes, and sets how many story missions in advance. The default was 3 missions before 1.4.0, and an update keeps your setting. |
| Missables: Later Chapters | Hidden | Shows missables of chapters you have not reached. Contains spoilers. |

### Map

| Setting | Default | Description |
|---|---|---|
| Collectibles on Map | On | Shows your lists on the large map. |
| Lists Show In | Story + own row | Which row of the game's map legend contains the lists. If the map flickers, choose **Story row**. **Own row only** is on trial. |
| Spots on the Map | All of them | Limits how many open entries of a list are shown, closest first. |
| Too Many Markers | Combine close ones | What happens if your lists have more places than the map can hold. **Single ones and a warning** combines nothing and leaves out the farthest. See [Many lists on the map](user-guide.md#many-lists-on-the-map). |
| Split Markers (experimental) | Off | Splits combined markers up while you zoom in on the open map. See [Experimental map settings](user-guide.md#experimental-map-settings). |
| Higher Map Marker Limit (experimental) | Off | Raises the limit from 2,350 to 3,100 markers in total, after a restart of the game. See [Experimental map settings](user-guide.md#experimental-map-settings). |
| Hover Cards | On | Shows the cards on the map. |
| Circle Size | 60 m | Size of the circles around entries, or off. |

**Icon Colours** changes the colour of each list. **Everything for 100%** shows the 200 closest entries that still count for 100%, and **Clear the Map** removes all lists.

### Nearby & Routes

| Setting | Default | Description |
|---|---|---|
| Nearby on Minimap | 300 m | Distance at which open entries appear on the minimap, or off. The default was 100 m before 1.3.0, and an update keeps your setting. |
| Nearby Messages | Off | Shows a message when an entry appears on the minimap. The update to 1.3.0 turns this off once. |
| Hint Area | Exact spot | Shows a circle of 5 to 150 m instead of the exact location. |
| Auto Next Destination | On | Continues to the closest entry of the same kind. |
| Tour Length | 10 stops | 5, 10, 15 or 20 stops. |
| Teleport | Off | Adds teleport to the menu and the hover cards. |

### Help & About

| Setting | Default | Description |
|---|---|---|
| Update Notice | On | Checks GitHub for a newer version. See [Network access](mouse-add-on.md#network-access). |

This group also contains the **Menu Guide**, **Report a Problem** and **Reset Settings**. Resetting restores all settings and keybinds and leaves your progress unchanged. This also turns the missables warnings off, because off is their default.
