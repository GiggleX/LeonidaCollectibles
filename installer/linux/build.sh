#!/usr/bin/env bash
# Builds installer/linux/extract, the program install-linux.sh uses to read the player's game. Needs g++ 13 or newer and python3.
set -euo pipefail
here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
tmp=$(mktemp -d); trap 'rm -rf -- "$tmp"' EXIT
python3 "$here/make_tables.py" "$here/../pictures.cs" "$tmp/tables.hpp"
# Static, so that it runs on every x86-64 distribution. No build id and no paths, so that the same tools give the same file.
g++ -std=c++20 -O2 -Wall -static -s -Wl,--build-id=none -ffile-prefix-map="$here"=. -I"$tmp" "$here/extract.cpp" -o "$here/extract"
