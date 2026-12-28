# Mouse add-on

The optional add-on provides three features that a VISE script cannot provide itself:

- **Mouse support in the menu:** point, click and scroll. The camera does not move while the menu is open. A right-click goes back.
- **Update notice:** a message in the game when a newer version of the mod is available.
- **Link copying:** copies the link of a missables guide to the clipboard. Requires version 1.2.0 or newer of the mod.

The mod works fully without it, using a keyboard or controller.

## Requirements

- Leonida Collectibles 1.1.0 or newer
- GTA VI 1.0.2.1
- VISE 1.1.0 or newer

## Installing, updating and uninstalling

1. Install Leonida Collectibles first.
2. Download the file whose name starts with `Optional-Mouse-Addon` from the [latest release](https://github.com/GiggleX/LeonidaCollectibles/releases/latest).
3. Close the game, extract the file and run its `install.bat`.

To update the add-on, install the new version the same way. The mod's own `update.bat` does not update it. To remove the add-on, run its `uninstall.bat`.

## Network access

The add-on asks GitHub for the number of the newest version when the game starts and every 30 minutes. It sends no information about you, and it does not download or install anything. As with any website, GitHub sees your IP address.

You can turn this off with **Update Notice** in the mod's settings. The add-on then only goes online when you select the update check in the **Menu Guide**.

## Clipboard

The add-on only writes `https` links to the clipboard, and only when you select the copy action. It never reads the clipboard and never opens links.

## Antivirus warnings

Antivirus programs may flag the add-on. It is a new, unsigned file that reads mouse input, writes to the clipboard and goes online. If your antivirus blocks it, leave it out. Only the three features above are lost.

The [source code](../addon/README.md) is available, so you can review it and build the file yourself.

## Licence

The add-on uses the same licence as the mod, [GPL-3.0](../LICENSE.txt), and includes the VISE SDK (MIT).
