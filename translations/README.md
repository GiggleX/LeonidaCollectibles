# Translating Leonida Collectibles

The texts of the mod are in plain text files, one folder for each language. You do not need to know programming or Git. You can translate as little as one file: everything without a translation appears in English.

- [Files](#files)
- [Names from the game](#names-from-the-game)
- [Choosing files to work on](#choosing-files-to-work-on)
- [Translating](#translating)
- [Sending in your translation](#sending-in-your-translation)
- [Trying it in the game](#trying-it-in-the-game)
- [Languages and alphabets](#languages-and-alphabets)
- [Licence and credits](#licence-and-credits)

## Files

`translations/<language>/` contains the same files for every language, for example `translations/de/menu.txt`. The folder `en` contains the empty templates. Start with the files that change with most updates: they cover what players see most.

<!-- files -->
| File | Texts | Contents |
| :--- | ---: | :--- |
| **Changes with most updates** | | |
| `messages.txt` | 77 | Messages on the screen while you play. |
| `settings.txt` | 309 | The settings with their explanations, and the shortcuts. |
| `missables.txt` | 571 | The Missables category: what can be missed, until when and why. |
| `menu.txt` | 623 | Buttons, headings, counters and other short texts of the menu and the map. |
| `lists.txt` | 390 | Names and explanations of the categories and subcategories, and the trophies. |
| **Rarely changes** | | |
| `notes.txt` | 195 | Short notes on single entries, such as opening hours. |
| `missions.txt` | 356 | Story missions and optional tasks: where, when and how they start, and tips. Contains spoilers. |
| `places.txt` | 555 | Names that the mod gives to locations, finds, hairstyles and tattoos. |
| `clues-cards.txt` | 316 | Clues: where the trading cards are. |
| `clues-vehicles.txt` | 139 | Descriptions of the special vehicles and weapons, and where they are. |
| `clues-collectibles.txt` | 313 | Clues: art, meteorites, flamingos, doubloons, jumps and similar. |
| `clues-other.txt` | 343 | Clues: crates, safes, stores, books, garages and everything else. |
| `clues-finds.txt` | 1,302 | Clues: random events, secrets, cheats, yellow loot boxes and hidden packages. |
| `unsure.txt` | 36 | Texts that may not be used any more. Leave these for last. |
<!-- end -->

### Progress

Updated with each version of the mod.

<!-- languages -->
| Language | Folder | Files that change with most updates | Files that rarely change |
| :--- | :--- | ---: | ---: |
| Deutsch | `de` | 1,958 of 1,970 | 842 of 3,555 |
| Español | `es` | 1,958 of 1,970 | 841 of 3,555 |
| Português (BR) | `pt` | 1,959 of 1,970 | 842 of 3,555 |
| Română | `ro` | 1,958 of 1,970 | 841 of 3,555 |
| Русский | `ru` | 1,966 of 1,970 | 2,297 of 3,555 |
<!-- end -->

## Names from the game

The files contain only texts that were written for the mod. Texts from the game are left out on purpose: story missions, vehicles, weapons, animals, clothing, trading cards, stores and similar. The game's descriptions, for example of special vehicles, are left out too. Please do not add them.

The mod reads these names from the player's own copy of the game, in the language the game uses. German and Portuguese also keep the translated names that the mod already had. A name that the mod cannot read appears in English.

Some sentences contain a proper name, for example a clue that mentions a store, a street, a character or a mission. Leave these names as they are in the English text:

```text
In the back room of the Xero Food Mart in La Perle. = Im Hinterzimmer des Xero Food Mart in La Perle.
```

### Names in bold

A name between two asterisks is shown in bold. Keep the asterisks, without spaces inside them, around the same name in your translation:

```text
After *Party Hard*, start *Bad Driver!* = Nach *Party Hard*: Starte *Bad Driver!*
```

The names of settings are translated, so use the name the menu has in your language, for example `*Einstellungen, Problem melden*`.

## Choosing files to work on

Several people can work on the same language, each on different files.

1. Look in the [issues](https://github.com/GiggleX/LeonidaCollectibles/issues) for the one of your language. If there is none, open one with the form [Translate the mod](https://github.com/GiggleX/LeonidaCollectibles/issues/new?template=3-translation.yml).
2. Write a comment that names the files you want to translate, so that nobody else starts on them.
3. If you cannot continue, write that too. Unfinished files are welcome.

Correcting a few lines does not need a comment first.

## Translating

Each line has the English text, an equals sign and the translation:

```text
Set route = Route setzen
%d locations, closest %s = %d Orte, nächster %s
Hide the code =
```

- Write behind the `=` and leave the English side as it is.
- Keep `%s` and `%d`, in the same order. The mod replaces them with names and numbers: `Sign %d` stands for `Sign 1`, `Sign 2` and so on. If `%%` is in the English text, write percent signs as `%%` in the translation too.
- Keep translations about as long as the English text. Space in the menu is limited.
- Lines that start with `#` are ignored. You can use them for notes above a line.
- Save the file as UTF-8. Current versions of Windows Notepad do this by default.
- Write your own translation. Do not copy texts from the game's official translation, because they belong to Rockstar Games.
- If you use a translation program, read and correct the result before you send it in.

When an English text changes, its translation is removed from the game until somebody has checked it. The old one stays in the file as a note:

```text
# The English text changed. Please translate it again.
# Before: Not during a mission.
# Old translation: Nicht während einer Mission.
Not during a mission or a race. =
```

Write the new translation behind the `=`. The notes disappear with the next update.

## Sending in your translation

### Without GitHub knowledge

You need a GitHub account, but nothing else.

1. Open the file on GitHub and download it with the download button above the text.
2. Translate it in a text editor.
3. Drag the file into a comment on the issue of your language, or attach it to the form [Translate the mod](https://github.com/GiggleX/LeonidaCollectibles/issues/new?template=3-translation.yml).

### With a pull request

1. Open the file on GitHub and select the pencil icon. GitHub creates a copy of the repository for you.
2. Make your changes and select **Commit changes**, then **Propose changes** and **Create pull request**.
3. An automatic check looks for mistakes such as a missing `%s` and names the line. It may have to be approved before it runs for the first time.

If two people change different lines of a file, GitHub usually combines both. If they change the same line, one version has to be chosen, which is why files are claimed first.

A maintainer looks through every translation before it becomes part of the mod. It is included in the next version.

## Trying it in the game

For a pull request, the automatic check also makes test files. Open the check, download `translation-test` and copy the files of your language into the folder `scripts/lib` of the installed mod. Restart the game and select **Test file** as the language in the settings. Remove the files when you are done.

If you sent your files in an issue, you can ask there for test files.

Only use test files from the checks of this repository or from its maintainer. The mod runs them as scripts.

## Languages and alphabets

| Alphabet | Support |
| :--- | :--- |
| Latin, Cyrillic | Supported. |
| Greek, Chinese, Japanese, Korean | Only shown while the add-on of the mod draws the menu. |
| Arabic, Hebrew, Thai, Hindi | The menu cannot show them correctly yet. |

For a new language, open the form [Translate the mod](https://github.com/GiggleX/LeonidaCollectibles/issues/new?template=3-translation.yml). The folder is then created for you.

## Licence and credits

The mod is published under the [GPL-3.0](../LICENSE.txt). By sending in a translation, you agree that it is published under the same licence, and you confirm that you wrote it yourself or have permission to share it. A translation cannot be used without this agreement.

Translators are named in [CREDITS.md](CREDITS.md). Tell us the name you want to use, or that you do not want to be named. Your GitHub name stays visible in the issue or pull request.

The English clues come from Open GTA 6 Map by fbritoferreira (CC BY 4.0). This credit is at the top of the files and has to stay there.
