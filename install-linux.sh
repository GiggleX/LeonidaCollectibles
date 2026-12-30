#!/usr/bin/env bash
# Leonida Collectibles on Linux, for PengVIn with its VISE mod. EXPERIMENTAL: never tested in the game.
# Double-click it and choose to run it, or use a terminal in this folder:
#   bash install-linux.sh                   installs or updates the mod
#   bash install-linux.sh --uninstall       removes the mod; VISE, your collected entries, settings and keybind file stay
#   bash install-linux.sh --mods FOLDER     PengVIn's mods folder, when it is not found
#   bash install-linux.sh --game FOLDER     the game's folder (with game_scarlett_master.exe), when it is not found
# Takes pictures, vehicle descriptions and names in other languages out of your own copy of the game.
# Only reads the game, never changes it or its saves. Does not go online.
set -euo pipefail

stop() { printf '\n%s\nNothing was changed.\n' "$1" >&2; exit 1; }

# Started with a double-click: there is no window to read and answer in, so open one.
if [ ! -t 0 ] && [ ! -t 1 ] && [ $# -eq 0 ] && [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]; then
    me=$(readlink -f -- "${BASH_SOURCE[0]}")
    for t in xdg-terminal-exec 'konsole -e' 'ptyxis --' 'kgx --' 'gnome-terminal --' 'xfce4-terminal -x' 'alacritty -e' kitty foot 'xterm -e'; do
        # shellcheck disable=SC2086
        if command -v "${t%% *}" >/dev/null; then exec $t bash "$me" --window; fi
    done
fi

here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
mods='' game='' remove=no window=no tmp=''
while [ $# -gt 0 ]; do
    case $1 in
        --uninstall) remove=yes ;;
        --mods) [ $# -ge 2 ] || stop 'Please give the folder after --mods.'; mods=$2; shift ;;
        --game) [ $# -ge 2 ] || stop 'Please give the folder after --game.'; game=$2; shift ;;
        --window) window=yes ;;
        -h | --help) sed -n '2,10s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; exit 0 ;;
        *) stop "Unknown option: $1" ;;
    esac
    shift
done
[ -z "$game" ] || [ -d "$game" ] || stop "The game's folder was not found: $game"

leave() {
    [ -z "$tmp" ] || rm -rf -- "$tmp"
    if [ "$window" = yes ]; then read -rp $'\nPress Enter to close this window. ' _ || true; fi
}
trap leave EXIT

# A question: only Y is a yes. Without anybody to ask, the answer is no.
yes() { local a=''; [ -t 0 ] || return 1; read -rp "$1 Type Y for yes, anything else for no: " a || true; [[ $a =~ ^[[:space:]]*([yY]|[yY][eE][sS])[[:space:]]*$ ]]; }
# Lets the player pick a folder, in a window where there is one, or type it. Prints nothing if they don't.
pick() {
    [ -t 0 ] || return 0
    local d=''
    if [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ] && command -v kdialog >/dev/null; then d=$(kdialog --title "$1" --getexistingdirectory "$HOME" 2>/dev/null) || true
    elif [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ] && command -v zenity >/dev/null; then d=$(zenity --file-selection --directory --title "$1" 2>/dev/null) || true
    else read -rep "$1 (or just Enter): " d || true; fi
    case $d in '~/'*) d=$HOME/${d#'~/'} ;; \'*\' | \"*\") d=${d:1:-1} ;; esac
    printf '%s' "$d"
}

# One value of PengVIn's settings: setting <section, empty for the top> <name>
config=${XDG_CONFIG_HOME:-$HOME/.config}/PengVIn/config.toml
setting() {
    [ -f "$config" ] || return 0
    local v
    v=$(awk -v section="$1" -v name="$2" '
        /^[ \t]*\[/ { at = $0; gsub(/^[ \t]*\[|\].*$/, "", at); next }
        at == section && $0 ~ "^[ \t]*" name "[ \t]*=" { if (match($0, /"[^"]*"|\047[^\047]*\047/)) print substr($0, RSTART + 1, RLENGTH - 2); exit }' "$config")
    case $v in '~/'*) v=$HOME/${v#'~/'} ;; esac
    printf '%s' "$v"
}
# PengVIn's mods folder: from --mods, else from its settings, else where it is by default.
[ -n "$mods" ] || mods=$(setting title mods)
[ -n "$mods" ] || mods=${XDG_DATA_HOME:-$HOME/.local/share}/PengVIn/mods
if [ ! -d "$mods" ]; then
    # PengVIn is there but never had a mod: the folder is made below. Otherwise ask.
    if [ "$mods" != "${XDG_DATA_HOME:-$HOME/.local/share}/PengVIn/mods" ] || { [ ! -d "${mods%/mods}" ] && [ ! -f "$config" ]; }; then
        printf "PengVIn's mods folder was not found: %s\n" "$mods"
        mods=$(pick "PengVIn's mods folder")
        [ -n "$mods" ] && [ -d "$mods" ] || stop "Without PengVIn's mods folder, the mod can't be installed. You can also give it with:
  bash install-linux.sh --mods /path/to/mods"
    fi
fi
mods=${mods%/}

data=$mods/.pengvin/data/vise
to=$data/user-scripts                          # the player's own scripts: updates of VISE leave this folder alone
list=$data/leonidacollectibles_files.txt       # what this script copied, for updating and removing
keys=lib/leonidacollectibles_keys.luau         # the player's own keybinds: never overwritten or removed
saved=$data/scripts/.data/leonidacollectibles.json

closed() {
    if command -v pgrep >/dev/null && pgrep -ix 'pengvin.*' >/dev/null; then
        stop 'PengVIn is running. Please close the game and its launcher, and start this again.'
    fi
}
closed

# Only names this mod uses count, whatever the list says.
ours() { [[ $1 =~ ^(leonidacollectibles[a-z0-9_]*\.luau|lib/leonidacollectibles_[A-Za-z0-9_-]+\.(luau|png)|leonidacollectibles_game/[A-Za-z0-9_-]+\.(png|jpg))$ && $1 != "$keys" && $1 != lib/leonidacollectibles_own.luau ]]; }
old=()
extracted() { [[ $1 == *.jpg || $1 == lib/leonidacollectibles_about_* || $1 == lib/leonidacollectibles_game_* ]]; }   # the player's own, not in the package
if [ -f "$list" ]; then while IFS= read -r f || [ -n "$f" ]; do if ours "$f"; then old+=("$f"); fi; done < "$list"; fi

if [ "$remove" = yes ]; then
    [ ${#old[@]} -gt 0 ] || stop 'This mod was not installed there by install-linux.sh.'
    for f in "${old[@]}"; do rm -f -- "$to/$f"; done
    rm -f -- "$list"
    rmdir -- "$to/leonidacollectibles_game" "$to/lib" 2>/dev/null || true
    printf 'The mod is removed. VISE stays, because other mods may need it. These files stay, and you can delete them:\n  %s\n  %s\n' "$saved" "$to/$keys"
    exit 0
fi

from=$here/scripts
[ -f "$from/leonidacollectibles.luau" ] && [ -f "$here/installer/leonidacollectibles_keys.luau" ] || stop 'Files are missing. Please extract the whole download and start this script from its folder.'

if [ -e "$mods/vise/scripts/leonidacollectibles.luau" ]; then stop "There is a copy of this mod in $mods/vise/scripts, and VISE would use that one.
Please delete the files there whose names start with leonidacollectibles."; fi

# ---- VISE ----
# PengVIn gets, builds and updates VISE itself, in its launcher. This script only looks whether it is there, new enough and on.
older() { [ "$1" != "$2" ] && [ "$(printf '%s\n' "$1" "$2" | sort -V | head -n 1)" = "$1" ]; }

# PengVIn keeps in state.toml which mods are on. A new mod is off.
state=$mods/.pengvin/state.toml
is_on() { [ -f "$state" ] && awk '/^[ \t]*\[/ { on = ($0 ~ /^[ \t]*\[enabled\]/); next } on && /^[ \t]*"?vise"?[ \t]*=[ \t]*true/ { y = 1 } END { exit !y }' "$state"; }
turn_on() {
    local new f
    if [ -L "$state" ]; then return 1; fi
    if [ ! -e "$state" ]; then
        # At its first start, PengVIn fills this file from older settings and mods. Then it has to do that itself.
        for f in "$mods"/* "$mods/.data"; do if [ -e "$f" ] && [ "$f" != "$mods/vise" ]; then return 1; fi; done
        if [ -f "$config" ] && grep -Eq 'villain_wear|cheat_menu' "$config"; then return 1; fi
        mkdir -p -- "$mods/.pengvin"
        printf '[enabled]\nvise = true\n' > "$state"
        return 0
    fi
    grep -Eq '^[ \t]*\[enabled\][ \t]*(#.*)?$' "$state" || return 1
    new=$(mktemp "$mods/.pengvin/.state.XXXXXXXX")
    awk '/^[ \t]*\[/ { on = ($0 ~ /^[ \t]*\[enabled\]/); print; if (on) print "vise = true"; next } on && /^[ \t]*"?vise"?[ \t]*=/ { next } { print }' "$state" > "$new"
    chmod --reference="$state" "$new" 2>/dev/null || true
    mv -- "$new" "$state"
}

version=''
if [ -f "$mods/vise/mod.toml" ]; then
    version=$(sed -n 's/^[[:space:]]*version[[:space:]]*=[[:space:]]*"\([0-9][0-9.]*\).*/\1/p' "$mods/vise/mod.toml" | head -n 1)
    version=${version:-unknown}
fi
note='' on=no
if [ -z "$version" ]; then
    note="IMPORTANT: the mod needs VISE, which is not in PengVIn's mods folder yet. PengVIn installs it for you:
  1. Open Mods in PengVIn's launcher. If VISE is listed there, turn it on.
  2. Otherwise choose Browse, then VISE, then Install. This can take some minutes, because PengVIn builds it first.
This mod is already in place and works as soon as VISE is on."
elif [ "$version" != unknown ] && older "$version" 1.1.0; then
    note="IMPORTANT: the mod needs VISE 1.1.0 or newer, and you have $version.
Update it in PengVIn's launcher: open Mods, choose Browse, then VISE, then Update. This mod works after that."
else
    if is_on || yes 'VISE is installed, but turned off in PengVIn. Turn it on?'; then on=yes; fi
fi

# Everything the package has. The two completionist... files only serve updates from old Windows versions.
new=()
while IFS= read -r -d '' f; do
    f=${f#"$from/"}
    if ours "$f"; then new+=("$f"); fi
done < <(find "$from" -type f -print0 | sort -z)

# The game's pictures and texts, into a folder of their own first. Without them the mod still works, so nothing here stops the installation.
[ -n "$game" ] || game=$(setting '' game)
if [ -z "$game" ] || [ ! -d "$game" ]; then
    echo "The game's folder was not found. The mod can show the game's pictures when you pick the folder with game_scarlett_master.exe."
    game=$(pick "The game's folder")
fi
mine=()
if [ -z "$game" ] || [ ! -d "$game" ]; then
    echo "Continuing without the game's pictures. To add them later, start this again."
else
    for base in "${TMPDIR:-/tmp}" "${XDG_CACHE_HOME:-$HOME/.cache}"; do   # programs may not be allowed to run in the first
        tmp=$(mktemp -d "$base/leonidacollectibles.XXXXXXXX" 2>/dev/null) || { tmp=''; continue; }
        code=0
        cp -- "$here/installer/linux/extract" "$tmp/extract" 2>/dev/null && chmod +x "$tmp/extract" && { "$tmp/extract" >/dev/null 2>&1 || code=$?; }
        [ "$code" != 2 ] || break   # 2: it ran, and asks for its folders
        rm -rf -- "$tmp"; tmp=''
    done
    if [ -z "$tmp" ]; then
        echo "The program that reads the game's pictures cannot run on this computer."
    else
        printf 'Reading pictures and texts from your game. This can take a few minutes.\n  %s\n' "$game"
        if "$tmp/extract" "$game" "$here/installer" "$tmp/out"; then
            while IFS= read -r -d '' f; do
                f=${f#"$tmp/out/"}
                if ours "$f" && extracted "$f"; then mine+=("$f"); fi
            done < <(find "$tmp/out" -type f -print0 | sort -z)
        fi
    fi
fi
kept=()
if [ ${#mine[@]} -eq 0 ]; then   # keep what an earlier installation took out of the game
    for f in "${old[@]}"; do if extracted "$f" && [ -f "$to/$f" ]; then kept+=("$f"); fi; done
fi

closed   # reading the game took a while
mkdir -p -- "$to/lib" "$to/leonidacollectibles_game"
if [ -f "$saved" ]; then cp -p -- "$saved" "$saved.before-install"; fi
all=("${new[@]}" "${mine[@]}" "${kept[@]}")
printf '%s\n' "${old[@]}" "${all[@]}" | sed '/^$/d' | sort -u > "$list"   # both, in case the copying is interrupted
for f in "${mine[@]}"; do cp -- "$tmp/out/$f" "$to/$f"; done
for f in "${new[@]}"; do cp -- "$from/$f" "$to/$f"; done
declare -A now=()
for f in "${all[@]}"; do now[$f]=1; done
for f in "${old[@]}"; do if [ -z "${now[$f]:-}" ]; then rm -f -- "$to/$f"; fi; done
printf '%s\n' "${all[@]}" > "$list"
if [ ! -f "$to/$keys" ]; then   # F3 is PengVIn's performance display, so the menu starts on F7
    sed 's/^\([[:space:]]*\)-- open_menu = "F3", /\1open_menu = "F7",    /' "$here/installer/leonidacollectibles_keys.luau" > "$to/$keys"
fi

if [ "$on" = yes ] && ! is_on; then turn_on || true; fi
if [ -z "$note" ]; then
    if is_on; then echo "VISE $version is installed and turned on."
    else note="IMPORTANT: VISE is turned off. Open Mods in PengVIn's launcher and turn it on, or this mod can't run."; fi
fi

if [ ${#mine[@]} -gt 0 ]; then pictures="Also added ${#mine[@]} files from your own game. They belong to the game: please don't share them."
elif [ ${#kept[@]} -gt 0 ]; then pictures="Nothing new was read from the game. The ${#kept[@]} files from last time stay."
else pictures="Without the game's pictures and texts. The mod works without them."; fi

cat <<END
Installed ${#new[@]} files of the mod in
  $to
$pictures

${note:+$note

}Start the game in PengVIn. The menu opens with F7, or R3 + D-pad down on a controller,
unless you chose something else in the menu or in
  $to/$keys

EXPERIMENTAL: we could not test this on Linux. Please tell us whether it works:
  https://github.com/GiggleX/LeonidaCollectibles/issues/new/choose
VISE's log is $mods/.pengvin/logs/vise.log
END
