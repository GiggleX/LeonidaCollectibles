"""Memory steps 2 to 6: entries as columns (leonidacollectibles_rows), no table of all entries, small tables for the markers. memory.patch has the changes to the files that build_mod.py writes:
a place that is not there any more stops the build."""
import re
from pathlib import Path
def apply(out):
    text = Path(__file__).with_name('memory.patch').read_text(encoding='utf-8'); files = {}
    # the places come in order: each is looked for after the one before
    for part in re.split(r'(?m)^(?=--- a/)', text):
        if not part: continue
        name = re.search(r'(?m)^\+\+\+ b/scripts/(\S+)', part)[1]; x = files.get(name) or (out / name).read_text(encoding='utf-8')
        at = 0
        for hunk in re.split(r'(?m)^@@.*\n', part)[1:]:
            rows = [l for l in hunk.split('\n') if l[:1] in (' ', '-', '+')]
            a = ''.join(l[1:] + '\n' for l in rows if l[0] != '+'); b = ''.join(l[1:] + '\n' for l in rows if l[0] != '-')
            i = x.find(a, at); assert i >= 0, (name, a[:300]); x = x[:i] + b + x[i + len(a):]; at = i + len(b)
        files[name] = x
    # What goes through thousands of entries in one tick or compares hundreds: a field of an entry costs a call, so straight from the columns.
    BY = "function(a: Spot, b: Spot)\n%s\tlocal p, q = a.dist, b.dist\n%s\treturn if p == q then %s else p < q\n%send)"
    def each(name, old, new, n=1):
        assert files[name].count(old) == n, (files[name].count(old), old); files[name] = files[name].replace(old, new)
    menu, main = 'lib/leonidacollectibles_menu.luau', next(k for k in files if k.endswith('leonidacollectibles.luau'))
    each(menu, 'table.sort(list, ' + BY % ('\t\t', '\t\t', 'a.name < b.name', '\t\t'), 'parts.rows.sort(list, true)')
    each(menu, 'math.min(s.dist // 100, 400)', 'math.min(parts.rows.dist(s) // 100, 400)', 2)
    each(main, 'table.sort(left, ' + BY % ('\t', '\t', '((a :: any)[1] or a.id) < ((b :: any)[1] or b.id)', '\t'), 'parts.rows.sort(left)', 3)
    each(main, 'local function distance(s: Spot, exact: boolean?): number\n', """local function distance(s: Spot, exact: boolean?): number
	local n: any = (s :: any)[2]
	n = if type(n) == "number" then parts.rows.far(n, share.px, share.py, not exact and set.hint > 0) else nil
	if n ~= nil then
		return n
	end
""")
    for name, x in files.items(): (out / name).write_text(x, encoding='utf-8', newline='\n')
