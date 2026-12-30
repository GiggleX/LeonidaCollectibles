# Privacy and network access

The mod checks for updates by default. Since version 1.3.0, this applies to every player, because the add-on that does it is part of the mod.

These parts go online:

| Part | Connects to | When | Purpose |
|---|---|---|---|
| `update.bat` | GitHub | When you run it | Finds, downloads and verifies the newest release |
| `install.bat` | GitHub | Only if VISE is missing and you agree to install it | Downloads VISE from its release page |
| [Included add-on](mouse-add-on.md#network-access) | GitHub | At the start of the game and every 30 minutes while **Update Notice** is on, or when you select the update check | Reads the number of the newest version |

On Linux, neither `install-linux.sh` nor the mod goes online, because the included add-on does not run there. PengVIn downloads VISE, and VISE asks GitHub for its own newest version when the game starts. See [Linux: Network access](linux.md#network-access).

None of these parts sends information about you. As with any website, GitHub sees your IP address.

`report.bat` creates a file on your PC and sends nothing. It opens the project's issue page only if you agree.

## Automatic update check

- **When:** at the start of the game and about every 30 minutes while it runs.
- **What is sent:** a request to `api.github.com` for the newest release of this mod. It contains the name `LeonidaCollectibles-addon`, but no information about you, your PC, your savegame or your progress.
- **What happens with the answer:** the mod shows a message if there is a newer version. It does not download or install anything.
- **How to turn it off:** set **Settings > Help & About > Update Notice** to **Off**. The mod then only contacts GitHub when you select the update check in the **Menu Guide**.

## Mouse input and clipboard

The [included add-on](mouse-add-on.md) reads mouse input while the mod's menu is open. It writes a link to the clipboard only when you select the copy action, and never reads the clipboard.

## Access to your files

- **Game files** are only read. The installer extracts pictures, vehicle descriptions and names in other languages from them into your mod loader's folder. Do not share a folder that contains them.
- **Folders:** to find your mod loader, the scripts look through your desktop, downloads, documents and drives, a few folders deep and for 10 seconds at most. This only reads the names of folders and files.
- **Savegames** are only read, never changed.
- **The mod's data** is stored in `scripts\.data\leonidacollectibles.json` in your mod loader's folder.

## Contents of a problem report

`report.bat` can include up to four files. It describes each one first, and you choose what goes in: press <kbd>Enter</kbd> for all of them, or type the numbers of the files you want to include. It shows your choice before it creates the zip file.

| File | Contents |
|---|---|
| Newest savegame (its name ends in `-save.bin`) | The complete file: story progress, collected and purchased items, money and statistics |
| `vise.log` | Messages of VISE and all your mods since the game last started, including mod names and folders |
| `leonidacollectibles.json` | Your marks for each save, settings, where some items were collected, owned clothing, and the times and length of your last sessions |
| `leonidacollectibles_keys.luau` | Your keybind file |

- Your Windows user name and the name of your PC are replaced in the text files. Other folder names stay.
- The savegames examined so far contained no player name, e-mail address or account name, but the meaning of every value is not known.
- Files attached to a GitHub issue are public. GitHub uploads a file as soon as you drop it into the page, even before you submit the issue. Others may keep a copy after you delete it.
