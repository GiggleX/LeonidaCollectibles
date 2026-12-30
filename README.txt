LEONIDA COLLECTIBLES

A single-player mod for GTA VI on PC that tracks 100% and true completion on the game's own map, and fills in the progress you
made before you installed it.

When you load an existing save, the mod marks what you have already found or completed. This works, completely or in part, for
every list that counts towards 100% or true completion. Some single entries have to be marked by hand. Section 6 explains the
details.

Full documentation: https://github.com/GiggleX/LeonidaCollectibles

CONTENTS
  1. Requirements
  2. Installation
  3. Updating
  4. Uninstalling
  5. Controls
  6. Progress tracking
  7. Settings
  8. Included add-on and antivirus warnings
  9. Known issues
 10. Reporting a problem
 11. Privacy
 12. Credits and licence


1. REQUIREMENTS

- GTA VI for PC, version 1.0.2.1
- A mod loader with VISE 1.1.0 or newer, for example Vodka-continued.
- Windows 10 or 11. Linux with PengVIn is experimental and was never tested there: to try it, run install-linux.sh and read
  https://github.com/GiggleX/LeonidaCollectibles/blob/main/docs/linux.md first.
- About 60 MB of disk space

Test builds of version 1.4.0 ran in the game on one PC, with Darner and VISE 1.2.0. Vodka-continued and Tequila were last tested
with version 1.3.0. VISE 1.1.0 was not tested with this version. Other mod loaders with VISE are untested.


2. INSTALLATION

1. Close the game.
2. Extract this folder anywhere and run install.bat. It lists the mod loaders it finds, explains when to pick which
   one, and asks: enter its number, F to choose another folder, or X to stop. If it cannot find your mod loader or the game, it
   asks for the folder. Darner usually uses the same folder for its normal and its native version. If VISE runs in Darner's
   folder "native" on your PC, the list says so. Tequila has a folder of its own for the native version.
3. Start the game and press F3, or R3 + D-pad down on a controller. In a new installation, a notice on the screen explains this
   and stays until you open the menu.

Keep this folder. You need it to update, uninstall or report a problem.

The installer extracts pictures, vehicle descriptions and names in other languages from your own copy of the game. It only
reads the game's files. Do not share a folder that contains the extracted files.

If CompletionistVI is installed, it is replaced. A backup is kept in leonidacollectibles_backup in your mod loader's folder.

Installing VISE (experimental)
If your mod loader does not have VISE, install.bat can install it. It asks for permission first, then downloads the newest
release from https://github.com/letilav0/VISE/releases, verifies the file and runs VISE's own installer, without VISE's trainer
menu. This was only tried in test folders. If it fails, install VISE manually and run install.bat again. A VISE that is already
installed is not changed.


3. UPDATING

Close the game and run update.bat. It downloads the newest release from GitHub, verifies it and installs it. You can also
download the new version and run its install.bat. Your progress, settings and keybind file are kept.

If the mod is installed in several mod loaders, update.bat, uninstall.bat and report.bat ask which one you
mean.

Up to version 1.2.2, the mod's files had names starting with "completionist". install.bat and update.bat move your progress,
settings and keybinds to the new names, and keep the old files in leonidacollectibles_backup in your mod loader's folder.

The included add-on is updated as well. A copy that you installed separately is replaced.


4. UNINSTALLING

Close the game and run uninstall.bat. It removes only the files of this mod, not VISE. These files stay in your mod loader's
folder, and you can delete them:
- scripts\.data\leonidacollectibles.json       your progress and settings
- scripts\lib\leonidacollectibles_keys.luau    your keybind file


5. CONTROLS

These are the defaults. The bottom of the menu shows the controls that are available at that moment. LS and RS mean pressing
the left or right stick.

General                              Keyboard       Controller
  Open or close the menu             F3             R3 + D-pad down
  Go to the nearest open entry       not assigned   R3 + D-pad up       (with the menu closed)

In the menu                          Keyboard       Xbox          PlayStation
  Move                               Arrow keys     D-pad         D-pad
  Previous or next category          Q / E          LB / RB       L1 / R1
  Open, set a route                  Enter          A             Cross
  Back, close                        Backspace      B             Circle
  Mark as collected or done, or undo Space          X             Square
  Start a tour (on a list)           Space          X             Square
  Search (in the first column)       Space          X             Square
  Go to the nearest entry            F              Y             Triangle
  Show a list on the map, or not     M              LT            L2            (on a category: all its lists)
  Filter: to collect, collected, all V              View          Share
  Groups or one list, sorting        G              RS            R3
  Next location of the same entry    N              RS            R3
  Reveal a hidden mission (twice)    R              RS            R3
  Show a safe code                   C              LS            L3
  Copy a guide's link                L              RS            R3
  Teleport (twice, if turned on)     T              RT            R2

On the open map                      Keyboard       Controller
  Mark the selected entry (twice)    Y              Y / Triangle
  Next place of a combined marker    N              X / Square
  Hover cards on or off              H              hold Y / Triangle
  Hide or show the mod's icons       J              L3 + R3
  Teleport (twice, if turned on)     T              hold X / Square     (then close the map)

In a vehicle, LT and RT only work while it is standing still.

To change a shortcut, open Settings > Keybinds, choose an action, press Enter or A, then press the new key or button.
Backspace or B cancels. Delete, or LB alone, turns the shortcut off.

If you cannot open the menu because F3 is already in use, open scripts\lib\leonidacollectibles_keys.luau in your mod loader's
folder with a text editor before you start the game. The file explains its format. The most recent change applies, in the file
or in the menu.


6. PROGRESS TRACKING

The mod can only track what the game records. The menu calls such an entry "collected", or
"done" for missions, races and other things you do.

Automatic
  Most lists, usually including what you did before you installed the mod.
Automatic, checked against the game's total
  Races, challenges, video games, pool, mini golf, messages in a bottle and meteorites. If the individual records do not add up
  to the game's total, the menu says so and you mark the entries yourself.
Partly automatic
  Missables (78 of 118), SCOOP containers (when you open them), and fishing spots (when you catch something there).
Manual
  Kirk's effigies (the mod only sees that the whole search is finished), safes, towable ATMs,
  arcade machines, secrets and easter eggs, and 40 missables.
Not counted
  The lists under Misc do not count towards 100% or true completion: safes, towable ATMs, SCOOP containers, arcade machines,
  drive-throughs, fishing spots, Kirk's effigies, meteorites, and secrets and easter eggs.

Items found before installation
  Most of them are marked automatically, gold doubloons included. Check earlier SCOOP containers yourself.

Manual marks
  Entries that the mod tracks reliably cannot be marked manually, unless you set Manually Mark as Collected to "Everything".
  Otherwise the mod compares your manual marks with the game, after loading and every few minutes. If the game reports twice
  that you do not have an entry, its mark is removed. A copy of your marks is kept first, and vise.log names each removed mark.

Missables
  Some information is uncertain and is marked as such, and countdowns are approximate. Do not rely on the mod alone for something
  you do not want to miss. "Marked as collected, but not certain" means that the automatic mark has not been confirmed in the
  game yet. If you remove such a mark, the mod does not set it again. You can edit the entries in
  scripts\lib\leonidacollectibles_missables.luau. Updates replace this file, so keep a copy.

Clothing
  The game only exposes the wardrobe of the character you are playing, so play Lucia and Jason once each. Tracking starts in
  chapter 2, because clothes from chapter 1 may be lost.

Savegames
  Progress is kept separately for each manual save. The autosave is a single shared slot. The mod never writes to your savegames.


7. SETTINGS

- Language: follows the game's language, or uses the one you select: English, German, Spanish, Brazilian Portuguese,
  Romanian or Russian. Names of vehicles, missions, places and more come from your own game, in the language it uses.
- Completionist Mode: on, the menu counts everything (gold). Off, it counts only what 100% requires (green). Hide Extras then
  removes the other lists.
- Story & Tasks and Mission Spoilers: story missions and optional tasks are hidden by default.
- Missables: Warning: warns you before something becomes unavailable, and sets how many story missions in advance. It is off in a
  new installation. An update keeps your setting.
- UI Scale: 75, 100 or 125 %.
- Button Names: "Automatic" follows the controller in use. If the menu shows the wrong buttons, select Xbox or PlayStation.
- Teleport: off by default.
- Too Many Markers: the game holds about 2,450 markers. When your lists have more places, places of the same list that are close
  together share a marker. You can choose single markers and a warning instead. The minimap always shows single markers.
- Higher Map Marker Limit (experimental): off by default. Raises the limit to about 3,100 markers after a restart. It needs the
  included add-on and was only tested in Darner, in short sessions.
- Split Markers (experimental): off by default. Shared markers split up while you zoom in on the open map. It needs the included
  add-on and was only tested in Darner, in short sessions.
- Menu Pages: hides categories or changes their order. Hidden categories are still tracked.
- Menu Guide: explains the colours and symbols of the menu and shows the installed version.
- Reset Settings: restores all settings and keybinds. Your progress stays.


8. INCLUDED ADD-ON AND ANTIVIRUS WARNINGS

The mod includes a small program file, plugins\leonida_collectibles_addon.asi. It adds mouse support in the menu, a notice when a
newer version of the mod is available, and copying of guide links. It also draws the menu and the map cards where VISE's own
drawing layer is turned off, and with Split Markers on, it moves the mod's own markers in the game's memory while the map is
open. With the higher marker limit on, it changes that limit in the game's memory at the start.

Antivirus warnings
  Antivirus programs may wrongly report this file as harmful. It is new, has no digital signature, reads mouse input while the
  menu is open, can write links to the clipboard and goes online. The source code is public:
  https://github.com/GiggleX/LeonidaCollectibles/tree/main/addon

  If your antivirus removes the file, progress tracking, the keyboard and the controller still work. The mouse, the update notice
  and link copying do not. Where VISE's drawing layer is off, there is no menu either: F3 then shows a message that
  explains why. You do not need to turn off your antivirus to use the mod.

Network access
  While Settings > Help & About > Update Notice is on, the add-on asks GitHub for the number of the newest version when the game
  starts and every 30 minutes. It sends no information about you and installs nothing. With the setting off, it only does so when
  you select the update check in the Menu Guide.


9. KNOWN ISSUES

- An empty black box can appear next to the selected map icon while hover cards are on. It is only a visual problem. Turn hover
  cards off with H, or by holding Y on a controller.
- After you open and close the Homestead mod, the mouse may no longer turn the camera. Press F6 once. This key controls the mouse
  lock of VODKA Continued; if you assigned another key to it, press that one. The problem was seen with Homestead 0.5.0 and VODKA
  Continued 1.1.0-beta.1. It appears to be caused by Homestead and has been reported to its author.
- Typing in the search with a keyboard is experimental, because other mods also react to the keys.
- The Arras Bullhead, the Arras Flasher and the Coil Shocker show ratings that were not compared with a card in the game.
- Many clues and many texts about missions and missables have no German, Spanish, Portuguese or Romanian translation yet and are
  shown in English. Russian is almost complete.
- If a message says "Some markers are missing", the map is full. Turn off lists you do not need, or see Settings > Map >
  Too Many Markers.
- Split Markers and Higher Map Marker Limit in Settings > Map are experimental and off by default. A crash is possible. Both
  were only tested in Darner, in short sessions.
- After a teleport with a very full map, it can take several seconds until all markers are placed again.


10. REPORTING A PROBLEM

1. In the menu, open Settings > Help & About and select Report a Problem.
2. Close the game and run report.bat from this folder. It creates a zip file and sends nothing.
3. Open https://github.com/GiggleX/LeonidaCollectibles/issues/new/choose and fill in the form "Report a problem". It asks for
   your launcher, the version of the mod, a description and the zip file. If you do not want to share the zip file, or report.bat
   does not work, add a screenshot instead.

For ideas and wishes, use the form "Suggest a feature" on the same page. It does not ask for files.

The zip file can contain up to four files. report.bat explains each one, and you choose what goes in: press Enter for all of them,
or type the numbers of the files you want to include. It shows your choice before it makes the zip file.
- Your newest savegame (its name ends in "-save.bin"): story progress, items, money and statistics. Anyone who has it can
  probably continue playing from it.
- vise.log: messages of VISE and all your mods, including mod names and folders. Your Windows user name and the name of your PC
  are replaced.
- leonidacollectibles.json: your marks, settings, owned clothing, and the times and length of your last sessions
- leonidacollectibles_keys.luau: your keybind file

The savegames examined so far contained no player name, e-mail address or account name, but the meaning of every value is not
known.

Issues on GitHub are public, including every attached file. GitHub uploads a file as soon as you drop it into the page, even
before you submit the issue. Others may keep a copy after you delete it.


11. PRIVACY

By default, the mod contacts GitHub when the game starts and about every 30 minutes, to check for a newer version. The request
contains the name of the mod and no information about you. To stop this, set Settings > Help & About > Update Notice
to Off.

Only these parts connect to GitHub: update.bat when you run it, install.bat if you agree to
install VISE, and the included add-on while Update Notice is on or when you select the update check (section 8). As with any
website, GitHub sees your IP address.

On Linux, neither install-linux.sh nor the mod goes online. PengVIn downloads VISE, and VISE asks GitHub for its own newest
version when the game starts.


12. CREDITS AND LICENCE

Based on Save Garage by NotHGM (https://github.com/NotHGM/save-garage). This is a modified work, not an official version, and it
is not made, checked or supported by NotHGM. Built on CompletionistVI by bigFloofster. See CREDITS.md for all credits.

The mod is released under the GNU General Public License, version 3 (LICENSE.txt). It comes with no warranty.
This project is not made or endorsed by Rockstar Games or Take-Two Interactive.
