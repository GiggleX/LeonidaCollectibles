# The add-on

`leonida_collectibles_addon.asi` is a small VISE plugin that is installed together with the mod. It does what a VISE script cannot do itself:

- **Menu and marker cards while VISE's own drawing layer is off.** With `frame_gen_compat = auto` or `safe`, VISE often leaves its layer out so that frame generation keeps working. The add-on then shows what the mod draws in a click-through window over the game. It does not hook the game's graphics, shows only this mod's drawings, and hides the window while the game is not in front.
- **Mouse in the F3 menu.** While the menu is open, the mouse moves a pointer in the menu and not the camera. When another mod has switched the launcher's cursor lock off, the pointer follows Windows' own cursor.
- **Update notice.** It asks GitHub for the version of the newest release, at the start and every 30 minutes. It sends no data about you, downloads nothing else and installs nothing. As with any web request, GitHub sees your IP address. **Update Notice** in the mod's settings (**Help & About**) turns it off. Then it goes online only when you press the button to check for an update.
- **Copying a guide's link.** When you choose it in the menu, the link goes on the Windows clipboard, ready to paste into a browser. The add-on accepts only plain https links, never reads the clipboard and never opens a link.
- **Markers on the map.** While the map is open, the add-on changes the position and the look of the mod's own markers in the game's memory, so that they combine and separate as you zoom. It also removes the empty black box that the game could draw next to the selected marker. When the map closes, it puts everything back. Test builds ran in the game with Darner, Vodka-continued and Tequila. A crash is unlikely but possible.
- **Higher marker limit (experimental, off by default).** Only when you turn on **Higher Map Marker Limit** in the mod's settings, the add-on changes one instruction of the game in memory while it starts, so that the game takes 3,100 markers instead of 2,350. With the setting off, the next start is as before. It has only been tested in short sessions on Darner. If the game crashes with it, the add-on turns it off where it can recognise the crash. The setting is kept in a small text file beside the add-on, one for each launcher.

The last two do not touch other mods' markers, the game's files or your savegames.

Without the add-on, for example because an antivirus removed it, automatic and manual tracking still work. The extras above are missing, and the mod's subcategories are not on the map. While VISE's own layer is off, there are also no menu and no marker cards, and the menu key shows a message that explains why.

It goes into VISE's `plugins` folder and needs VISE 1.1.0 or newer. On any game version other than 1.0.2.1 it stays off.

How it holds the mouse back, only while the menu is open: a Windows mouse hook, and a filter in front of the two functions the launcher reads raw mouse input with (in the .exe, the DLLs beside it and TrueKeys, in memory, no file is changed). The method for the filter follows VISE's ViceHook (MIT).

**Antivirus programs may flag the file by mistake.** It is new and unsigned, captures the mouse while the menu is open, writes to the clipboard, goes online, and can change the mod's markers and one instruction of the game in memory. These are things harmful programs do as well. The whole source is here, so you can check it: `build.sh` builds it (on Ubuntu 24.04 exactly the same file as the one here, which GitHub Actions checks), `tests/run.sh`, `tests/layer_run.sh`, `tests/markers_run.sh` and `tests/limit_run.sh` test it, and [PROTOCOL.md](PROTOCOL.md) says how it talks to the mod. See also [Antivirus warnings](../docs/mouse-add-on.md#antivirus-warnings).

Same license as the mod (GPL-3.0).
