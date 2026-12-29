# How the add-on and the mod talk (protocol 1)

Both use VISE's events (`vise.events` in the script). Every name starts with `leonida_collectibles:`.
Without the add-on nobody answers. The mod still tracks everything, but while VISE's own layer is off it has only the old menu and no map cards.

## The mod sends (no payload, except `copy_link`; an empty table is fine)

| Event | When | What the add-on does |
| :--- | :--- | :--- |
| `hello` | after loading, on a tick, then every 5 seconds until `addon` arrives, at most 12 times | answers with `addon`; silent on any game version but 1.0.2.1 |
| `mouse_on` | on **every tick** while the F3 menu is open | takes the mouse from the game and sends `pointer` every tick |
| `mouse_off` | when the menu closes, and in `vise.on_unload` for "reload" and "removed" | gives the mouse back at once |
| `updates_on` | once after `addon` if the switch in Settings is on, and when it is switched on | looks for a newer release now, then every 30 minutes |
| `updates_off` | when it is switched off | no more requests |
| `copy_link` | when the player asks for a guide's link, only if `addon` said `copy_link = true` | puts the link on the Windows clipboard and answers with `copied` |
| `check_now` | when the player presses the button for it, only if `addon` said `check_now = true` | asks GitHub once, right away, also after `updates_off`, and answers with `checked` |

If `mouse_on` stops coming, the mouse goes back after half a second. It also goes back while the game is not in front.
Nothing goes online before `updates_on` or `check_now`. Sending it again does not cause an extra request.

`check_now` is ignored, without an answer, while the last one is still running and within 10 seconds of the last accepted one. In the rare case that GitHub did not answer at all, "running" can last a little longer than its `checked`.

`copy_link` has the payload `{ url = "https://..." }`. The link must start with `https://`, have a normal host name (no user name, no port) and at most 300 characters: letters, digits and `-._~/?#&=+%,:;!*()`. Anything else is refused, and so is a request while the game is not in front. The clipboard then stays as it was. The add-on never reads the clipboard and never opens a link.

## The add-on sends

| Event | Payload |
| :--- | :--- |
| `addon` | `{ version = "1.2.2", protocol = 1, copy_link = true, check_now = true, layer = true }`. `layer` says that this version can draw (see below); the script does not need it. `copy_link` and `check_now` are missing in 1.0.0, which can do neither: test for `p.copy_link == true` and `p.check_now == true`, not for the version. With another protocol number the mod should not use the add-on. |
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
