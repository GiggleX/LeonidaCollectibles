# Privacy and network access

The mod itself does not go online. Only these optional or manually started parts do:

| Part | Connects to | When | Purpose |
|---|---|---|---|
| `update.bat` | GitHub | When you run it | Finds, downloads and verifies the newest release |
| `install.bat` | GitHub | Only if VISE is missing and you agree to install it | Downloads VISE from its release page |
| [Mouse add-on](mouse-add-on.md) | GitHub | At the start of the game and every 30 minutes, unless turned off | Reads the number of the newest version |

None of them sends information about you. As with any website, GitHub sees your IP address.

`report.bat` creates a file on your PC and sends nothing. It opens the project's issue page only if you agree.

## Access to your files

- **Game files** are only read. The installer extracts pictures and vehicle descriptions from them into your mod loader's folder. Do not share a folder that contains them.
- **Folders:** to find your mod loader, the scripts look through your desktop, downloads, documents and drives, a few folders deep and for 10 seconds at most. This only reads the names of folders and files.
- **Savegames** are only read, never changed.
- **The mod's data** is stored in `scripts\.data\completionist.json` in your mod loader's folder.

## Contents of a problem report

`report.bat` can include up to four files. It describes each one first, and you can leave out any of them.

| File | Contents |
|---|---|
| Newest savegame | The complete file: story progress, collected and purchased items, money and statistics |
| `vise.log` | Messages of VISE and all your mods since the game last started, including mod names and folders |
| `completionist.json` | Your marks for each save, settings, where some items were found, owned clothing, and the times and length of your last sessions |
| `completionist_keys.luau` | Your keybind file |

- Your Windows user name and the name of your PC are replaced in the text files. Other folder names stay.
- The savegames examined so far contained no player name, e-mail address or account name, but the meaning of every value is not known.
- Files attached to a GitHub issue are public. GitHub uploads a file as soon as you drop it into the page, even before you submit the issue. Others may keep a copy after you delete it.
