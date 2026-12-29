#!/bin/bash
# Usage: tests/layer_run.sh <VISE 1.1.0 source> <Luau source> <the mod's scripts folder> <completionist_layer.luau>
# Needs mingw-w64, wine64, xvfb, imagemagick. The pictures are in $T.
here=$(cd "$(dirname "$0")/.." && pwd); export t=${T:-$(mktemp -d)} L=$2; mkdir -p "$t"/plugins "$t"/scripts/test "$t"/scripts/lib "$t"/o
if [ ! -f "$t/vise_core.dll" ]; then
[ -n "$(ls "$t/o")" ] || ls "$L"/{VM,Compiler,Ast,Common,Bytecode}/src/*.cpp 2>/dev/null | xargs -P8 -I{} sh -c 'x86_64-w64-mingw32-g++ -std=c++20 -O1 -c -I$L/VM/include -I$L/VM/src -I$L/Compiler/include -I$L/Ast/include -I$L/Common/include -I$L/Bytecode/include {} -o $t/o/$(echo {} | md5sum | cut -c1-12).o' || exit 1
x86_64-w64-mingw32-g++ -std=c++20 -O1 -shared -static -D_WIN32_WINNT=0x0A00 -DVISE_CORE_BUILD -I"$1/core/include" -I"$1/sdk/include" -I"$L/VM/include" -I"$L/Compiler/include" -I"$L/Common/include" "$here/tests/layer_core.cpp" "$1/core/src/external_hud.cpp" "$t"/o/*.o -o "$t/vise_core.dll" || exit 1
fi
x86_64-w64-mingw32-g++ -std=c++20 -O1 -static -I"$1/sdk/include" -I"$1/core/include" "$here/tests/layer_test.cpp" -o "$t/layer_test.exe" -luser32 -lgdi32 || exit 1
cp "$here/out/leonida_collectibles_addon.asi" "$t/plugins/"; cp "$3/lib/completionist_art.png" "$t/scripts/lib/"
convert -size 400x320 gradient:orange-purple -fill white -draw 'circle 200,160 200,60' "$t/scripts/test/photo one.jpg"
convert -size 200x200 xc:none -fill '#3080ffc0' -draw 'circle 100,100 100,5' "$t/scripts/test/sign.png"
convert -size 40x40 xc:red "$t/secret.png"
{ echo 'local layer = (function()'; cat "$4"; echo 'end)()'; cat "$here/tests/layer_test.luau"; } > "$t/scripts/layer_test.luau"
Xvfb :21 -screen 0 1280x720x24 >/dev/null 2>&1 & x=$!; trap "kill $x" EXIT; sleep 1
run() { env -i HOME="$HOME" PATH="$PATH" DISPLAY=:21 WINEPREFIX="${WINEPREFIX:-$HOME/.wine-addon-test}" WINEDEBUG=-all timeout 100 "${WINE:-/usr/lib/wine/wine64}" "$t/layer_test.exe" "Z:$t/plugins/leonida_collectibles_addon.asi" "$@"; }
run "Z:$t/vise_core.dll" "Z:$t/scripts/layer_test.luau" > "$t/log" 2>&1 & j=$!
seen=0; while kill -0 $j 2>/dev/null; do m=$(grep -c MARK "$t/log"); if [ "$m" -gt "$seen" ]; then n=$(grep MARK "$t/log" | tail -1 | cut -d' ' -f2 | tr -d '\r'); sleep .8; DISPLAY=:21 import -window root "$t/$n.png"; seen=$m; fi; sleep .1; done
cat "$t/log"; echo "== a VISE without the drawings"; run - x 2>&1; echo "== another game version"; run "Z:$t/vise_core.dll" "Z:$t/scripts/layer_test.luau" 1.0.3.0 2>&1
