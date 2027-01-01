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
| Start a tour (on a subcategory) | <kbd>Space</kbd> | X | Square |
| Search (in the first column) | <kbd>Space</kbd> | X | Square |
| Change the sorting of a subcategory: closest, name or set | <kbd>Y</kbd> | Y | Triangle |
| Go to the nearest entry and set a route to it | <kbd>F</kbd> | LS | L3 |
| Show a subcategory on the map, or remove it (on a category: all its subcategories) | <kbd>M</kbd> | LT | L2 |
| Filter: to collect, collected, all | <kbd>V</kbd> | View | Share |
| Show or hide groups | <kbd>G</kbd> | RS | R3 |
| Type and sorting of vehicles | <kbd>Y</kbd> or <kbd>G</kbd> | Y or RS | Triangle or R3 |
| Pick a location of an entry that has several | <kbd>Right</kbd>, then <kbd>Up</kbd> / <kbd>Down</kbd> and <kbd>Enter</kbd> | D-pad right, then up / down and A | D-pad right, then up / down and Cross |
| Go to an entry named under **Needed to complete**, or to an animal of a hunting area | <kbd>Right</kbd>, then <kbd>Up</kbd> / <kbd>Down</kbd> and <kbd>Enter</kbd> | D-pad right, then up / down and A | D-pad right, then up / down and Cross |
| Return from there | <kbd>Backspace</kbd> | B | Circle |
| Scroll long details | <kbd>Page Up</kbd> / <kbd>Page Down</kbd> | Right stick | Right stick |
| Reveal a hidden mission (press twice) | <kbd>R</kbd> | RS | R3 |
| Show a safe code | <kbd>C</kbd> | LS | L3 |
| Copy a guide's link | <kbd>L</kbd> | RS | R3 |
| Teleport (press twice, if [turned on](user-guide.md#teleport)) | <kbd>T</kbd> | RT | R2 |

LS has two uses: on an entry with a code it shows the code, everywhere else it goes to the nearest entry. If you changed a shortcut before version 1.5, your choice stays. Sorting then has no button if Y was already in use, and you can pick one under **Settings > Keybinds**.

In the search field, <kbd>Left</kbd>, B or a right-click return to the category that was open, also while you pick letters with a controller. <kbd>Backspace</kbd> deletes a letter there. <kbd>Esc</kbd> closes the menu, as everywhere in it.

With the mouse, click to select, scroll to move through a list, and right-click to go back.

In a vehicle, LT and RT only work while it is standing still. If you tap one of them while driving, the menu says "Stop the vehicle first."

## Map controls

These work while the game's map is open.

| Action | Keyboard | Controller |
|---|---|---|
| Mark the selected entry, or remove the mark (press twice) | <kbd>Y</kbd> | Y / Triangle |
| Turn marker cards on or off | <kbd>H</kbd> | Hold Y / Triangle |
| Hide or show the mod's markers | <kbd>J</kbd> | L3 + R3 |
| Next entry on a [combined marker](user-guide.md#many-subcategories-on-the-map) | <kbd>N</kbd> | X / Square, short press |
| Show the code of a safe on its marker card, or hide it | <kbd>C</kbd> | LS / L3, short press |
| Teleport (press twice, then close the map; if turned on) | <kbd>T</kbd> | Hold X / Square, then press it again |

The game uses some buttons on its map itself. X, Y, LS and RS work there. LT, RT and the D-pad may not work, and **Settings > Keybinds** warns you if you pick one of them. If you had assigned X to another map action before version 1.4.0, the next entry on a combined marker uses another free button.

With the map closed, R3 + D-pad right also turns marker cards on or off.

## Changing shortcuts

![The Keybinds settings with keyboard and controller shortcuts](images/menu-keybinds.jpg)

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

The settings are divided into eight groups. The pictures were created from the mod's code, not taken in the game.

![The Menu settings with the theme selected](images/menu-settings.jpg)

- **On/off settings** have a switch. Enter, or A on the controller, flips it.
- **Settings with several choices** show the current one and ">". Right (arrow key, D-pad or stick) or Enter opens the choices, and left leads back. Nothing changes until you select one.
- **Actions**, such as **Clear the Map**, have a button with a word on it. Only Enter or a click runs them.
- **A gold dot** marks a setting that differs from its default. **Back to default**, shown at the bottom left, puts back only that setting.
- **Pale settings** have no effect at the moment, because they need another setting. You can still change them, and the details say what they need.

### Menu

| Setting | Default | Description |
|---|---|---|
| Language | Automatic | Follows the game's language, or uses the one you select. See [Languages](user-guide.md#languages). |
| Theme | Vice | One of six color themes. |
| UI Scale | 100% | Size of the menu and marker cards: 75, 100 or 125%. |
| Button Names | Automatic | Xbox or PlayStation button icons. **Automatic** follows the controller in use. |
| Distance Units | Automatic | **Metric** (metres and kilometres) or **Imperial** (feet and miles). **Automatic** follows the measurement system in the game's own settings, and uses metres if the mod cannot read it. |
| Sort Subcategories | Standard | Order of the subcategories within a category. |
| Sort Entries | Closest | Sorts entries by distance, name or group. |
| Also Nearby | Off | Lists other open entries close by at the end of an entry's details in the menu. |
| Message Position | Top right | Where the mod's messages appear on the screen. The missables warning has its own place. |

The six themes, from left to right and top to bottom: Vice, Tide, Dusk, Paper, Night and Ember.

![The menu in all six color themes](images/menu-themes.jpg)

**Menu Categories** hides categories or changes their order. Hidden categories are still tracked.

### Progress

| Setting | Default | Description |
|---|---|---|
| Completion Goal | Completionist | What the menu counts and shows: **Completionist**, **100%**, or **100%, rest hidden**. See [Completion modes](user-guide.md#completion-modes). |
| Count Meteorites | Off | Meteorites come back after you pick them up, so they are an Extra. On: they count for true completion. |
| Content You Don't Have | Hidden | Shows the entries of the Ultimate Edition, the Vintage Vice City Pack and GTA+ even if they aren't active in your game. See [Content you don't have](user-guide.md#content-you-dont-have). |
| Manually Mark as Collected | Where needed | Decides whether you can mark entries that the game tracks. See [Manual marks](progress-tracking.md#manual-marks). |
| Ask Before Marking | On | Asks once more before an entry is marked by hand, in the menu and on the map. With this off, one press marks it. Removing a mark always asks. |
| Progress Box | Off | Shows a small progress display on the screen. |

**Sessions** shows what you collected in this and earlier sessions.

### Story & Missables

| Setting | Default | Description |
|---|---|---|
| Story & Tasks | Hidden | Shows story missions and optional tasks. |
| Mission Spoilers | Hidden | Shows the names and descriptions of missions you have not completed. |
| Equipment Spoilers | Hidden | Shows every tool, also those you do not have yet, and lets hints name them. |
| Cheat Spoilers | Hidden | Shows every cheat, also those you have not unlocked. |
| Later Missables | Hidden | Shows missables of chapters you have not reached. Contains spoilers. |
| Missables | On | Shows the Missables category and its messages. |
| Warning | Off | Shows a warning before something closes, and sets how many story missions in advance. It stays until you look at one of its entries in the menu, or hold the key that opens the menu. The setup of a new installation suggests 3 missions. The default was 3 missions before 1.4.0, and an update keeps your setting. Needs **Missables**. |
| Warning Style | Detailed | **Detailed** shows one entry at a time, with picture and guide. **Compact** is a small strip that opens the details in the menu. Needs a **Warning** of at least one mission. |

### Map

| Setting | Default | Description |
|---|---|---|
| Markers on Map | On | Shows the markers of your subcategories on the map. The minimap keeps them when this is off. |
| Marker Cards | On | Shows the marker cards on the map. |
| Map Rows | Story + own row | Which row of the game's map legend contains the subcategories. If the map flickers, choose **Story row**. **Own row only** is on trial. |
| Entries per Subcategory | All of them | Limits how many open entries of a subcategory are shown, closest first. |
| Nearby on Minimap | 300 m | Distance at which open entries appear on the minimap, or off. The default was 100 m before 1.3.0, and an update keeps your setting. |
| Nearby Messages | Off | Shows a message when an entry appears on the minimap. The update to 1.3.0 turns this off once. Needs **Nearby on Minimap**. |

**Everything for 100%** shows the 200 closest entries that still count for 100%, and **Clear the Map** removes all subcategories. **Restore Last Selection** puts back what **Clear the Map** or **All off the map** removed last.

### Markers

| Setting | Default | Description |
|---|---|---|
| Circle Size | 60 m | Size of the circles of tours and **Show on map**, or off. Whole subcategories have markers only. |
| Combine Distance | Automatic | How close markers are on the map when they combine. See [Many subcategories on the map](user-guide.md#many-subcategories-on-the-map). |
| Combined Subcategories | Stunts, animals, safes, clothing and books | A page with 15 sets of related subcategories that can combine with each other. |
| Higher Map Marker Limit | Off | Experimental. Raises the limit from 2,350 to 3,100 markers in total, after a restart of the game. See [Experimental map setting](user-guide.md#experimental-map-setting). |

**Icon Colors** changes the color of each subcategory, sorted by category. **Own Color** at the end of the choices takes any color as a code such as `#FF8800`: type it, or pick a digit with left and right and change it with up and down. **Reset Icon Colors** at the end of the page puts all of them back to default.

### Routes

| Setting | Default | Description |
|---|---|---|
| Auto Next Waypoint | On | Continues to the closest entry of the same kind. |
| Tour Length | 10 stops | 5, 10, 15 or 20 stops. |
| Teleport | Off | Adds teleport to the menu and the marker cards. |

### Keybinds

See [Changing shortcuts](#changing-shortcuts). **Reset Keybinds** at the end of the list puts all shortcuts back to default and leaves your other settings unchanged.

### Help & About

| Setting | Default | Description |
|---|---|---|
| Update Notice | On | Checks GitHub for a newer version. See [Network access](mouse-add-on.md#network-access). |

**Check for Updates** looks for a newer version at once and needs the [included add-on](mouse-add-on.md). The group also contains the **Menu Guide**, **Setup** (see [Setup](user-guide.md#setup)), **Report a Problem**, the installed version, the link to the mod on **Fluxer** and **Reset Settings**. Resetting restores all settings and keybinds and leaves your progress unchanged. This also turns the missables warnings off, because off is their default.
