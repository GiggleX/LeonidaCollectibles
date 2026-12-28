# Troubleshooting

- [Known issues](#known-issues)
- [Common problems](#common-problems)
- [Restoring CompletionistVI](#restoring-completionistvi)
- [Reporting a problem](#reporting-a-problem)

## Known issues

### An empty black box appears on the map

While hover cards are on, an empty black box can appear next to the selected icon. It is only a visual problem. To avoid it, turn hover cards off with <kbd>H</kbd>, or by holding Y on a controller.

### The mouse no longer turns the camera after using Homestead

After you open and close the Homestead mod, press <kbd>F6</kbd> once. This key controls the mouse lock of VODKA Continued, which Homestead can leave turned off. If you assigned another key to it, press that one.

The problem was seen with Homestead 0.5.0 and VODKA Continued 1.1.0-beta.1. It appears to be caused by Homestead, not by this mod, and has been reported to its author.

### Other limitations

- Typing in the search with a keyboard is experimental, because other mods also react to the keys.
- The ratings of standout vehicles show **TBD**, because they are not known yet.
- Some entries have no known location and therefore no map icon, such as ordinary vehicles and weapons, the Assassin Nipper .38 and the Revolutionary Azure.
- Some locations are approximate, such as those of the messages in a bottle.
- Mission, missable and challenge texts are only available in English. The Spanish and Romanian translations are less complete than the others.

For limits of automatic tracking, see [Progress tracking](progress-tracking.md).

## Common problems

### The menu does not open

1. Check that VISE is installed in the mod loader you start the game with, and that its version is 1.0.1 or newer.
2. Another program or mod may use <kbd>F3</kbd>. Try R3 + D-pad down on a controller, or [change the key in the keybind file](controls-and-settings.md#in-a-file).
3. If you have several mod loaders, run `install.bat` again and choose the one you play with. The installer shows the full path of each one.
4. If you use version 1.2.0, [update the mod](../README.md#updating-and-uninstalling). That version can fail to load if a language other than English is selected manually, or if a very large number of entries, about 1,500 or more, were marked as found. This was only seen in tests and was fixed in 1.2.1.

### Two menus open at once

Another copy of the mod is installed. Close the game and run `install.bat` or `update.bat`. Both look for other copies and offer to move them to `completionist_backup` in your mod loader's folder. Nothing is deleted.

### Pictures are missing

If the game shows a message about `frame_gen_compat`, VISE is using a drawing mode that cannot display pictures. Set the following in `vise.ini` and restart the game. This may turn off frame generation.

```ini
frame_gen_compat = off
```

### The menu shows the wrong controller buttons

With **Button Names** set to **Automatic**, the icons follow the type of controller in use, usually within a second. The wrong icons can still appear for a moment after the game starts.


- DualSense and DualShock controllers show PlayStation buttons.
- Xbox and Nintendo controllers show Xbox buttons. There are no Nintendo icons.
- A controller whose type VISE cannot identify shows PlayStation buttons.

If you switch controllers while the map is open, the hover cards change after you close the map. The icons were confirmed in the game with an 8BitDo controller. Other types and switching between them were only tested with simulated controllers.

To choose the icons yourself, set **Settings > Button Names** to **Xbox** or **PlayStation**. This only affects the icons, not the controls.

In versions before 1.2.2, the mod checked the controller only once, while it loaded, and could show the wrong buttons until the game was restarted.

### The installer does not find the mod loader or the game

The installer checks the settings of known launchers, and searches the desktop, downloads, documents and drives a few folders deep for up to 10 seconds. If your folder is not found, select it when the installer asks for it:

- **Mod loader:** the folder that contains `vise_core.dll` and `scripts`, for example the one of Vodka-continued.
- **Game:** the folder that contains `game_scarlett_master.exe`.

### An entry is not marked as found

Check in [Progress tracking](progress-tracking.md#tracking-by-list) whether the list is tracked automatically. If it is, and the entry is still open after a few minutes, please report it.

### Your progress seems to be gone

Progress is stored [separately for each savegame](progress-tracking.md#savegames). Load the save you used before. The installer also keeps a copy of the previous data as `scripts\.data\completionist.json.before-install`.

## Restoring CompletionistVI

1. Run `uninstall.bat` of this mod.
2. Open `completionist_backup` in your mod loader's folder.
3. Copy the files from there back into `scripts`.

After uninstalling, your progress remains in `scripts\.data\completionist.json` and your keybinds in `scripts\lib\completionist_keys.luau`. You can delete both if you do not need them.

## Reporting a problem

1. In the menu, open **Settings** and select **Report a Problem**. This adds details to `vise.log`.
2. Close the game and run `report.bat` from the folder you installed the mod from. It creates a zip file with your newest savegame, `vise.log` and the mod's own files.
3. [Open an issue](https://github.com/GiggleX/LeonidaCollectibles/issues) and describe the problem, your mod loader, your VISE version and what you were doing. Attach the zip file if you want to.

> [!WARNING]
> Issues on GitHub are public, including every attached file. Anyone who downloads your savegame can probably continue playing from it. `report.bat` explains each file and lets you leave it out. A report without the zip file is helpful too.

See [Contents of a problem report](privacy.md#contents-of-a-problem-report) for details.
