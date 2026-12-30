#!/bin/sh
# Usage: tests/markers_run.sh <folder with the VISE source> <file with "list x y" lines>. Needs g++, g++-mingw-w64-x86-64-posix and wine64.
set -e
here=$(cd "$(dirname "$0")/.." && pwd); t=$(mktemp -d)
g++ -std=c++20 -O2 -Wall -Wextra "$here/tests/grouping_test.cpp" -o "$t/g" && "$t/g" "$2"
"$here/build.sh" "$1"
x86_64-w64-mingw32-g++ -std=c++20 -O1 -DNOMINMAX -static -I"$1/sdk/include" "$here/tests/markers_test.cpp" -o "$t/t.exe"
env -i HOME="$HOME" PATH="$PATH" WINEPREFIX="${WINEPREFIX:-$HOME/.wine-addon-test}" WINEDEBUG=-all timeout 200 "${WINE:-/usr/lib/wine/wine64}" "$t/t.exe" "Z:$here/out/leonida_collectibles_addon.asi" "Z:$2"
