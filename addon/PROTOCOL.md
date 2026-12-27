# How the add-on and the mod talk (protocol 1)

Both use VISE's events (`vise.events` in the script). Every name starts with `leonida_collectibles:`.
Without the add-on nobody answers, and the mod works as it always did.

## The mod sends (no payload)

| Event | When | What the add-on does |
| :--- | :--- | :--- |
| `hello` | after loading, on a tick, then every 5 seconds until `addon` arrives, at most 12 times | answers with `addon`; silent on any game version but 1.0.2.1 |
| `mouse_on` | on **every tick** while the F3 menu is open | takes the mouse from the game and sends `pointer` every tick |
| `mouse_off` | when the menu closes, and in `vise.on_unload` for "reload" and "removed" | gives the mouse back at once |
| `updates_on` | once after `addon` if the switch in Settings is on, and when it is switched on | looks for a newer release now, then every 30 minutes |
| `updates_off` | when it is switched off | no more requests |

If `mouse_on` stops coming, the mouse goes back after half a second. It also goes back while the game is not in front.
Nothing goes online before `updates_on`. Sending it again does not cause an extra request.

## The add-on sends

| Event | Payload |
| :--- | :--- |
| `addon` | `{ version = "1.0.0", protocol = 1 }`. With another protocol number the mod should not use the add-on. |
| `pointer` | `{ x, y, buttons, wheel, moved }` on every tick with the mouse |
| `latest` | `{ version = "1.2.0" }`, the newest release on GitHub, whether it is newer or not: after each look that worked, and again after `updates_on` |

`pointer`:
- `x`, `y`: 0 to 1 across the game's picture. It starts in the middle each time the menu takes the mouse.
- `buttons`: what is held now. 1 left, 2 right, 4 middle, 8 and 16 the side buttons. A click is a bit that was not set on the tick before.
- `wheel`: turned since the last `pointer`. 120 is one notch, up is positive. Some mice send less at a time: add it up.
- `moved`: whether the mouse moved since the last one, to show the pointer only then.

## What the mod does

- It draws the pointer. Keep it a little inside the picture so that it can be seen at the edges.
- While the menu is open it also switches the game's own controls off as before, with `INPUT_LOOK_LR`, `INPUT_LOOK_UD`, `INPUT_ATTACK` and `INPUT_AIM` among them. In the game test both locks were on together.
- It compares `latest` with its own version as numbers, part by part (1.10 is newer than 1.9), and shows "Update for Leonida Collectibles available" like its start message, once per new version and session.
- Subscribe while the script loads. Send from a tick, not from the drawing callback.
