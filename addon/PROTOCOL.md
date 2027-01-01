# How the add-on and the mod talk (protocol 1)

Both use VISE's events (`vise.events` in the script). Every name starts with `leonida_collectibles:`.
Without the add-on nobody answers. The mod still tracks everything, but while VISE's own layer is off it has only the old menu and no map cards.

## The mod sends (no payload, except `copy_link` and `limit_set`; an empty table is fine)

| Event | When | What the add-on does |
| :--- | :--- | :--- |
| `hello` | after loading, on a tick, then every 5 seconds until `addon` arrives, at most 12 times | answers with `addon`; silent on any game version but 1.0.2.1 |
| `mouse_on` | on **every tick** while the F3 menu is open | takes the mouse from the game and sends `pointer` every tick |
| `mouse_off` | when the menu closes, and in `vise.on_unload` for "reload" and "removed" | gives the mouse back at once |
| `updates_on` | once after `addon` if the switch in Settings is on, and when it is switched on | looks for a newer release now, then every 30 minutes |
| `updates_off` | when it is switched off | no more requests |
| `copy_link` | when the player asks for a guide's link, only if `addon` said `copy_link = true` | puts the link on the Windows clipboard and answers with `copied` |
| `limit_set` | `{ on = true }` or `{ on = false }`, when the player changes the switch for the higher marker limit, only if `addon` said `limit = 1` | keeps it for the next start of the game and answers with `limit` (last section) |
| `check_now` | when the player presses the button for it, only if `addon` said `check_now = true` | asks GitHub once, right away, also after `updates_off`, and answers with `checked` |

If `mouse_on` stops coming, the mouse goes back after half a second. It also goes back while the game is not in front.
Nothing goes online before `updates_on` or `check_now`. Sending it again does not cause an extra request.

`check_now` is ignored, without an answer, while the last one is still running and within 10 seconds of the last accepted one. In the rare case that GitHub did not answer at all, "running" can last a little longer than its `checked`.

`copy_link` has the payload `{ url = "https://..." }`. The link must start with `https://`, have a normal host name (no user name, no port) and at most 300 characters: letters, digits and `-._~/?#&=+%,:;!*()`. Anything else is refused, and so is a request while the game is not in front. The clipboard then stays as it was. The add-on never reads the clipboard and never opens a link.

## The add-on sends

| Event | Payload |
| :--- | :--- |
| `addon` | `{ version = "1.5.1", protocol = 1, copy_link = true, check_now = true, layer = true, pins = 9, limit = 1 }`. `pins = 9` says that it can move markers on the open map, `limit = 1` that it can raise the marker limit (last two sections). `layer` says that this version can draw (see below); the script does not need it. `copy_link` and `check_now` are missing in 1.0.0, which can do neither: test for `p.copy_link == true` and `p.check_now == true`, not for the version. With another protocol number the mod should not use the add-on. |
| `limit` | Whether the marker limit is raised (last section). Right after every `addon`, and after `limit_set` |
| `pointer` | `{ x, y, buttons, wheel, moved }` on every tick with the mouse |
| `copied` | `{ ok = true }` or `{ ok = false }`, once for each `copy_link`. A refusal comes at once, still inside the `emit` call. Otherwise it comes on a later tick, normally the next few, and after about half a second when another program keeps the clipboard busy |
| `checked` | `{ ok = true, version = "1.2.0" }` with the newest release on GitHub, whether it is newer or not, or `{ ok = false }` when there was no usable answer (no connection, GitHub down, or too many requests from this address). Once for each accepted `check_now`, on a later tick, after 15 seconds at the latest. While the regular looks are on, `latest` comes as well |
| `latest` | `{ version = "1.2.0", news = "\nen: Fixes crashes.\n" }`. `news` is the hidden comment `<!-- news ... -->` in the notes of the release, one line a language, or empty. `version` is the newest release on GitHub, whether it is newer or not: after each look that worked, and again after `updates_on` |

`pointer`:
- `x`, `y`: 0 to 1 across the game's picture. It starts in the middle each time the menu takes the mouse. When the launcher has let go of the mouse (Windows' own cursor is free, for example after another mod switched the launcher's cursor lock off), it is where that cursor is.
- `buttons`: what is held now. 1 left, 2 right, 4 middle, 8 and 16 the side buttons. A click is a bit that was not set on the tick before.
- `wheel`: turned since the last `pointer`. 120 is one notch, up is positive. Some mice send less at a time: add it up.
- `moved`: whether the mouse moved since the last one, to show the pointer only then.

## What the mod does

- It draws the pointer. Keep it a little inside the picture so that it can be seen at the edges.
- While the menu is open it also switches the game's own controls off as before, with `INPUT_LOOK_LR`, `INPUT_LOOK_UD`, `INPUT_ATTACK` and `INPUT_AIM` among them. In the game test both locks were on together.
- It compares `latest` with its own version as numbers, part by part (1.10 is newer than 1.9), and shows "Update for Leonida Collectibles available" with the line of `news` in the menu's language (or the English one) and where to turn the message off, once per new version and session.
- It offers "copy the link" only with `copy_link = true` in `addon`, and otherwise shows the link as text. It says "copied" only after `ok = true`. Without an answer within 2 seconds, treat it as not copied. Set "waiting" before the `emit`, because a refusal can arrive inside it.
- Subscribe while the script loads. Send from a tick, not from the drawing callback.

## Drawing in the add-on's own window (1.2.0)

VISE draws `vise.ui` in the game's picture. With `frame_gen_compat = auto` or `safe` it often leaves that out, so that frame generation keeps working. VISE then offers the drawings to whoever asks (`vise_core_poll_external_hud_v1` in `vise_core.dll`). From the first `hello` on, the add-on asks, and shows what this mod draws in a window of its own over the game.

- **Who draws:** VISE's own layer whenever it is on. The add-on only when it is off. VISE decides that and never gives a drawing to both. The files are the same for both cases.
- **VISE Menu** asks for the same drawings if it is installed. VISE then runs every `on_hud` once for each of the two. The script draws only for the add-on's pass.
- **Only this mod:** the add-on shows what stands between `@leonida_begin` and `@leonida_end`. VISE also runs the `on_hud` of other mods when it is asked. The add-on does not show their drawings.
- **How often:** about 60 times a second while something shows, about 30 while nothing does, 4 while VISE's layer is on. While the game is not in front, nothing is shown, but the add-on still asks about 20 times a second. So the script knows that somebody draws, and does not go back to the old menu.

The events above don't arrive while the map is open, because scripts have no ticks then. So this part does not use them. The script sends orders as texts, and questions as texts to measure:

| Text | Called with | Meaning |
| :--- | :--- | :--- |
| `@leonida_layer` | `measure_text_px` | Width 7001: the add-on draws in this pass. Any other width: it does not. |
| `@leonida_begin`, `@leonida_end` | `draw_text_px` | Around everything the mod draws. |
| `@leonida_have\|<file>` | `measure_text_px` | Width 7001: the picture is ready. 0: it is loading, or can't be read. The first question starts loading it. |
| `@leonida_size` | `draw_text_px` | x and y are the width and height of the next picture. |
| `@leonida_image\|<file>` | `draw_text_px` | The picture at x and y, in the colour and opacity of the text. White changes nothing. Any other colour fills the picture's shape with that colour. That is meant for white icons and works up to one million pixels (for example 1024 x 1024); a larger picture stays as it is. |

`<file>` is a path below VISE's `scripts` folder to a `.png`, `.jpg`, `.jpeg` or `.bmp`, with `/` between folders. A path with `..`, `:` or `\`, or one that starts with `/`, is refused.

`leonidacollectibles_layer.luau` is the script's side of this. Never send an order when `@leonida_layer` was not answered with 7001: VISE would show it as text.

If this VISE has no `vise_core_poll_external_hud_v1`, or the window can't be made, the add-on says so in `vise.log`, and the rest of it works as before.

## Markers of the open map (`pins = 9`)

The mod only puts subcategories on the map when the add-on says `pins = 9`. All events go out on ticks, and there are none while the map is open. A payload stays under 4 KiB, so long ones go in parts.

The two halves share the work like this:

- The mod keeps a fixed **supply** of markers, parked far outside the map (X and Y from 24,576 on). No marker of the supply belongs to an entry.
- The add-on knows every entry of the subcategories on the map. While the map is open, it gives the markers of the supply the entries in view, and parks them again when the map closes.
- The mod has one more marker for each entry within 120 m of the player, at most 60, because the minimap needs markers while the map is closed. The add-on parks these while the map is open.

So a change of what is on the map only has to reach the add-on. The markers stay.

A **block** is what the add-on knows as one: the entries of one category in one subcategory. Blocks have the numbers 1 to 127 and up to 8,192 entries each. An entry's number is `block * 8192 +` its place in the block, from 0. Altogether at most 16,384 entries can show.

| The mod sends | Payload | Meaning |
| :--- | :--- | :--- |
| `pins_block` | `{ block, n }` | A block of `n` entries follows. With `n = 0`, the block is not needed any more |
| `pins_places` | `{ block, d }` | More locations of a block. `d`: 24 hexadecimal digits for each, separated by one space: X, Y and Z as `string.format("%08x", ...)` of the 32 bits of the float (`string.unpack("<I4", string.pack("<f", x))`). 150 fit well |
| `pins_shown` | `{ block, from, d }` | Which entries of a block show, from number `from` on. `d`: a digit for each: 0 not at all, 1 to collect, 2 collected. When an entry is collected, only this has to be sent again |
| `pins_go` | `{ set, room, apart, calm, d }` | These blocks are on the map now. `set` is a higher number each time, `room` how many markers there may be, at most 3,200. `apart`: how close two markers may be before they combine, in thousandths of the picture's width, 0 for only when needed. `calm`: earlier on the zoomed-out map, the more entries there are. `d`: six numbers in hexadecimal for each block: its number, related * 4096 + kind, the style for what is to collect, the style for what is collected (0: none of these shows), and the face of each of the two (0: it looks like its style). Blocks of one kind share markers. Related ones do only where the limit leaves no other way |
| `pins_more` | `{ d }` | More markers for the supply, after all others: number and style of each, in hexadecimal, separated by one space |
| `pins_less` | `{ d }` | The mod has removed these markers. The others keep their order. Without `d`: all of them |
| `pins_near` | `{ d }` | The mod's markers for the minimap, all of them, whenever they change: number and style of each, at most 200 |
| `pins_picture` | `{ style, name, pin, ink, d }` | A second picture for the markers of this style, shown while one stands for several entries. `name`: the style's own icon as VISE knows it. `pin`, `ink`: the colours as numbers. `d`: the drawing, 63 x 55 pixels, three a letter; the add-on has the plate around it. A style without one keeps its icon |
| `pins_picture` | `{ face, was, one, style, name, pin, ink, d }` | A face: the pictures of a subcategory that has no style of its own, because VISE has room for only 64 names of icons and frees none until the game restarts. Its markers have `style`, and on the open map this picture and plate colour instead. `face`: its number, from 1. `was`: the plate colour of `style`, which `pin` replaces. `one`: the drawing for a single entry, 54 x 50 pixels, three a letter. `d`: the one for several |
| `pins_goal` | `{ x, y }` | Where the waypoint is, whenever it changes. Without them there is none. The marker that stands for that entry then stands on it at every zoom, so it covers the game's own waypoint and can be pointed at |
| `pins_off` | empty | Stop and forget everything. The mod also sends it before it begins, in case an earlier script ended without it |

| The add-on sends | Payload |
| :--- | :--- |
| `pins_state` | `{ set, table, ms, places, on = true }` once for each set, when the add-on works with it. `table`: the address of the table below, as decimal text. `ms`: how long the add-on needed. `places`: how many entries show |
| `pins_state` | `{ set, on = false, why }` when it can't work with a set, or stops. `why` is text for the log. A new `pins_go` starts over |

- The add-on works a set out on a thread of its own and takes it over while the map is closed. Until then, the set before it stays in use. If the map is opened in between, it shows the old one.
- For each style in `pins_go`, the supply needs at least one marker with that style: the add-on copies the look from it. An entry with a style that no marker has can't be shown and counts as left out.
- The supply may be smaller than `room`, also for a set in use. Then the add-on combines more. It reads the number of markers at every opening.
- Entries of one kind at exactly the same location always share a marker.
- A removed marker does no harm while fewer than 5 % are gone.

**The table**, all numbers little-endian with 4 bytes, for `vise.memory.read`, also while the map is open:

| At | Content |
| ---: | :--- |
| 0 | `0x3150434C` |
| 4 | version. Odd while it is being written. Read it before and after, and use the rest only if both are the same and even |
| 8 | `set` |
| 12 | 1 while markers are moved, else 0. With 0, the supply is parked |
| 16 | how many entries in view are left out: for the warning |
| 20, 24, 28 | number of markers, blocks and entries |
| 32 | 3,200 rows of 20 bytes, in the order of the supply: marker, whose icon it shows (block * 2, plus 1 for what is collected), entry (-1: shows nothing), first, count |
| 64,032 | the numbers of all entries, sorted so that a combined marker is a row of them |
| 129,568 | what is behind the marker under the cursor: its number, how many rows, then up to 60 rows of block * 2 (plus 1 for what is collected) and number of entries |
| 130,056 | the marker that stands for the waypoint's entry, 0 for none |
| 130,060 | how often the bell was heard |
| 130,064 | 8 bytes: where the bell's pages are, 0 if it does not work here |
| 130,072 | 28 bytes about the game's box beside the marker under the cursor: a number, the state (0 unknown, 1 hidden, 2 there), left, top, right and bottom as floats from 0 to 1 of the screen, and the number again. Read all of it at once, and use it only if both numbers are the same |

A marker stands for `count` entries: number `first` to `first + count - 1` in the part at 64,032. Which marker the cursor is on comes from the game, as before.

**Looks.** A marker can show any entry. The add-on writes the style (+0x88), the picture (+0xE0), the colour (+0xF4), +0x110 and the picture's number (+0x100) of a marker with that style into its record, the number last. Then only its position is changed, not the record's copy of it (+0xD0): the game notices the difference and draws the marker anew. At closing, the look and the position go back the same way.

**The game's box.** The game draws a box with the marker's name beside it. The mod leaves the name blank, but the game would still draw the background, as an empty black box. The add-on gives the two backgrounds of this label a copy of the game's table of functions for them, with one function replaced: it leaves the drawing out while every visible text in the label is blank, and otherwise calls the game's own function. No code or table of the game is changed. If the table or the function that reads a text is not the known one, the add-on leaves the label alone and says so in the log. The game still lays the box out, so its place stays known. The add-on follows the parts of the map's menu from the camera to the background of that box every 5 ms (`src/label.hpp`) and checks the kind and the parent of each part on the way. If one is not what it should be, the state is 0 and the mod places its card by the marker alone.

**The bell.** Events only arrive on ticks, and there are none while the map is open. So that the mod can still say which place its waypoint goes to, the add-on keeps 21 pages of 4,096 bytes that nobody writes to. The mod says an entry's number (20 bits) by reading one byte of the page of each bit that is set, and then one of the last page. The add-on asks Windows which pages were read (`QueryWorkingSetEx`), moves the marker to that entry and raises the number at 130,060. If that number has not changed after 30 drawn frames, the mod reads the pages again, at most twice. At the start the add-on tries the bell on itself. If that fails, the address is 0, and the waypoint moves to the shown place when the map closes.

Earlier add-ons (`pins = 1` to `8`) are treated as if there were none.

`tests/markers_run.sh` tests this with a made-up game.

## Higher marker limit (1.4.0, `limit = 1`)

The game keeps a list of everything that scripts have asked for, markers among it. It has 2,478 entries, so the game refuses more markers at about 2,450 in use. The list is made once, while the game starts. When the player has switched this on, the add-on makes the game ask for 1,500 entries more.

VISE calls the add-on before the game begins (`vise_plugin_start_early`), long before any script runs. So the add-on keeps the switch itself, and a change takes effect at the next start of the game. **The mod keeps no copy of the switch.** It shows what `limit` says.

`limit` has the payload:

| Field | Content |
| :--- | :--- |
| `on` | the switch |
| `raised` | true only when the switch is on and the game's list really has the larger size |
| `all` | how many markers may be in use altogether, the game's own among them: 3,100 when raised, otherwise 2,350 |
| `restart` | true when it is on and will be raised at the next start |
| `why` | `""`, or why it isn't raised (table below) |
| `news` | true once, when the add-on has switched it off at this start and the player hasn't been told |

| `why` | Meaning |
| :--- | :--- |
| `start` | The last start with the raised limit didn't get into the game. It is switched off now |
| `crash` | The game crashed while more than 2,400 markers were in use. It is switched off now |
| `late` | The game had made its list before the add-on could change it |
| `other` | The game's code isn't the one the add-on knows, or the list didn't get the larger size |
| `file` | The add-on can't write its file |
| `early` | VISE made no early call. That is so while its setting `enable_plugin_watch` is on |

With `start` and `crash`, `on` is false. With the others it stays true, and nothing in the game was changed, except for `other` when the list kept its size.

After `limit_set`, `on` in the answer is what was kept. If it isn't what was sent, the file can't be written.

**The file** lies beside the add-on and has the program's name in it, for example `leonida_collectibles_addon.darner.limit.txt`. So every launcher has its own switch and its own crash. Without the file, or with anything unexpected in it, the switch is off. The uninstaller should delete `leonida_collectibles_addon.*.limit.txt`, and an update should leave it alone.

**After a crash:**

- At the start, the file says "trying" before the add-on changes anything. This goes away after 10 seconds of ticks following the first `hello`. If it is still there at the next start, the limit is switched off. Closing the game before that point counts as a failed start as well.
- VISE's shutdown isn't called when a launcher closes the game, so a missing goodbye is no sign of a crash. Instead, while more than 2,400 markers are in use, the add-on notes a serious fault (such as an access violation or a full stack) in the file at the moment it happens. If scripts go on running afterwards, somebody has dealt with the fault, and the note is taken back.
- A game that hangs, or ends without such a fault, isn't recognised. Then the player has to use the switch.

**In the log**, only with the raised limit, lines that begin with `Leonida Collectibles add-on: marker limit:` say how many markers and entries are in use, whenever the highest number has grown by 100, and every five minutes.

`tests/limit_run.sh` tests this with a made-up game.
