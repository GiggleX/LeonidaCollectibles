#!/bin/sh
# Builds out/leonida_collectibles_addon.asi. Usage: ./build.sh <folder with the VISE 1.1.0 source>
# Needs g++-mingw-w64-x86-64-posix (Debian, Ubuntu or WSL).
set -e
here=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$here/out"
cd "$here/src"
x86_64-w64-mingw32-windres version.rc -o ../out/version.o
x86_64-w64-mingw32-g++ -std=c++20 -O2 -Wall -Wextra -Wpedantic -Wno-cast-function-type -Wno-unknown-pragmas \
  -DWIN32_LEAN_AND_MEAN -DNOMINMAX -D_WIN32_WINNT=0x0A00 -fno-exceptions -fno-rtti \
  -shared -static -s -Wl,--no-insert-timestamp -I"$1/sdk/include" -I"$1/core/include" main.cpp ../out/version.o \
  -o ../out/leonida_collectibles_addon.asi -luser32 -lgdi32 -lole32 -luuid -lwinhttp
rm ../out/version.o
