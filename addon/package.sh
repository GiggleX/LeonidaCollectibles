#!/bin/sh
# After build.sh: makes out/Optional-Mouse-Addon-<version>.zip. The name must not start like the mod's own zip: update.bat finds that one by its name
set -e
here=$(cd "$(dirname "$0")" && pwd)
version=$(sed -n 's/.*kVersion = "\(.*\)".*/\1/p' "$here/src/logic.hpp")
t=$(mktemp -d)
cp -r "$here/package" "$t/Optional-Mouse-Addon"
cp "$here/out/leonida_collectibles_addon.asi" "$t/Optional-Mouse-Addon/files/"
rm -f "$here/out/Optional-Mouse-Addon-$version.zip"
(cd "$t" && zip -qrX "$here/out/Optional-Mouse-Addon-$version.zip" Optional-Mouse-Addon)
rm -r "$t"
