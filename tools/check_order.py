"""How far the order of the game's lists can be trusted, tried on vehicles whose names are known anyway. Only reads.
usage: check_order.py <CompletionistVI/scripts/lib>
build_added.py lets the order decide between look-alikes. Here the same rule gets 2, 3 or 4 codes of one list whose names CompletionistVI
already knows, with the names taken away, and has to put them back. Nothing else goes in: not the codes this mod adds, and no other list."""
import itertools, random, re, sys
from pathlib import Path
HERE = Path(__file__).resolve().parent
part = (Path(sys.argv[1]) / 'leonidacollectibles_lists.luau').read_text(encoding='utf-8').split('id = "standout"')[1].split('\n{ id = ')[0]
known = {int(k, 16): m[1].replace('\\"', '"').lower() for m in re.finditer(r'^\{ "[^"]+",.*?"((?:[^"\\]|\\.)*)"[^\n]*keys = \{([^}]*)\}', part, re.M) for k in re.findall('0x[0-9a-f]+', m[2])}
order = [[int(c, 16) for c in l.split('\t')[1].split()] for l in (HERE / 'standout_order.tsv').read_text(encoding='utf-8').splitlines() if l[0] != '#']
def chain(g, hidden):
    best = []
    for o, c in enumerate(g):
        if c in known and c not in hidden: best.append(max((b for b in best if b[-1][1] <= known[c]), key=len, default=[]) + [(o, known[c])])
    return max(best, key=len, default=[])
def rule(g, codes):
    """The rule of build_added.py: at most one pair out of order, and the next best answer at least three worse."""
    fixed, at, tries = chain(g, codes), {c: o for o, c in enumerate(g)}, []
    for t in itertools.permutations([known[c] for c in codes]):
        mine = sorted((at[c], n) for c, n in zip(codes, t))
        tries.append((sum((o < i) != (a < b) for i, b in mine for o, a in fixed) + sum(a > b for (_, a), (_, b) in itertools.combinations(mine, 2)), t))
    tries.sort(); return tries[0][1] if tries[0][0] <= 1 and tries[1][0] - tries[0][0] >= 3 else None
random.seed(1); total = sum(c in known for g in order for c in g); out = sum(sum(c in known for c in g) - len(chain(g, ())) for g in order)
print(f'{len(order)} lists, {total} known names in them, {out} of these out of alphabetical order')
for n in (2, 3, 4):
    tried = said = right = 0
    for g in order:
        all_ = list(itertools.combinations([c for c in g if c in known], n))
        for codes in all_ if len(all_) <= 400 else random.sample(all_, 400):
            if len({known[c] for c in codes}) < n: continue
            tried += 1; a = rule(g, codes)
            if a: said += 1; right += list(a) == [known[c] for c in codes]
    print(f'{n} names taken away: {tried} tries, the rule gave an answer in {said}, right in {right} ({100 * right / max(1, said):.1f}%)')
