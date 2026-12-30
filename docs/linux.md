# Linux (experimental)

> [!WARNING]
> **Nobody has tested the mod on Linux.** We don't have a Linux PC. This page is based on the code of PengVIn and its VISE mod. Back up your saves before you try it, and please [tell us how it went](#feedback).

PengVIn runs GTA VI directly on Linux, without Wine or Proton. It is a separate project with its own version of VISE. Other ways to run the game on Linux are not covered here.

## Requirements

| Component | Requirement |
|---|---|
| Game | GTA VI, version 1.0.2.1 |
| Computer | 64-bit x86 (Intel or AMD processor) |
| Runtime | PengVIn 0.3.0 or newer. This page is based on the code of 0.3.0, so names in newer versions can differ. |
| Script extender | The VISE mod for PengVIn, 1.1.0 or newer. PengVIn [installs it](#turning-on-vise). |
| Graphics card | One that PengVIn supports. In December 2026, that is AMD Radeon RX 6000, 7000 and 9000. NVIDIA support is an early preview in PengVIn. |

The mod has no part that depends on the graphics card. Whether an NVIDIA card works is decided by PengVIn.

## Installation

1. [Turn on VISE](#turning-on-vise) in PengVIn.
2. Close the game and PengVIn.
3. Download `LeonidaCollectibles.zip` from the [latest release](https://github.com/GiggleX/LeonidaCollectibles/releases/latest) and extract it to any folder.
4. Double-click `install-linux.sh` and choose to run it. If your file manager opens it as text instead, open a terminal in that folder and run:

   ```bash
   bash install-linux.sh
   ```

5. Start the game and press <kbd>F7</kbd>, or R3 + D-pad down on a controller.

The menu key is <kbd>F7</kbd> because PengVIn uses <kbd>F3</kbd> for its performance display. You can change it in the menu under **Settings > Keybinds**.

If the installer cannot find PengVIn's mods folder or the game, it asks for the folder. You can also name both in the command:

```bash
bash install-linux.sh --mods /path/to/mods --game /path/to/the/game
```

The installer does not change the game or your saves. It does not go online.

### Turning on VISE

[VISE](https://github.com/letilav0/VISE) (VI Script Extender) by letilav0 lets mods run inside the game. PengVIn has its own version of it and installs it for you:

1. Open **Mods** in PengVIn's launcher.
2. If VISE is listed there, turn it on. Otherwise choose **Browse**, select **VISE** and choose **Install**.

PengVIn builds VISE on your computer first, which can take some minutes. In PengVIn 0.3.0, this needs Rust and a C++ compiler, and PengVIn tells you if one is missing. Updates of VISE also come through **Browse**.

You can do this before or after you install this mod. The installer checks VISE and tells you if something is missing:

| VISE | What the installer does |
|---|---|
| Not installed | Installs the mod and shows the steps above. The mod works once VISE is on. |
| Turned off | Asks whether to turn it on |
| Older than 1.1.0 | Installs the mod and asks you to update VISE in PengVIn |
| 1.1.0 or newer, and on | Leaves it as it is |

### Pictures and texts from the game

Like the Windows installer, the installer for Linux takes pictures, vehicle descriptions and names in other languages out of your own copy of the game. The download does not contain them. This can take a few minutes.

It reads the game's folder from PengVIn's settings, or asks for the folder that contains `game_scarlett_master.exe`. If something cannot be read, it says so and installs the mod without it. Pictures and texts from an earlier installation stay when nothing new could be read.

The extracted files belong to the game. Please don't share them.

## Supported features

| Part | Status on Linux |
|---|---|
| Progress tracking, menu, map icons and hover cards | Expected to work, not confirmed |
| Keyboard and controller | Expected to work, not confirmed |
| Mouse in the menu, copying links, update notice, Split Markers, higher marker limit | Not available. They need the [included add-on](mouse-add-on.md), which is a Windows file. |
| Pictures from the game, vehicle descriptions, some names in other languages | Expected to work, not confirmed. The script extracts them during installation. |

## Network access

The installer does not go online. The mod itself makes no network requests on Linux, because its update notice is part of the Windows add-on.

PengVIn downloads VISE and its updates. VISE also asks GitHub for its newest version at every start of the game, according to its documentation. `update_reminder = false` in `vise.ini` turns that off. As with any website, these servers see your IP address.

## Updating and uninstalling

There is no update notice on Linux. To update, download the new version and run `bash install-linux.sh` again. Your progress, settings and keybinds are kept.

To uninstall:

```bash
bash install-linux.sh --uninstall
```

This leaves your progress and your keybind file in place, and names both files. VISE stays, because other mods may need it.

## Files

By default, these are below `~/.local/share/PengVIn/mods/.pengvin/`:

| Content | Path |
|---|---|
| The mod, with the pictures and texts from the game | `data/vise/user-scripts/` |
| Keybind file | `data/vise/user-scripts/lib/leonidacollectibles_keys.luau` |
| Progress and settings | `data/vise/scripts/.data/leonidacollectibles.json` |
| VISE's log | `logs/vise.log` |

## Feedback

Reports help in both cases, whether the mod works or not. Use the form [Report a problem](https://github.com/GiggleX/LeonidaCollectibles/issues/new/choose), choose **PengVIn on Linux** as the launcher, and include:

- your graphics card and Linux distribution
- your versions of PengVIn and VISE
- what works and what does not
- `vise.log`

`report.bat` does not run on Linux. The log can contain your user name in folder paths, and everything in the form is public. This command makes a copy without it:

```bash
sed "s/$USER/user/g" ~/.local/share/PengVIn/mods/.pengvin/logs/vise.log > ~/vise.log
```

Look through the copy before you share it.
