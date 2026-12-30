"""For build_mod.py: "List all on map" in the first column: every list of a category that can be shown goes on the map, or all of them off."""
def menu(x, once):
    return once(x, "        shown = function(id: string): boolean\n            return shade_index(\"list-\" .. id) ~= nil\n        end,\n".replace("        shown", "\t\tshown").replace("            return", "\t\t\treturn").replace("        end", "\t\tend"), """\t\tshown = function(id: string): boolean
\t\t\treturn shade_index("list-" .. id) ~= nil
\t\tend,
\t\tmap_all = function(page: any) -- one off: all go on. None off: all go off. One list a tick, in the order of the page.
\t\t\tlocal off = {}
\t\t\tlocal cats = parts.mappable(page)
\t\t\tfor _, cat in ipairs(cats) do
\t\t\t\tif not parts.due[cat.id] and shade_index("list-" .. cat.id) == nil then
\t\t\t\t\ttable.insert(off, cat)
\t\t\t\tend
\t\t\tend
\t\t\tif #off == 0 then
\t\t\t\tfor _, cat in ipairs(cats) do
\t\t\t\t\tparts.due[cat.id] = nil
\t\t\t\t\tunshade("list-" .. cat.id)
\t\t\t\t\tremember(cat.id)
\t\t\t\tend
\t\t\t\tlog(page.name .. ": " .. #cats .. " lists off the map")
\t\t\t\treturn
\t\t\tend
\t\t\tunshade(ALL)
\t\t\tlog(page.name .. ": " .. #off .. " more lists on the map, of " .. #cats)
\t\t\tfor _, cat in ipairs(off) do
\t\t\t\tparts.due[cat.id] = true
\t\t\t\ttable.insert(parts.jobs, function()
\t\t\t\t\tif parts.due[cat.id] then
\t\t\t\t\t\tparts.due[cat.id] = nil
\t\t\t\t\t\tif shade_index("list-" .. cat.id) == nil then
\t\t\t\t\t\t\tshade_list(cat, 1)
\t\t\t\t\t\tend
\t\t\t\t\t\tremember(cat.id)
\t\t\t\t\tend
\t\t\t\tend)
\t\t\tend
\t\tend,
\t\tmapped = function(id: string): boolean? -- is this list on the map? nil: it can't be
\t\t\tlocal cat = by_id[id]
\t\t\tif cat == nil or not can_map(cat) then
\t\t\t\treturn nil
\t\t\tend
\t\t\treturn shade_index("list-" .. id) ~= nil
\t\tend,
\t\tpage_mapped = function(page: any): any -- the same for a category: true: all that have something left, "some", false: none. nil: no list there can be
\t\t\tlocal can, on, off = false, false, false
\t\t\tlocal there: { [any]: boolean } = {} -- each list only once through those on the map
\t\t\tfor _, s in ipairs(shades) do
\t\t\t\tif s.key == "list-" .. s.cat.id then
\t\t\t\t\tthere[s.cat] = true
\t\t\t\tend
\t\t\tend
\t\t\tfor _, l in ipairs(page.lines) do
\t\t\t\tlocal cat = by_id[l.cat or ""]
\t\t\t\tif cat ~= nil and can_map(cat) then
\t\t\t\t\tcan = true
\t\t\t\t\tif there[cat] then
\t\t\t\t\t\ton = true
\t\t\t\t\telseif cat.found < #cat.spots then
\t\t\t\t\t\toff = true
\t\t\t\t\tend
\t\t\t\tend
\t\t\tend
\t\t\tif not can then
\t\t\t\treturn nil
\t\t\tend
\t\t\treturn if not on then false elseif off then "some" else true
\t\tend,
\t\tall_mapped = function(page: any): boolean? -- nil: no list there that can be shown
\t\t\tlocal cats = parts.mappable(page)
\t\t\tfor _, cat in ipairs(cats) do
\t\t\t\tif not parts.due[cat.id] and shade_index("list-" .. cat.id) == nil then
\t\t\t\t\treturn false
\t\t\t\tend
\t\t\tend
\t\t\treturn if #cats > 0 then true else nil
\t\tend,
""").replace("-- The wide menu (leonidacollectibles_wide): what it needs from here.", """-- The lists of a page that can go on the map now: those with a place still to find.
parts.due = {} :: { [string]: boolean } -- they go on the map in one of the next ticks
function parts.mappable(page: any): { any }
\tlocal out, seen = {}, {}
\tfor _, l in ipairs(page.lines) do
\t\tlocal cat = by_id[l.cat or ""]
\t\tif cat ~= nil and not seen[cat.id] and can_map(cat) then
\t\t\tseen[cat.id] = true
\t\t\tfor _, s in ipairs(if cat.found < #cat.spots then cat.spots else {}) do
\t\t\t\tif not found[(s :: any)[1] or s.id] and not s.nowhere then -- this way round: only the first one asked is quick
\t\t\t\t\ttable.insert(out, cat)
\t\t\t\t\tbreak
\t\t\t\tend
\t\t\tend
\t\tend
\tend
\treturn out
end
-- The wide menu (leonidacollectibles_wide): what it needs from here.""", 1)
