# The optional add-on

`leonida_collectibles_addon.asi` is a small VISE plugin for the three things a VISE script cannot do itself:

- **Mouse in the F3 menu.** While the menu is open, the mouse moves a pointer in the menu and not the camera. When another mod has switched the launcher's cursor lock off, the pointer follows Windows' own cursor.
- **Update notice.** It asks GitHub for the version of the newest release, at the start and every 30 minutes. It sends no data about you, downloads nothing else and installs nothing. As with any web request, GitHub sees your IP address. The switch in the mod's Settings turns it off. Then it goes online only when you press the button to check for an update.
- **Copying a guide's link.** When you choose it in the menu, the link goes on the Windows clipboard, ready to paste into a browser. The add-on accepts only plain https links, never reads the clipboard and never opens a link.

The mod works fully without it, and it is a download of its own, so an antivirus that blocks it cannot touch the mod. It goes into VISE's `plugins` folder and needs Leonida Collectibles 1.1 and VISE 1.1.0, or newer. Copying links needs a version of the mod after 1.1.0. On any game version other than 1.0.2.1 it stays off.

How it holds the mouse back, only while the menu is open: a Windows mouse hook, and a filter in front of the two functions the launcher reads raw mouse input with (in memory, no file is changed). The method for the filter follows VISE's ViceHook (MIT).

Antivirus programs can be wary of a new, unsigned file that reads the mouse, writes to the clipboard and goes online. The whole source is here: `build.sh` builds it, `tests/run.sh` tests it, and [PROTOCOL.md](PROTOCOL.md) says how it talks to the mod.

Same license as the mod (GPL-3.0).
