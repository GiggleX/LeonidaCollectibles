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

1. Check that VISE is installed in the mod loader you start the game with, and that its version is 1.1.0 or newer.
2. Another program or mod may use <kbd>F3</kbd>. Try R3 + D-pad down on a controller, or [change the key in the keybind file](controls-and-settings.md#in-a-file).
3. If you have several mod loaders, run `install.bat` again and choose the one you play with. The installer shows the full path of each one and explains when to pick it. See [Choosing the right mod loader](#choosing-the-right-mod-loader).
4. If you use version 1.2.0, [update the mod](../README.md#updating-and-uninstalling). That version can fail to load if a language other than English is selected manually, or if a very large number of entries, about 1,500 or more, were marked as found. This was only seen in tests and was fixed in 1.2.1.

### Choosing the right mod loader

Some launchers have a normal and a native version, and the mod only works in the folder that the version you play with uses:

- **Darner:** always the folder that contains `darner.exe`, also for the native version. Darner does not load anything from its `native` folder.
- **Tequila:** the `native` folder if **Native PC renderer** is on in the launcher, on the page **Play**. Otherwise the folder above it.

`install.bat` explains this for each folder it finds, and shows which one you played with last if it can tell.

### Two menus open at once

Another copy of the mod is installed. Close the game and run `install.bat` or `update.bat`. Both look for other copies and offer to move them to `leonidacollectibles_backup` in your mod loader's folder. Nothing is deleted.

### Files with the old name `completionist`

Up to version 1.2.2, the names of the mod's files started with `completionist`. Since 1.3.0, they start with `leonidacollectibles`. `install.bat` and `update.bat` copy your progress, settings and keybinds to the new names, check the copies, and then replace the old version. The old files are kept in `leonidacollectibles_backup` in your mod loader's folder, in a folder whose name ends in `_old-names`.

If something goes wrong, the installer restores the old version and tells you what to do. The downloaded package still contains two small files with the old name, `completionist.luau` and `completionist_map.luau`. They make the update from older versions possible and are not installed.

### Changing `frame_gen_compat` back

Up to version 1.2.2, the full menu, the pictures and the map cards could be missing with VISE's default setting for frame generation. The workaround was to set `frame_gen_compat = off` in `vise.ini`, which turns off frame generation.

The workaround is no longer needed since version 1.3.0. If you used it, you can change it back:

1. Close the game and update the mod.
2. Open `vise.ini` in your mod loader's folder and set this value in the `[vise]` section:

   ```ini
   frame_gen_compat = auto
   ```

3. Start the game.

This was confirmed in the game with Tequila Native. With Vodka-continued, the mod was only tested with `frame_gen_compat = off`, so `auto` is expected to work there but not confirmed.

If only a simple menu appears afterwards, the add-on of the mod may be missing. See the next section.

### Only a simple menu appears, or the mouse does not work

The mod opens the simple menu of earlier versions if it cannot draw the full menu or if an error occurs in it. Tracking still works.

The file `leonida_collectibles_addon.asi` may be missing from the `plugins` folder of your mod loader, for example because an antivirus program removed it. See [Antivirus warnings](mouse-add-on.md#antivirus-warnings).

If the file is there and the simple menu still appears, please [report the problem](#reporting-a-problem).

### Icons are missing on the map

If the message **Some markers are missing** appears, the map is full. It names the lists that are not shown completely. There are three possible reasons:

- The mod shows up to 2,000 icons at once.
- The game has its own limit for all icons together. In one test with Darner, it took about 2,400. Other launchers were not measured.
- The mod is close to the memory limit that VISE sets for scripts. It may then also show no new hover cards for a moment.

Turn off lists you do not need, then turn the missing ones on again. You can also set **Settings > Map > Spots on the Map** to a lower number.

### The menu shows the wrong controller buttons

With **Button Names** set to **Automatic**, the icons follow the type of controller in use, usually within a second. The wrong icons can still appear for a moment after the game starts.

- DualSense and DualShock controllers show PlayStation buttons.
- Xbox and Nintendo controllers show Xbox buttons. There are no Nintendo icons.
- A controller whose type VISE cannot identify shows PlayStation buttons.

If you switch controllers while the map is open, the hover cards change after you close the map. The icons were confirmed in the game with an 8BitDo controller. Other types and switching between them were only tested with simulated controllers.

To choose the icons yourself, set **Settings > General > Button Names** to **Xbox** or **PlayStation**. This only affects the icons, not the controls.

In versions before 1.2.2, the mod checked the controller only once, while it loaded, and could show the wrong buttons until the game was restarted.

### The installer does not find the mod loader or the game

The installer checks the settings of known launchers, and searches the desktop, downloads, documents and drives a few folders deep for up to 10 seconds. If your folder is not found, select it when the installer asks for it:

- **Mod loader:** the folder that contains `vise_core.dll` and `scripts`, for example the one of Vodka-continued.
- **Game:** the folder that contains `game_scarlett_master.exe`.

### An entry is not marked as found

Check in [Progress tracking](progress-tracking.md#tracking-by-list) whether the list is tracked automatically. If it is, and the entry is still open after a few minutes, please report it.

### Your progress seems to be gone

Progress is stored [separately for each savegame](progress-tracking.md#savegames). Load the save you used before. The installer also keeps a copy of the previous data as `scripts\.data\leonidacollectibles.json.before-install`.

## Restoring CompletionistVI

1. Run `uninstall.bat` of this mod.
2. Open `leonidacollectibles_backup` in your mod loader's folder, and in it the folder with the date of the installation. If you first installed the mod with version 1.2.2 or older, look in `completionist_backup` instead.
3. Copy the files from there back into `scripts`.

After uninstalling, your progress remains in `scripts\.data\leonidacollectibles.json` and your keybinds in `scripts\lib\leonidacollectibles_keys.luau`. You can delete both if you do not need them.

## Reporting a problem

1. In the menu, open **Settings > Help & About** and select **Report a Problem**. This adds details to `vise.log`.
2. Close the game and run `report.bat` from the folder you installed the mod from. It creates a zip file with your newest savegame, `vise.log` and the mod's own files.
3. [Open an issue](https://github.com/GiggleX/LeonidaCollectibles/issues/new/choose) with the form **Report a problem**. It asks for your launcher, the version of the mod, a description and the zip file.

> [!WARNING]
> Issues on GitHub are public, including every attached file. Anyone who downloads your savegame can probably continue playing from it. `report.bat` explains each file and lets you leave it out. If you do not want to share these files, or `report.bat` does not work, add a screenshot instead.

See [Contents of a problem report](privacy.md#contents-of-a-problem-report) for details.

For ideas and wishes, use the form **Suggest a feature** on the same page. It does not ask for files.
