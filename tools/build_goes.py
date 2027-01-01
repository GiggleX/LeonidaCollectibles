"""Which entry is meant by each weapon, vehicle and watch a gang operation needs -> scripts/lib/leonidacollectibles_goes.luau. usage: build_goes.py
The names in leonidacollectibles_needs are the game's, those of the lists are not always the same: an entry is meant when it shares the words that tell it apart
and is close to the gang operation, or is the only one in its list with these words."""
import math, re
from pathlib import Path
lib = Path(__file__).resolve().parent.parent / 'scripts/lib'
lists = {}
for f in ('data', 'extra', 'activities', 'more', 'lists', 'added', 'finds', 'finds2', 'finds3'):
    cur = None
    for line in (lib / f'leonidacollectibles_{f}.luau').read_text(encoding='utf-8').splitlines():
        h = re.search(r'\{ id = "(\w+)", name = "', line)
        if h: cur = h[1]
        m = re.match(r'\s*\{ "([^"]+)", (?:(-?[\d.]+), (-?[\d.]+), (?:-?[\d.]+, )?)?"((?:[^"\\]|\\.)*)"', line)
        h = re.match(r'\s*\[?"?(\w+)"?\]? = \{$', line) if f == 'added' else None
        if h: cur = h[1]
        if m: lists.setdefault(cur, {})[m[1]] = (float(m[2] or 1e6), float(m[3] or 1e6), m[4])
needs = dict(re.findall(r'\\n(g-\S+) ((?:[^\\"])*)', (lib / 'leonidacollectibles_needs.luau').read_text(encoding='utf-8')))
KIND = dict(w='variant', v='standout', t='watch'); NEAR = 120
words = lambda t: set(re.findall(r"[a-z0-9$]+", t.lower().replace("'", '').replace('.', ''))) - {'the', 'of'}
count = {k: {} for k in KIND}
for k, c in KIND.items():
    for p in lists[c].values():
        for w in words(p[2]): count[k][w] = count[k].get(w, 0) + 1
out, left = {}, []
for spot, text in needs.items():
    at = lists['gang'][spot]
    for one in text.split('|'):
        if one[:1] not in KIND: continue
        k, name = one[0], one[2:].strip()
        best = []
        for i, p in lists[KIND[k]].items():
            same = words(name) & words(p[2])
            best.append((sum(1 / count[k][w] for w in same), len(same), -math.dist(at[:2], p[:2]), i, p[2]))
        best.sort(reverse=True)
        close = [b for b in best if -b[2] <= NEAR and b[1] > 0] if k == 't' else best[:1]
        b, far = close[0] if close else None, None
        print(f'{spot:16} {k} {name:40} ->', f'{b[3]:45} {b[4]:45} {-b[2]:6.0f} m  {b[1]} of {len(words(name))}' if b else '---', '   next:', f'{best[1][4]} {best[1][0]:.2f}<{best[0][0]:.2f}')
        if b is not None and (b[1] >= 2 or -b[2] <= NEAR): out.setdefault(spot, {})[k] = b[3]
        else: left.append((spot, name))
text = ''.join(f'    ["{s}"] = {{ ' + ', '.join(f'{k} = "{i}"' for k, i in v.items()) + ' },\n' for s, v in out.items())
(lib / 'leonidacollectibles_goes.luau').write_text('-- The entries of the weapon, the vehicle and the watch a gang operation needs: w, v, t as in leonidacollectibles_needs. Made by tools/build_goes.py.\nreturn {\n' + text + '}\n', encoding='utf-8', newline='\n')
print(len(out), 'places with', sum(map(len, out.values())), 'entries; none for:', left)
