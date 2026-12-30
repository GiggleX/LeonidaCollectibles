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
| `addon` | `{ version = "1.4.0", protocol = 1, copy_link = true, check_now = true, layer = true, pins = 2, limit = 1 }`. `pins = 2` says that it can move markers on the open map, `limit = 1` that it can raise the marker limit (last two sections). `layer` says that this version can draw (see below); the script does not need it. `copy_link` and `check_now` are missing in 1.0.0, which can do neither: test for `p.copy_link == true` and `p.check_now == true`, not for the version. With another protocol number the mod should not use the add-on. |
| `limit` | Whether the marker limit is raised (last section). Right after every `addon`, and after `limit_set` |
| `pointer` | `{ x, y, buttons, wheel, moved }` on every tick with the mouse |
| `copied` | `{ ok = true }` or `{ ok = false }`, once for each `copy_link`. A refusal comes at once, still inside the `emit` call. Otherwise it comes on a later tick, normally the next few, and after about half a second when another program keeps the clipboard busy |
| `checked` | `{ ok = true, version = "1.2.0" }` with the newest release on GitHub, whether it is newer or not, or `{ ok = false }` when there was no usable answer (no connection, GitHub down, or too many requests from this address). Once for each accepted `check_now`, on a later tick, after 15 seconds at the latest. While the regular looks are on, `latest` comes as well |
| `latest` | `{ version = "1.2.0" }`, the newest release on GitHub, whether it is newer or not: after each look that worked, and again after `updates_on` |

`pointer`:
- `x`, `y`: 0 to 1 across the game's picture. It starts in the middle each time the menu takes the mouse. When the launcher has let go of the mouse (Windows' own cursor is free, for example after another mod switched the launcher's cursor lock off), it is where that cursor is.
- `buttons`: what is held now. 1 left, 2 right, 4 middle, 8 and 16 the side buttons. A click is a bit that was not set on the tick before.
- `wheel`: turned since the last `pointer`. 120 is one notch, up is positive. Some mice send less at a time: add it up.
- `moved`: whether the mouse moved since the last one, to show the pointer only then.

## What the mod does

- It draws the pointer. Keep it a little inside the picture so that it can be seen at the edges.
- While the menu is open it also switches the game's own controls off as before, with `INPUT_LOOK_LR`, `INPUT_LOOK_UD`, `INPUT_ATTACK` and `INPUT_AIM` among them. In the game test both locks were on together.
- It compares `latest` with its own version as numbers, part by part (1.10 is newer than 1.9), and shows "Update for Leonida Collectibles available" like its start message, once per new version and session.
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

## Markers of the open map (`pins = 2`)

Only when the player has switched splitting on. All events go out on ticks. A payload stays under 4 KiB, so long lists go in parts. Lists count from 1, places from 0 in the order they were sent.

| The mod sends | Payload | Meaning |
| :--- | :--- | :--- |
| `pins_begin` | `{ set, lists, room, combine }` | A new set of places. `set` is a new number each time, `lists` at most 160, `room` how many markers there may be, `combine` false for single markers only. A set in use goes on until `pins_made` for the new one |
| `pins_places` | `{ set, list, d }` | `d`: places separated by one space, each 24 hexadecimal digits: X, Y and Z as `string.format("%08x", ...)` of the 32 bits of the float (`string.unpack("<I4", string.pack("<f", x))`). 150 fit well. At most 8,192 in all, and none twice in a list |
| `pins_end` | `{ set }` | All places are sent |
| `pins_made` | `{ set, list, style, d }` | After `pins_shares`. `d`: the markers of this list, their numbers in hexadecimal, separated by one space. `style`: the style's number as the game stores it. Every marker must be a point and stand exactly on one of the list's places, or have an X of more than 20,000 when it isn't needed |
| `pins_go` | `{ set, d }` | Start. `d`: markers that must never move, such as the destination, at most 64 |
| `pins_fixed` | `{ d }` | Only that list again, when the destination changes |
| `pins_off` | empty | Stop and forget everything |

| The add-on sends | Payload |
| :--- | :--- |
| `pins_shares` | `{ set, table, d }`, once after `pins_end`, on a later tick. `d`: how many markers each list gets, separated by spaces. `table`: the address of the table below, as decimal text |
| `pins_state` | `{ set, on, why }` after `pins_go` and when it stops. `why` is text for the log, only when `on` is false. A new `pins_begin` starts over |

- The mod may move its markers with `SET_BLIP_COORDS` on ticks at any time. The add-on reads where they are at every opening and puts them back there at closing.
- Found places are a list of their own. When a place is found, send a new set. Until then the old one goes on.
- A removed marker does no harm while fewer than 5 % are gone.

**The table**, all numbers little-endian with 4 bytes, for `vise.memory.read`, also while the map is open:

| At | Content |
| ---: | :--- |
| 0 | `0x3150434C` |
| 4 | version. Odd while it is being written. Read it before and after, and use the rest only if both are the same and even |
| 8 | `set` |
| 12 | 1 while markers are moved, else 0. With 0, the mod's own places are right |
| 16 | how many places in view are left out: for the warning |
| 20, 24, 28 | number of markers, lists and places |
| 32 | 3,200 entries of 20 bytes, in the order of `pins_made`: marker, list (from 0), place (-1: shows nothing), first, count |
| 64,032 | 160 numbers: where each list begins in the next part |
| 64,672 | the places of all lists, sorted so that a group is a row of them |

A marker stands for `count` places: number `first` to `first + count - 1` after its list's beginning in the last part. Which marker the cursor is on comes from the game, as before.

The table was smaller in the unreleased add-on 1.3.0 (`pins = 1`: 2,600 entries, the next parts at 52,032 and 52,672).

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
