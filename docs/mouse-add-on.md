# Included add-on

Leonida Collectibles consists of scripts and one small program file, the add-on `leonida_collectibles_addon.asi`. It does what a VISE script cannot do itself. It has been part of the download since version 1.3.0 and is required since 1.5.0, because the markers on the map need it. Before 1.3.0, it was a separate, optional download.

- [Functions](#functions)
- [Installing, updating and uninstalling](#installing-updating-and-uninstalling)
- [Antivirus warnings](#antivirus-warnings)
- [Network access](#network-access)
- [Clipboard](#clipboard)
- [Licence](#licence)

## Functions

- **Display:** draws the menu and the marker cards where VISE's own drawing layer is turned off, for example by its setting for frame generation. Where VISE's layer is on, VISE draws them.
- **Mouse support in the menu:** point, click and scroll. The camera does not move while the menu is open. A right-click goes back.
- **Update notice:** a message in the game when a newer version of the mod is available.
- **Link copying:** copies the link of a missables guide to the clipboard.
- **Markers on the map:** while the map is open, the add-on moves the mod's own markers and changes their icons in the game's memory, so that they combine and separate as you zoom. It keeps the locations of the entries for this. It also removes the empty black box that the game could draw next to the selected marker. When the map closes, it puts everything back. See [Many subcategories on the map](user-guide.md#many-subcategories-on-the-map) and [Performance and map system](performance.md).
- **Higher Map Marker Limit** (experimental, off by default): changes one instruction of the game in memory while the game starts, so that it takes 3,100 markers instead of 2,350.

**Higher Map Marker Limit** only runs if you turn it on. See [Experimental map setting](user-guide.md#experimental-map-setting). Neither of the last two changes the game's files, your savegames or other mods' markers.

The add-on requires VISE 1.1.0 or newer and game version 1.0.2.1. On other versions of the game it stays off.

## Installing, updating and uninstalling

`install.bat`, `update.bat` and `uninstall.bat` of the mod include the add-on. It is placed in the `plugins` folder of your mod loader.

If you installed version 1.0.0 or 1.1.0 of the add-on separately, it is replaced. If it cannot be replaced, the old file stays and `install.bat` tells you.

The add-on keeps the setting **Higher Map Marker Limit** in a small text file next to it, one for each launcher, for example `leonida_collectibles_addon.darner.limit.txt`. Updates keep this file, and `uninstall.bat` removes it.

## Antivirus warnings

Antivirus programs may wrongly report the add-on as harmful. The file is new and has no digital signature. It also reads mouse input while the menu is open, which some harmful programs do as well. In addition, it can write links to the clipboard, go online and change values in the game's memory for the map markers.

If your antivirus removes or blocks the file, the mod keeps working:

| | Without the add-on |
|---|---|
| Progress tracking, and keyboard and controller support | Not affected |
| Markers on the map | Not available. A message explains why. |
| Mouse support, update notice, link copying, higher marker limit | Not available |
| Menu and marker cards, if VISE's drawing layer is on | Not affected |
| Menu and marker cards, if VISE's drawing layer is off | Not available. A message explains why when you open the menu. |

`install.bat` tells you if the file disappears during the installation. If it disappears later, a message appears in the game when a subcategory is on the map, or when VISE's drawing layer is off. The removal by an actual antivirus program has not been tested.

You do not need to turn off your antivirus to use the mod. If you want to check the file, the [source code](../addon/README.md) is public, and you can build it yourself. With every change, GitHub builds the file again and checks that it is identical to the one in the download. You can also send the file to the maker of your antivirus program for review.

## Network access

While **Settings > Help & About > Update Notice** is on, the add-on asks GitHub for the number of the newest version and a short line on what is new when the game starts and every 30 minutes. It sends no information about you, and it does not download or install anything. As with any website, GitHub sees your IP address.

With **Update Notice** off, the add-on only goes online when you select **Settings > Help & About > Check for Updates**.

## Clipboard

The add-on only writes `https` links to the clipboard, and only when you select the copy action. It never reads the clipboard and never opens links.

## Licence

The add-on uses the same licence as the mod, [GPL-3.0](../LICENSE.txt), and includes the VISE SDK (MIT).
