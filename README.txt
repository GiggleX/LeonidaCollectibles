LEONIDA COLLECTIBLES

Every collectible of GTA VI on the game's own map, with pictures and clues, ticked off as you find them.

YOU NEED
- GTA VI 1.0.2.1
- a mod loader, for example Vodka-continued, with VISE 1.0.1 or newer in it (install.bat can put VISE in, see below)
- Windows 10 or 11, and about 60 MB of space

INSTALL
1. Close the game.
2. Unzip this folder anywhere and double-click install.bat.
   It finds your mod loader and your game by itself, and asks if it can't. It takes the pictures and the vehicles'
   descriptions out of your own copy of the game (this only reads the game's files) and copies the mod. This takes about half a minute.
3. Start the game. F3, or R3 + D-pad down, opens the menu.

NO VISE YET? (EXPERIMENTAL)
This mod runs on VISE (VI Script Extender, by letilav0). If your mod loader has none, install.bat offers to install it, and
asks before it does anything: it downloads the newest VISE from https://github.com/letilav0/VISE/releases, checks it, and runs
VISE's own installer for your mod loader's folder. If it finds no mod loader, or more than one, you pick. There are many mod
loaders, and we could not try them all, so this may fail with yours: then it says so, and you can install VISE yourself from
that page. A VISE that is already there is left alone. VISE's trainer menu is not installed; run VISE's Install-VISE.cmd if you
want it. uninstall.bat takes out this mod, not VISE.

To update, close the game and run update.bat. It looks at this mod's page on GitHub, and
if there is a newer version it checks the download and installs it. It only goes online
when you run it. Or download the new version yourself and run its install.bat. Your ticks
and settings stay either way.
If you had CompletionistVI, it is replaced; a copy is kept in completionist_backup in your mod loader's folder.

UNINSTALL
Double-click uninstall.bat. It takes out only this mod's files. Your ticks stay in scripts\.data\completionist.json,
and your keybind file in scripts\lib\completionist_keys.luau.

ON THE MAP
The icon under the cursor shows a card: picture, clue, how far its list is, and at a clothing store what Lucia and Jason
still miss there, by kind.
                                  Keyboard    Controller
  hover cards on and off          H           hold Y (Triangle)
  the mod's icons on and off      J           press both sticks in (L3 + R3)
  tick what the card shows        Y           Y (Triangle), and once more to confirm
  teleport to what it shows       T           X (Square), once more, then close the map. Only with Teleport on in the settings
What you find near you leaves the map a second or two later. While the map is open, the mod's lists stand still.

SETTINGS
Language: "Automatic" takes the language of the game, or English if the mod does not have it. English, German, Spanish,
Portuguese and Romanian can be picked.
Keybinds: the mod's shortcuts for keyboard and controller. When two have the same button, the upper one works, and the lower one
gets a gold frame and stays off until you pick another. Pick a row and press Enter or A, then press the key or button you want.
Backspace or B leaves it as it was; Delete, or LB alone, turns it off. The key that opens the menu has to be pressed once more
before it changes. The arrows, Enter, Backspace, A, B, LB and RB always stay the same in the menu. All icons follow your keys.
Keybind file: does F3 clash with something else before you can even open the menu? Open scripts\lib\completionist_keys.luau in your
mod loader's folder with a text editor and write your key there. Whatever you changed last counts, there or in the menu; keys
picked in the menu don't show in the file. Updates leave the file as it is, and the mod works without it.
Button Names: which controller buttons the menu shows, Xbox or PlayStation.

CLOTHING
Clothing stores and shoe stores are on the map until Lucia and Jason own everything they sell. The card of a store shows
how much each of them has. Gun stores and small shops can be switched on from the Clothing page of the menu, which also
lists every piece, and those no store sells. The game only shows the wardrobe of the one you play: play each of them once.

THE MENU
Categories, their lists and the entries from left to right, picture and details at the far right. The foot of the menu shows the keys that
do something where you are.
                                  Keyboard    Xbox          PlayStation
  move                            arrows      D-pad         D-pad
  open, set a route               Enter       A             X
  back                            Backspace   B             O
  another category                 Q / E       LB / RB       L1 / R1
  nearest one still to find       F           Y             Triangle
  mark as found, or not found     Space       X             Square        (asks first; on a list: starts a tour)
  list on the map or off          M           LT            L2
  to find / found / all           V           View          Share
  next place of the same thing    N           press RS      R3
  reveal a hidden mission         R           press RS      R3            (press twice)
  groups (cards, weapons, ...)    G           press RS      R3            (by set or type, or all in one list)
  vehicles: by type and sorting   G           press RS      R3
  search (in the first column)    Space       X             Square
  show or hide a code             C           press LS      L3
  teleport                        T           RT            R2            (press twice; only if you turn it on in Settings)
"Also near this place" in the details lists what else you still need close by. Missions you have not revealed are never in it.
LT and RT only work in a vehicle while it stands still.

COUNTS
The same watch can lie at several places: one found ticks all of them, and it counts once (34 watches at 39 places).
The two playlists have 7 posters. The Sniper of La Perle needs all 4 of its posters, The Vault Radio any 1 of its 3.
Gold is Completionist: everything the mod keeps track of. Green is what 100% needs. Settings > Completionist Mode picks which
of the two you see. With it off, Hide Extras takes away the lists 100% doesn't need. What Next shows what is almost done.

VEHICLES
The Vehicles list is there to look things up: picture, category, the game's own description and ratings, also of vehicles you
have not found. The descriptions are taken out of your own game by install.bat, in English, German, Spanish and Portuguese.
Standout vehicles have ratings of their own, better than those of the normal model. The mod does not know them yet: it says TBD.

SPOILERS
The Story & Tasks page is hidden until you turn it on in Settings; then nothing in the menu counts missions.
Missions you have not done yet show as "Story mission 48", in every list, message and card. Reveal them one at a time, or all
with Settings > Mission Spoilers.

MOUSE AND UPDATE NOTICE (OPTIONAL)
The mouse in the F3 menu, and a message when a newer version is out, need a small add-on: Optional-Mouse-Addon, a download of
its own next to the mod's. VISE scripts can't do either by themselves. The mod does not need it: if you leave it out, or your
antivirus blocks it, everything works with keyboard and controller. If it stops while you play, the pointer goes away and the
keys go on. With the add-on: move the mouse in the menu; left click picks and opens, right click goes back, the wheel scrolls.
Every 30 minutes, and when the game starts, the add-on asks this mod's GitHub page for the newest version number. It sends
nothing about you and installs nothing. Settings > Update Notice turns that off.

THE MENU'S PAGES
Settings > Menu Pages: show or hide a page, move it with left and right, or go back to the default order (F, or the button
shown at the foot of the menu). A hidden page only leaves the menu; its ticks, icons and warnings go on.

KNOWN ISSUES
The black box: while the mod's cards are on, an empty black box can show next to the icon under the cursor on the map. It only
looks wrong, everything works. H (or holding Y on a controller) turns the cards off.

Homestead and the mouse: after you open and close Homestead, the mouse may no longer turn the camera. Press F6 once to get it
back. F6 is the mouse lock of VODKA Continued; if you gave it another key, press that one. Homestead can switch this lock off
when it opens and not back on when it closes. It is not caused by this mod, and it was reported to Homestead's author.
Seen with Homestead 0.5.0 and VODKA Continued 1.1.0-beta.1; it may not happen on every PC.

REPORT A PROBLEM
Something doesn't tick, or something is wrong? Open Settings > Report a Problem in the menu and press the button, close the
game, and run report.bat from this folder. It puts copies of up to four files into one zip and explains each before it does.
You can leave out any of them:
- Your newest save, the whole file: how far you are in the story, what you collected, bought and wear, your money and your
  statistics. Whoever has it can probably play on from it. It can't be read like a text. In the saves we looked through there
  was no player name, e-mail address or account name, but we don't know what every value in it means.
- vise.log: what VISE and all your mods wrote down since the game last started. Names of your mods, the folders they are in,
  versions, times and errors. Your Windows name and your PC's name are replaced by "(name removed)"; other folder names stay.
- completionist.json: your ticks for each save, the mod's settings, places where things were found, the clothes you own, and
  when and how long you played your last sessions.
- completionist_keys.luau: your keybind file.
What becomes public: nothing until you add the zip to a report on GitHub. report.bat sends nothing. Reports on GitHub are
public: anyone can see yours with your GitHub name on it, download the zip and open every file in it. GitHub takes the file the
moment you drop it into the page, even before you post the report. You can delete it later, but others may have a copy by then,
and an old link may still work. A report without the zip helps too.

TICKS
Entries that surely tick themselves can't be ticked by hand, because a wrong tick would hide what is still missing. If one is
wrong, please send a report instead. Settings > Manual Ticks turns ticking by hand on for everything.
While Manual Ticks is off, the mod also compares the ticks you made by hand with the game, after loading and every few minutes. If
the game says twice that you don't have that very thing, the tick goes. It keeps a copy of your ticks first, inside
completionist.json, and vise.log names each one. Where the game can't answer for a single entry, your tick stays.
Most things tick themselves from what the game has counted, also what you found before, flamingos and all
standout vehicles included. Races, challenges, video games, pool, mini golf and messages in a bottle only tick while the
single ones add up to the game's own total. If they don't, the menu says so and you tick them by hand.
SCOOP containers tick as you open them, and those from before if the game still has them in its list: look through the rest
yourself. The containers need game version 1.0.2.1; on another one you tick them all by hand.

MISSABLES
The Missables page of the menu lists what can be missed for good, by chapter. "closes in 3" means: three story missions
from now. A message warns you when a closing point is near; how early, and if later chapters show, is on the Settings page.
Most of what the game records ticks itself. Where nobody has seen that work yet, the entry says "Ticked, but not certain": take the
tick away if it is wrong, and the mod won't set it again. The rest is ticked by hand, for each savegame.
The entries are in scripts\lib\completionist_missables.luau, a text file you can edit. An update replaces it: keep a copy.

CREDITS AND LICENCE
See CREDITS.md. The mod may be shared under the GPL, version 3 (LICENSE.txt).
