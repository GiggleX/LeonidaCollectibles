# Troubleshooting

- [Known issues](#known-issues)
- [Common problems](#common-problems)
- [Restoring CompletionistVI](#restoring-completionistvi)
- [Reporting a problem](#reporting-a-problem)

## Known issues

### The mouse no longer turns the camera after using Homestead

After you open and close the Homestead mod, press <kbd>F6</kbd> once. This key controls the mouse lock of VODKA Continued, which Homestead can leave turned off. If you assigned another key to it, press that one.

The problem was seen with Homestead 0.5.0 and VODKA Continued 1.1.0-beta.1. It appears to be caused by Homestead, not by this mod, and has been reported to its author.

### Other limitations

- Typing in the search with a keyboard is experimental, because other mods also react to the keys.
- Some ratings of standout vehicles and weapons show `-`, because they are not confirmed.
- After a teleport, it can take a few seconds until the map is up to date. The markers from before stay until then.
- VISE has room for 64 icons of the mod until the game restarts. Subcategories that you turn on after that share an icon on the minimap. On the map, each has its own.
- If you open the map again and go through the entries of a combined marker that already has your waypoint, the waypoint only moves once you close the map. To move it right away, remove it and set it again.
- **Higher Map Marker Limit** is [experimental](user-guide.md#experimental-map-setting) and off by default. If the game crashes with it, turn it off.
- For true completion, the single locations of Wyman's cars are only marked once a car is complete.
- Some entries have no known location and therefore no marker, such as ordinary vehicles and weapons, most cats and the Revolutionary Azure. Some of them have a hint instead.
- Some locations are approximate, such as those of the messages in a bottle. A hint says so where the marker only shows the area, and where a location is most likely correct but not confirmed.
- Most clues and the texts about missions have no German, Spanish, Brazilian Portuguese or Romanian translation yet and appear in English. In Russian, this applies to the clues of random events and of other finds that are new in 1.5. See [Languages](user-guide.md#languages).

For limits of automatic tracking, see [Progress tracking](progress-tracking.md).

## Common problems

### The menu does not open

1. Check that VISE is installed in the mod loader you start the game with, and that its version is 1.1.0 or newer.
2. Another program or mod may use <kbd>F3</kbd>. Try R3 + D-pad down on a controller, or [change the key in the keybind file](controls-and-settings.md#in-a-file).
3. If you have several mod loaders, run `install.bat` again and choose the one you play with. The installer shows the full path of each one and explains when to pick it. See [Choosing the right mod loader](#choosing-the-right-mod-loader).
4. If you use version 1.2.0, [update the mod](../README.md#updating-and-uninstalling). That version can fail to load if a language other than English is selected manually, or if a very large number of entries, about 1,500 or more, were marked. This was only seen in tests and was fixed in 1.2.1.

### Choosing the right mod loader

Some launchers have a normal and a native version, and the mod only works in the folder that the version you play with uses:

- **Darner:** usually the folder that contains `darner.exe`, for both the normal and the native version. On some PCs, VISE runs in Darner's `native` folder instead. The installer recognises this by where VISE is installed and where it ran last, and says which folder is the right one.
- **Tequila:** the `native` folder if **Native PC renderer** is on in the launcher, on the page **Play**. Otherwise the folder above it.

`install.bat` explains this for each folder it finds, and shows which one you played with last if it can tell.

### Two menus open at once

Another copy of the mod is installed. Close the game and run `install.bat` or `update.bat`. Both look for other copies and offer to move them to `leonidacollectibles_backup` in your mod loader's folder. Nothing is deleted.

### Files with the old name `completionist`

Up to version 1.2.2, the names of the mod's files started with `completionist`. Since 1.3.0, they start with `leonidacollectibles`. `install.bat` and `update.bat` copy your progress, settings and keybinds to the new names, check the copies, and then replace the old version. The old files are kept in `leonidacollectibles_backup` in your mod loader's folder, in a folder whose name ends in `_old-names`.

If something goes wrong, the installer restores the old version and tells you what to do. The downloaded package still contains two small files with the old name, `completionist.luau` and `completionist_map.luau`. They make the update from older versions possible and are not installed.

### Changing `frame_gen_compat` back

Up to version 1.2.2, the full menu, the pictures and the marker cards could be missing with VISE's default setting for frame generation. The workaround was to set `frame_gen_compat = off` in `vise.ini`, which turns off frame generation.

The workaround is no longer needed since version 1.3.0. If you used it, you can change it back:

1. Close the game and update the mod.
2. Open `vise.ini` in your mod loader's folder and set this value in the `[vise]` section:

   ```ini
   frame_gen_compat = auto
   ```

3. Start the game.

This was confirmed in the game with Tequila Native. With Vodka-continued, the mod was tested with `frame_gen_compat = off`. `auto` should work there as well. If it doesn't, please [report it](#reporting-a-problem).

If a message says afterwards that the menu cannot be shown, the add-on of the mod may be missing. See the next section.

### "The menu can't be shown" appears, or the mouse does not work

If the mod cannot draw its menu, a message explains why. Tracking still works. The simple menu of earlier versions no longer exists.

| Reason in the message | What to do |
|---|---|
| The add-on is missing or blocked, and VISE's own drawing layer is off | Close the game and run `install.bat` again. If the file disappears again, see [Antivirus warnings](mouse-add-on.md#antivirus-warnings). |
| VISE is too old | Close the game and update VISE. |
| Nothing draws the menu | Restart the game. If that does not help, run `install.bat` again. |
| An error occurred | Close the message and open the menu again, or restart the game. |

If only the mouse does not work, check that `leonida_collectibles_addon.asi` is in the `plugins` folder of your mod loader. If the problem stays, please [report it](#reporting-a-problem).

### Markers are missing on the map

If a message says that the map markers need the mod's add-on, `leonida_collectibles_addon.asi` is missing or blocked. Close the game and run `install.bat` again. If your antivirus program removed the file, restore it there first. See [Antivirus warnings](mouse-add-on.md#antivirus-warnings). The menu and your progress work without it.

If a message says that the map markers stopped working, restart the game.

If you see fewer markers than entries, close ones have [combined](user-guide.md#many-subcategories-on-the-map). Zoom in to see them single, or change **Settings > Markers > Combine Distance**. The game takes about 2,450 markers in total, including its own and those of other mods. This was measured with Darner. Other launchers were not measured.

If the message **Not enough markers** appears on the map, some entries in view have no marker. Zoom in, turn off subcategories you do not need, or set **Settings > Map > Entries per Subcategory** to a lower number. It can also happen when the mod is close to the memory limit that VISE sets for scripts. Marker cards may then show only the name for a moment. **Settings > Map > Higher Map Marker Limit** makes room for more markers, but is [experimental](user-guide.md#experimental-map-setting).

### The menu shows the wrong controller buttons

With **Button Names** set to **Automatic**, the icons follow the type of controller in use, usually within a second. The wrong icons can still appear for a moment after the game starts.

- DualSense and DualShock controllers show PlayStation buttons.
- Xbox and Nintendo controllers show Xbox buttons. There are no Nintendo icons.
- A controller whose type VISE cannot identify shows PlayStation buttons.

If you switch controllers while the map is open, the marker cards change after you close the map. The icons were confirmed in the game with an 8BitDo controller. Other types and switching between them were checked with simulated controllers. If the icons are wrong, please [report it](#reporting-a-problem).

To choose the icons yourself, set **Settings > Menu > Button Names** to **Xbox** or **PlayStation**. This only affects the icons, not the controls.

In versions before 1.2.2, the mod checked the controller only once, while it loaded, and could show the wrong buttons until the game was restarted.

### The installer does not find the mod loader or the game

The installer checks the settings of known launchers, and searches the desktop, downloads, documents and drives a few folders deep for up to 10 seconds. If your folder is not found, select it when the installer asks for it:

- **Mod loader:** the folder that contains `vise_core.dll` and `scripts`, for example the one of Vodka-continued.
- **Game:** the folder that contains `game_scarlett_master.exe`.

### An entry is not marked as collected

Check in [Progress tracking](progress-tracking.md#tracking-by-subcategory) whether the subcategory is tracked automatically. If it is, and the entry is still open after a few minutes, please report it.

### Your progress seems to be gone

Progress is stored [separately for each savegame](progress-tracking.md#savegames). Load the save you used before.

Each time you install or update, the installer first copies your marks and settings. The copies are in `scripts\.data` in your mod loader's folder:

- `leonidacollectibles.json.before-install` is the newest one.
- Since 1.5.1, older ones stay next to it, with the date and time their marks were last saved in the name, for example `leonidacollectibles.json.before-install_2027-01-01_12-30-00`. The five newest of these and the oldest are kept.

To go back to a copy:

1. Close the game.
2. Move `leonidacollectibles.json` to another folder, so that you still have it.
3. Duplicate the copy you want in the same folder, and rename the duplicate to `leonidacollectibles.json`.

A copy contains all savegames and your settings. What you marked after it was made is missing.

## Restoring CompletionistVI

1. Run `uninstall.bat` of this mod.
2. Open `leonidacollectibles_backup` in your mod loader's folder, and in it the folder with the date of the installation. If you first installed the mod with version 1.2.2 or older, look in `completionist_backup` instead.
3. Copy the files from there back into `scripts`.

After uninstalling, your progress remains in `scripts\.data\leonidacollectibles.json` and your keybinds in `scripts\lib\leonidacollectibles_keys.luau`. You can delete both if you do not need them.

## Reporting a problem

1. In the menu, open **Settings > Help & About** and select **Report a Problem**. This adds details to `vise.log`.
2. Close the game and run `report.bat` from the folder you installed the mod from. Press <kbd>Enter</kbd> to include your newest savegame, `vise.log` and the mod's own files, or type the numbers of the files you want to include. It then creates a zip file.
3. [Open an issue](https://github.com/GiggleX/LeonidaCollectibles/issues/new/choose) with the form **Report a problem**. It asks for your launcher, the version of the mod, a description and the zip file.

> [!WARNING]
> Issues on GitHub are public, including every attached file. Anyone who downloads your savegame can probably continue playing from it. `report.bat` explains each file and lets you choose which ones to include. If you do not want to share these files, or `report.bat` does not work, add a screenshot instead.

See [Contents of a problem report](privacy.md#contents-of-a-problem-report) for details.

For ideas and wishes, use the form **Suggest a feature** on the same page. It does not ask for files.
