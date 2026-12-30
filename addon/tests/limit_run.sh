#!/bin/bash
# Usage: tests/limit_run.sh <folder with the VISE source> [built add-on]. Needs g++, g++-mingw-w64-x86-64-posix and wine64.
here=$(cd "$(dirname "$0")/.." && pwd); t=$(mktemp -d); failed=0
g++ -std=c++20 -Wall -Wextra "$here/tests/room_test.cpp" -o "$t/r" && "$t/r" | tail -1 || exit 1
[ -n "$2" ] || "$here/build.sh" "$1" || exit 1
x86_64-w64-mingw32-g++ -std=c++20 -O1 -static -I"$1/sdk/include" "$here/tests/limit_test.cpp" -o "$t/darner.exe" || exit 1; cp "$t/darner.exe" "$t/tequila.exe"
run() { # folder, program, steps
    mkdir -p "$t/$1"; [ -e "$t/$1/addon.asi" ] || cp "${asi:-$here/out/leonida_collectibles_addon.asi}" "$t/$1/addon.asi"
    env -i HOME="$HOME" PATH="$PATH" WINEPREFIX="${WINEPREFIX:-$HOME/.wine-addon-test}" WINEDEBUG=-all timeout 60 "${WINE:-/usr/lib/wine/wine64}" "$t/$2.exe" "Z:$t/$1/addon.asi" "$3" > "$t/$1.log" 2>/dev/null; }
asi=$2
see() { if grep -qF -- "$2" "$t/$1.log"; then echo "PASS $3"; else echo "FAIL $3"; sed "s/^/   /" "$t/$1.log"; failed=1; fi; }
kept() { if grep -qF -- "$2" "$t/$1/addon.${4:-darner}.limit.txt" 2>/dev/null; then echo "PASS $3"; else echo "FAIL $3: $(cat "$t/$1/"*.limit.txt 2>/dev/null)"; failed=1; fi; }
off='bytes e8 4283977732' up='bytes b8 3978'
a() { run a darner '-'; run a darner ''; see a "$off" "switched off: the game's code stays as it is"; see a '"on":false,"raised":false,"all":2350,"restart":false,"why":"","news":false' "and the script hears 2,350"
      run a darner '?'; kept a 'on=0' "a payload that makes no sense changes nothing"
      run a darner '+'; see a '"on":true,"raised":false,"all":2350,"restart":true,"why":""' "switched on: needs a restart"
      run a tequila ''; see a "$off" "another launcher in the same folder has a switch of its own"
      run a darner 'w'; see a "$up" "the next start asks for 3,978"; see a 'around 1' "and nothing around it is changed"; see a '"on":true,"raised":true,"all":3100,"restart":false,"why":""' "the script hears 3,100"; see a '3978 entries, the start went well' "the good start is logged"; kept a 'on=1 trying=0 crashed=0 why=0' "and kept"
      run a darner 'w-'; see a '"on":false,"raised":false,"all":2350,"restart":false' "switched off: 2,350 at once"; run a darner ''; see a "$off" "and the next start changes nothing"; }
b() { run b darner '+'; run b darner 'wm'; see b '3100 of 3300 markers in use, at most 3100, 3130 of 3978 entries' "the use is logged"; kept b 'on=1 trying=0 crashed=0' "closed hard with many markers: no crash"
      run b darner 'wmc'; kept b 'on=1 trying=0 crashed=1' "a crash with many markers is noted"
      run b darner ''; see b "$off" "the next start switches it off"; see b '"on":false,"raised":false,"all":2350,"restart":false,"why":"crash","news":true' "and says why, as news"
      run b darner ''; see b '"why":"crash","news":false' "news only once"
      run b darner '+'; run b darner 'w'; see b "$up" "it can be switched on again"; }
c() { run c darner '+'; run c darner 'x'; kept c 'trying=1' "gone before the game is up"; run c darner ''; see c "$off" "then it is switched off"; see c '"why":"start","news":true' "and says why"
      run c darner '+'; run c darner 'wms'; kept c 'crashed=1' "a crash because the stack is full is noted"; run c darner ''; see c '"why":"crash","news":true' "and switches it off"; }
d() { run d darner '+'; run d darner 'wmh'; kept d 'on=1 trying=0 crashed=0' "a fault that somebody deals with is no crash"; sed -n 's/^fault/   it took/p' "$t/d.log"
      run d darner 'wmfc'; kept d 'crashed=0' "a crash with few markers has nothing to do with it"; run d darner ''; see d "$up" "so the limit stays raised"; }
e() { run e darner '+'; run e darner 'o'; see e 'bytes e8' "other code: nothing is changed"; see e '"on":true,"raised":false,"all":2350,"restart":false,"why":"other"' "and says so"; kept e 'on=1 trying=0' "the switch stays on"
      run e darner 'l'; see e "$off" "too late: nothing is changed"; see e '"why":"late"' "and says so"; run e darner 'v'; see e "$off" "another build of the game: nothing is changed"
      run e darner 'n'; see e '"on":true,"raised":false,"all":2350,"restart":false,"why":"early"' "no early call: says so"; }
for part in a b c d e; do ($part > "$t/$part.out"; exit $failed) & done; for j in $(jobs -p); do wait $j || failed=1; done
cat "$t"/?.out; echo "$(cat "$t"/?.out | grep -c ^FAIL) failed"; exit $failed
