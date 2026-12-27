"""Writes scripts/lib/completionist_linked.luau from tools/linked.tsv: codes and names, and the spots that are one and the same thing. usage: build_linked.py"""
import collections, json, re
from pathlib import Path
here = Path(__file__).resolve().parent; lib = here.parent / 'scripts/lib'
rows = [l.split('\t') for l in (here / 'linked.tsv').read_text(encoding='utf-8').splitlines() if l and l[0] != '#']
known = set(re.findall(r'^\{ "((?:watch|playlist)-[^"]+)"', (lib / 'completionist_activities.luau').read_text(encoding='utf-8'), re.M))
assert {r[0] for r in rows} == known and len(rows) == len(known), {r[0] for r in rows} ^ known
same = collections.defaultdict(list)
for spot, code, name, _ in rows: same['vault' if name.startswith('The Vault Radio') else int(code, 16)].append(spot)   # any one of the Vault's three posters is enough
assert len([1 for r in {(r[1], r[0][:5]) for r in rows} if r[1] == 'watch']) == 34
notes = {'The Sniper': 'Scan all 4 posters of this playlist.', 'The Vault R': 'Scan any 1 of the 3 posters in The Vault nightclub.'}
q = lambda s: json.dumps(s, ensure_ascii=False)
out = ['--!nonstrict', '-- Spots that are one and the same thing: the same watch at several places, or posters of which one is enough. Made by tools/build_linked.py.',
    '-- One found, all found; counted once. Names of the watches: game text, from Save Garage by NotHGM (GPL-3.0); playlists: Open GTA 6 Map (CC BY 4.0).', 'local linked = {', '    codes = {']
out += [f'        [{q(s)}] = {code},' for s, code, _, _ in rows] + ['    },', '    names = {'] + [f'        [{q(s)}] = {q(n)},' for s, _, n, _ in rows] + ['    },', '    notes = {']
out += [f'        [{q(s)}] = {q(t)},' for s, _, n, _ in rows for k, t in notes.items() if n.startswith(k)] + ['    },', '    groups = {']
out += ['        { ' + ', '.join(q(s) for s in g) + ' },' for g in [*same.values(), ['vault-6f955edd', 'vault-1566072a']] if len(g) > 1] + ['    },', '    -- One thing in several parts: found once every part is.', '    whole = {', '        { ' + ', '.join(q(r[0]) for r in rows if r[2].startswith('The Sniper')) + ' },', '    },', '}', '''
local of, extra, parts = {}, {}, {}
linked.special = {} -- the ones linked.counts has to be asked about; the others count once they are found
for k, groups in ipairs({ linked.groups, linked.whole }) do
    for _, g in ipairs(groups) do
        for i, id in ipairs(g) do
            of[id] = g
            extra[id] = i > 1 or nil
            parts[id] = k == 2 or nil
            linked.special[id] = extra[id] or parts[id]
        end
    end
end

-- Not the first of its group: it is on the map, but it counts for nothing.
function linked.extra(id)
    return extra[id] == true
end

-- The spots that are found with this one, or nil.
function linked.group(id)
    return not parts[id] and of[id] or nil
end

-- All places of an entry: the same thing at several, or the parts of one. Or nil.
function linked.places(id)
    return of[id]
end

-- The name without its place or part.
function linked.title(name)
    return (string.gsub(name, " %(poster %d of %d%)$", ""))
end

-- Is the thing this spot belongs to found?
function linked.got(id, found)
    local g = of[id]
    return linked.counts(g ~= nil and g[1] or id, found)
end

-- Does this spot count as found? Of a thing in parts only the first one counts, and only with all the others.
function linked.counts(id, found)
    if extra[id] or not found[id] then
        return false
    elseif parts[id] then
        for _, other in ipairs(of[id]) do
            if not found[other] then
                return false
            end
        end
    end
    return true
end

-- One of a group is found: the others are too.
function linked.spread(found)
    for _, g in ipairs(linked.groups) do
        local any = false
        for _, id in ipairs(g) do
            any = any or found[id] == true
        end
        if any then
            for _, id in ipairs(g) do
                found[id] = true
            end
        end
    end
end

-- A list to look through shows a group once: at its closest place. Changes the list.
function linked.once(list)
    local best = {}
    for _, s in ipairs(list) do
        local g = of[s.id]
        if g ~= nil and (best[g] == nil or s.dist < best[g].dist) then -- with a filter on, only what passed it is here
            best[g] = s
        end
    end
    for i = #list, 1, -1 do
        local g = of[list[i].id]
        if g ~= nil and best[g] ~= list[i] then
            table.remove(list, i)
        end
    end
end

return linked''']
(lib / 'completionist_linked.luau').write_text('\n'.join(out) + '\n', encoding='utf-8', newline='\n')
print(len(rows), 'spots,', [len(g) for g in same.values() if len(g) > 1], 'in groups')
