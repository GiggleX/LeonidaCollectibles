"""Makes scripts/lib/leonidacollectibles_icons.luau and addon/src/plate.hpp from a design file with every icon, normal and merged.
usage: build_map_icons.py <map_icons.luau> [--add]     --add: the design file only has new icons, those in the mod stay as they are
In the design file the plate, its outline and its tip are in every merged picture. Here they are kept once, in the add-on, and only the ink per icon."""
import re, sys
from pathlib import Path
root = Path(__file__).resolve().parent.parent
AB = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+-'
NORMAL, MERGED = (5, 7, 54, 50), (21, 21, 63, 55)   # left, top, width, height of what has ink: of 64 x 64, of 104 x 104
CUT, SIDE = 13, 78                                  # the plate in the merged picture
icons = {m[1]: (m[2], m[3]) for m in re.finditer(r'(\w+) = \{\s*normal = "([^"]*)",\s*merged = "([^"]*)"', Path(sys.argv[1]).read_text(encoding='utf-8'))}
ADD, NOT_USED = '--add' in sys.argv, {'parachute'}   # one subcategory, one icon: parachutes are with the body armor
icons = {k: v for k, v in icons.items() if k not in NOT_USED}
assert len(icons) == (25 if ADD else 58), len(icons)

def boxed(ink, side, box, name):
    x, y, w, h = box
    assert not any(v and not (x <= i % side < x + w and y <= i // side < y + h) for i, v in enumerate(ink)), f'{name}: ink outside the box'
    cut = [ink[side * r + c] for r in range(y, y + h) for c in range(x, x + w)]
    return ''.join(AB[a * 16 + b * 4 + c] for a, b, c in zip(*[iter(cut)] * 3))

plate, out = None, {}
for name, (a, b) in icons.items():
    small = [AB.index(c) >> s & 3 for c in a for s in (4, 2, 0)]
    assert not any(small[4096:])
    large = [AB.index(c) for c in b]
    here = [v & ~3 for v in large]
    assert plate in (None, here), f'{name}: another plate'
    assert all(v >= 60 for v in large if v & 3), f'{name}: ink beside the plate'
    plate = here
    out[name] = boxed(small[:4096], 64, NORMAL, name) + boxed([v & 3 for v in large], 104, MERGED, name)
assert all(CUT <= i % 104 < CUT + SIDE and CUT <= i // 104 < CUT + SIDE for i, v in enumerate(plate) if v)
lib = root / 'scripts/lib/leonidacollectibles_icons.luau'
if ADD: out = {**dict(re.findall(r'(?m)^    (\w+) = "([^"]+)",$', lib.read_text(encoding='utf-8'))), **out}
lib.write_text('''-- The map icons, one per list, our own drawings. Made by tools/build_map_icons.py.
-- Shapes without colours: the mod paints them in the list's colour. Each character is three pixels, 2 bits each (how much ink), row after row.
-- The first 900: the icon, the 54 x 50 pixels from (5, 7) of 64 x 64. The rest: the one with a plus for a marker that stands for several places,
-- the 63 x 55 pixels from (21, 21) of 104 x 104; the plate around it is in the add-on (addon/src/plate.hpp).
return {
''' + ''.join(f'    {k} = "{v}",\n' for k, v in sorted(out.items())) + '}\n', encoding='utf-8', newline='\n')
rows = [''.join(AB[plate[104 * r + c]] for c in range(CUT, CUT + SIDE)) for r in range(CUT, CUT + SIDE)]
(root / 'addon/src/plate.hpp').write_text('''// Made by tools/build_map_icons.py: the plate of the pictures for several places, with its outline and its tip, 78 x 78. A letter for each pixel:
// value / 4 % 4 = opacity, value / 16 = plate (0: the black outline).
#pragma once
#include <string_view>

namespace addon::pictures {
inline constexpr std::string_view kPlate =
''' + '\n'.join(f'    "{r}"' for r in rows) + ';\n}\n', encoding='utf-8', newline='\n')
print(len(out), 'icons,', lib.stat().st_size, 'bytes')
