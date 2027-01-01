# Contributing

Bug reports, corrections and pull requests are welcome. For a larger change, please open an issue first.

- [Reporting problems](#reporting-problems)
- [Translating](#translating)
- [Changing the mod](#changing-the-mod)
- [Data sources](#data-sources)
- [Documentation](#documentation)
- [Changelog](#changelog)

## Reporting problems

See [Reporting a problem](docs/troubleshooting.md#reporting-a-problem). There is a separate form for feature requests, which does not ask for files. If tracking or a location is wrong, name the subcategory, the entry and what you expected.

## Translating

[Translating Leonida Collectibles](translations/README.md) explains how to improve a translation or add a language. You need neither programming nor Git.

## Changing the mod

- [BUILDING.md](BUILDING.md) explains how to build the mod and run its tests.
- [Technical notes](docs/technical-notes.md) lists the limits set by VISE and the rules for new features.
- `scripts/leonidacollectibles.luau` is generated. Change the scripts in `tools` instead.
- Do not add game files or pictures extracted from the game.

## Data sources

Codes and locations must come from the game's own data or from a source whose licence allows their use. Name the source in your pull request, and add it to `CREDITS.md`. Write descriptions in your own words instead of copying them from guides.

Contributions are published under the [GPL-3.0](LICENSE.txt).

## Documentation

The README gives an overview. Details belong on the pages in `docs/`, and each fact is explained in one place that other pages link to.

**Content**

- Describe what the released version does. Check statements against the code, the installer and the settings.
- Do not state requirements, compatibility or features that have not been verified.
- Separate confirmed behaviour, uncertain information and known limitations.
- Keep information about installation, savegames, privacy, limitations and attribution complete.

**Style**

- Write clear, concise English. Avoid promotional and conversational wording.
- Use descriptive headings, such as "Items found before installation" instead of "Good to know".
- Use the terms defined in the [user guide](docs/user-guide.md#terms-used-in-this-documentation).
- Write the names of settings and buttons exactly as the menu shows them, in bold.

**Format**

- Use code formatting for files, paths, commands and values.
- Use tables for reference data and comparisons, not for longer explanations.
- Avoid emoji, decorative elements and unnecessary badges.
- Give images a descriptive alternative text. Say so if an image shows an older version.
- Check all links, and how the page looks on GitHub.

## Changelog

`CHANGELOG.md` is the source of the release notes. For each version:

1. Start with `## ` and the version number, followed by one or two sentences about the most important changes.
   In between goes a hidden comment with the line that the update message in the game shows. One line for each language, at most 80 letters, English is required:

   ```text
   <!-- news
   en: Fixes crashes and lost marks.
   -->
   ```
2. State how to update, and what users have to do themselves.
3. Group the changes under `### Added`, `### Changed`, `### Fixed` and `### Known issues`. Leave out empty groups.
4. Describe each change in one short entry, from the user's point of view. Put details in the documentation and link to them with a full URL, because the notes also appear on the release page.
5. Name anything that has not been tested in the game.

Do not use `## ` inside a version, because it marks the next one.
