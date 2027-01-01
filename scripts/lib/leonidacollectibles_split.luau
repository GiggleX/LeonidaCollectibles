--!nonstrict
-- Grouping the markers of the open map by zoom. Scripts stand still then, so the mod's add-on does it: it knows every entry on the map, and
-- gives our supply of markers to those in view. This is the script's half: it hands the entries over in blocks, tells which of them show, and
-- reads from the add-on's table which entry a marker shows. Events and table: PROTOCOL.md of the add-on, "Markers of the open map".
local CROWD: any = require("leonidacollectibles_crowd")
local split: any = { failed = nil, broken = false, wants = {}, total = 0, groups = nil } -- failed: why it rests now; broken: until the next start;
-- wants: { style, entries } of each look on the map; total: entries on the map; groups: { cat, n }
local host: any = nil
local NAME, IN_BLOCK = "leonida_collectibles:", 8192
local AREA = 0xDE4F6F5C -- the game's own look, for a subcategory without an icon
local SORTED, SENT, LOOKED = 800, 200, 1200 -- in a tick: entries sorted, handed over, looked at whether they show
local EVERY, PATIENCE = 0.25, 10 -- seconds between two sets while more blocks come, and until the add-on must have answered

-- A block is what the add-on knows as one: the entries of one category in one subcategory. { no, s, cat, idx (which entries of s, nil: all), n, shown = { to collect, collected }, dirty, k }
-- A slot is a subcategory on the map: { cur, next, seen }. Its blocks stay until those that replace them are all there.
local on = false
local slots: { [string]: any } = {}
local blocks: { [number]: any } = {} -- by number, until no set of the add-on has them any more
local last_no, number, heard = 0, 0, 0 -- the last block's number; the last set that was sent; and the last one the add-on works with
local at_table: number? = nil -- where its table is
local kind_now: any, how_now, room_now = {}, "", 0 -- of the last set
local want, since, waited, restyle = false, 0, 0, false -- a new set is needed; seconds since the last one; for its answer, or for an icon; looks are made anew
local kinds: { [string]: number }, kinds_n = {}, 0
local pictured: { [number]: boolean } = {} -- by style, and by face * -1: the add-on has the pictures
local state: any = nil -- what the add-on said
local goal_at, extra_d = "", ""

function split.use(h: any)
    host = h
    host.events.on(NAME .. "pins_state", function(p)
        state = p
    end)
end
-- Can it work now?
function split.can(): boolean
    return split.failed == nil and host ~= nil and host.wanted()
end
function split.on(): boolean
    return on
end
function split.start()
    on, since, waited, want = true, EVERY, 0, true
    host.events.emit(NAME .. "pins_off", {}) -- whatever it still has of a script before this one
    CROWD.forgot()
end
function split.off()
    if on then
        host.events.emit(NAME .. "pins_off", {})
        host.log("grouping markers: off")
    end
    on, want, restyle, state, heard, goal_at, extra_d = false, false, false, nil, number, "", ""
    split.wants, split.total, split.groups = {}, 0, nil
    table.clear(slots)
    table.clear(blocks)
    table.clear(pictured)
    CROWD.forgot()
    host.say(" ")
end
-- Something went wrong: it begins anew after a moment, and only when that happens again and again it stays off.
local tries, rest, calm = 0, 0, 0
local last: any, other: any = nil, nil -- the marker that was asked for last (split.at), and the one before: with the destination on top of a marker, both are asked for on every frame
local function fail(why: string)
    split.off()
    tries += 1
    calm = 0
    split.failed, split.broken, rest = why, tries > 3, 10
    host.log("grouping markers: " .. (if split.broken then "stopped until the next start: " else "stopped, and tried again soon: ") .. why)
    if split.broken then
        host.told()
    end
end
function split.rest(dt: number)
    if split.failed ~= nil and not split.broken then
        rest -= dt
        if rest <= 0 then
            split.failed = nil
        end
    end
end
-- Markers were gone when the map opened, as after loading a save: they are looked for, and it goes on.
local GONE = { ["a marker is gone or its place has a new one"] = true, ["a marker is not the script's any more"] = true, ["a marker is not a point"] = true }
local fails = 0

-- The blocks ------------------------------------------------------------------------------------
local function new_no(): number?
    for _ = 1, 127 do
        last_no = last_no % 127 + 1
        if blocks[last_no] == nil then
            return last_no
        end
    end
    return nil
end
local function free_no(): number
    local n = 127
    for _ in pairs(blocks) do
        n -= 1
    end
    return n
end
local function drop(piece: any) -- after the next set, which goes without them
    for _, b in ipairs(if piece ~= nil then piece.blocks else {}) do
        b.over = number + 1
    end
end
-- The subcategories on the map now.
function split.sync(shades: { any })
    for _, slot in pairs(slots) do
        slot.seen = false
    end
    for _, s in ipairs(shades) do
        if s.all ~= nil and s.spots ~= nil then
            local slot = slots[s.key]
            if slot == nil then
                slot = {}
                slots[s.key] = slot
            end
            slot.seen = true
            local of = slot.next or slot.cur
            if of == nil or of.s ~= s or of.at ~= s.at then
                drop(slot.next)
                slot.next = { s = s, at = s.at, n = buffer.len(s.at) // 16, step = "sort", k = 0, blocks = {}, by = {} }
            end
        end
    end
    for key, slot in pairs(table.clone(slots)) do
        if not slot.seen then
            drop(slot.cur)
            drop(slot.next)
            slots[key] = nil
            want = true
        end
    end
end
-- This entry was collected, or not after all.
function split.touch(s: any)
    local slot = slots[s.key]
    for _, piece in ipairs({ slot and slot.cur or false, slot and slot.next or false } :: { any }) do
        if piece and piece.s == s then
            for _, b in ipairs(piece.blocks) do
                b.dirty, b.k = true, 0
            end
        end
    end
end
-- Which category each entry belongs to: "Everything for 100%" has many.
local function sort(piece: any, left: number): number
    local s, cat = piece.s, piece.s.cat
    local upto = math.min(piece.n, piece.k + left)
    for i = piece.k + 1, upto do
        local c = host.pins.list(s.spots[i]) -- groups with an icon of their own have blocks of their own: a block has one look
        local list = piece.by[c]
        if list == nil then
            list = { cat = s.spots[i].cat }
            piece.by[c] = list
            table.insert(piece.by, c)
        end
        table.insert(list, i)
    end
    left -= upto - piece.k
    piece.k = upto
    if upto >= piece.n then
        local need = 0
        for _, c in ipairs(piece.by) do
            need += math.ceil(#piece.by[c] / IN_BLOCK)
        end
        if need > free_no() then -- when all are made anew at once: it waits until the next set lets old ones go
            return left
        end
        for _, c in ipairs(piece.by) do
            local list = piece.by[c]
            for from = 1, #list, IN_BLOCK do
                local no = new_no()
                if no == nil then
                    host.log("grouping markers: too many subcategories at once")
                    break
                end
                local idx = if #piece.by == 1 and #list <= IN_BLOCK then nil elseif #list <= IN_BLOCK then list else table.move(list, from, math.min(from + IN_BLOCK - 1, #list), 1, {})
                local b = { no = no, s = s, cat = list.cat, icon = c, idx = idx, n = math.min(#list - from + 1, IN_BLOCK), shown = { 0, 0 }, dirty = true, k = 0 }
                blocks[no] = b
                table.insert(piece.blocks, b)
                host.events.emit(NAME .. "pins_block", { block = no, n = b.n })
            end
        end
        piece.by, piece.step, piece.k, piece.row = nil, "send", 0, 1
    end
    return left
end
local function hex(v: number): string
    return string.format("%08x", (string.unpack("<I4", string.pack("<f", v))))
end
local function send(piece: any, left: number): number -- where they are, 150 at a time
    while left > 0 do
        local b = piece.blocks[piece.row]
        if b == nil then
            piece.step = "state"
            break
        end
        local d, upto = {}, math.min(b.n, piece.k + 150)
        for j = piece.k + 1, upto do
            local x, y, z = host.where(b.s, if b.idx ~= nil then b.idx[j] else j)
            table.insert(d, hex(x) .. hex(y) .. hex(z))
        end
        if #d > 0 then
            host.events.emit(NAME .. "pins_places", { block = b.no, d = table.concat(d, " ") })
        end
        left -= #d + 10
        piece.k = upto
        if upto >= b.n then
            piece.row, piece.k = piece.row + 1, 0
        end
    end
    return left
end
local digits = buffer.create(1000)
-- Which entries of a block show: 0 not at all, 1 to collect, 2 collected.
local function look(b: any, left: number): number
    local s, found, all, idx = b.s, host.found, b.s.all, b.idx
    local hide = s.view == 1
    while b.dirty and left > 0 do
        if b.k == 0 then
            b.count = { 0, 0 }
        end
        local from, upto = b.k, math.min(b.n, b.k + 1000)
        local one, two = 0, 0
        for j = from + 1, upto do
            local i = if idx ~= nil then idx[j] else j
            local p = s.spots[i]
            local is = 49
            if found[p[1] or p.id] == true then
                buffer.writeu8(all, i - 1, 2)
                is = if hide then 48 else 50
                two += if hide then 0 else 1
            else
                buffer.writeu8(all, i - 1, 1)
                one += 1
            end
            buffer.writeu8(digits, j - from - 1, is)
        end
        host.events.emit(NAME .. "pins_shown", { block = b.no, from = from, d = buffer.readstring(digits, 0, upto - from) })
        b.count[1] += one
        b.count[2] += two
        left -= upto - from + 10
        b.k = upto
        if upto >= b.n then
            b.dirty, b.k, b.shown, want = false, 0, b.count, true
        end
    end
    return left
end
-- True: nothing is on its way to the add-on any more.
local function hand_over(shades: { any }, part: number): boolean
    local sorted, sent, looked, all = SORTED * part, SENT * part, LOOKED * part, true
    for _, s in ipairs(shades) do
        local slot = slots[s.key]
        local piece = slot and (slot.next or slot.cur) or nil
        if s.all ~= nil and piece ~= nil then
            if slot.next ~= nil and slot.cur ~= nil and slot.cur.s == s then -- its old places show until then
                for _, b in ipairs(slot.cur.blocks) do
                    if b.dirty and looked > 0 then
                        looked = look(b, looked)
                    end
                end
            end
            if piece.step == "sort" and sorted > 0 then
                sorted = sort(piece, sorted)
            end
            if piece.step == "send" and sent > 0 then
                sent = send(piece, sent)
            end
            if piece.step == "state" then
                local ready = true
                for _, b in ipairs(piece.blocks) do
                    if b.dirty and looked > 0 then
                        looked = look(b, looked)
                    end
                    ready = ready and not b.dirty
                end
                if ready and slot.next ~= nil then
                    for _, b in ipairs(piece.blocks) do
                        b.again = slot.cur ~= nil
                    end
                    drop(slot.cur)
                    slot.cur, slot.next, want = slot.next, nil, true
                    CROWD.look()
                end
                all = all and ready
            else
                all = false
            end
        end
        if sorted <= 0 and sent <= 0 and looked <= 0 then
            return false
        end
    end
    return all
end

-- A new set -------------------------------------------------------------------------------------
local function kind_no(name: string): number
    if kinds[name] == nil then
        kinds[name] = kinds_n
        kinds_n += 1
    end
    return kinds[name]
end
-- What a block looks like. Nil: its icon, or a marker with it, is not there yet.
local function style_for(b: any, found: boolean): number?
    if b.shown[if found then 2 else 1] == 0 then
        return 0
    elseif not host.pins.ready(b.icon, found) and waited < 5 then
        return nil
    end
    return host.pins.style(b.icon, found) or AREA
end
local needs: { any } = {} -- looks that need a marker before the next set
function split.needs(): { any }
    return needs
end
function split.holds(): boolean
    return restyle
end
-- Another room, or other subcategories that go together: a new set of the same entries. room: how many markers there may be.
function split.fits(room: number)
    if on and (host.merge().how ~= how_now or split.total > math.min(room, room_now) and (room < room_now or room > room_now + 150)) then
        want = true
    end
end
function split.restyle()
    restyle, want = true, true
end
local function commit(shades: { any }, room: number, whole: boolean)
    local go, wants, by, total, fresh = {}, {}, {}, 0, false
    needs = {}
    local lacks, holds = false, false
    for _, s in ipairs(shades) do
        local slot = slots[s.key]
        for _, b in ipairs(if slot ~= nil and slot.cur ~= nil then slot.cur.blocks else {}) do
            local styles, ok = {}, true
            for k = 1, 2 do
                local style = style_for(b, k == 2)
                if style == nil then
                    ok = false
                    break
                end
                styles[k] = style
                if style ~= 0 and not CROWD.has(style) then
                    table.insert(needs, { style, 1 })
                    ok = false
                end
            end
            if ok then
                table.insert(go, { b = b, styles = styles })
                fresh = fresh or b.set == nil
            else
                lacks = true
                holds = holds or b.set ~= nil or b.again -- it is on the map already, and must not leave it for that
            end
        end
    end
    if lacks and (holds or not fresh or since < EVERY) or not whole and (since < EVERY or not fresh) then
        return
    end
    local m = host.merge()
    local d = {}
    split.groups = {}
    for _, g in ipairs(go) do
        local b, id = g.b, g.b.cat.id
        local function face(k: number): number
            return if g.styles[k] ~= 0 and g.styles[k] ~= AREA then host.pins.face(b.icon, k == 2) else 0
        end
        table.insert(d, string.format("%x %x %x %x %x %x", b.no, kind_no(m.wider[id] or id) * 4096 + kind_no(m.kind[id] or id), g.styles[1], g.styles[2], face(1), face(2)))
        for k = 1, 2 do
            local style, n = g.styles[k], b.shown[k]
            if n > 0 then
                if by[style] == nil then
                    by[style] = { style, 0 }
                    table.insert(wants, by[style])
                end
                by[style][2] += n
                total += n
            end
        end
        table.insert(split.groups, { cat = b.cat, n = b.shown[1] + b.shown[2], b = b })
    end
    number += 1
    for _, g in ipairs(go) do
        g.b.set = g.b.set or number
    end
    split.wants, split.total, kind_now, how_now, room_now = wants, total, m.kind, m.how, room
    want, since, waited, restyle = lacks, 0, 0, false
    host.events.emit(NAME .. "pins_go", { set = number, room = room, apart = m.apart, calm = m.calm, d = table.concat(d, " ") })
    for no, b in pairs(table.clone(blocks)) do
        if b.over ~= nil and b.over <= number and not b.told then
            b.told, b.over = true, number
            host.events.emit(NAME .. "pins_block", { block = no, n = 0 })
        end
    end
end
-- The pictures for markers that stand for several entries, three a tick.
local function pictures()
    local three = 0
    for _, g in ipairs(split.groups or {}) do
        for k = 1, 2 do
            local style = if g.b.shown[k] > 0 then host.pins.style(g.b.icon, k == 2) else nil
            local face = if style ~= nil then host.pins.face(g.b.icon, k == 2) else 0
            local key = if face > 0 then -face else style
            if key ~= nil and pictured[key] == nil then
                pictured[key] = true
                local p = host.pins.merged(g.b.icon, k == 2)
                if p ~= nil then
                    host.events.emit(NAME .. "pins_picture", p)
                    three += 1
                    if three == 3 then
                        return
                    end
                end
            end
        end
    end
end
function split.old(styles: { [number]: boolean }) -- these are made anew
    for style in pairs(styles) do
        pictured[style] = nil
    end
    split.restyle()
end
-- Every tick while it works. room: how many markers there may be. part: how much of a tick's work it may do.
function split.step(dt: number, shades: { any }, room: number, part: number)
    host.say(" ") -- the map is closed: no name is needed
    split.frame(false)
    if state ~= nil then
        local p = state
        state = nil
        if p.on == false then
            local why = tostring(p.why or "the add-on stopped")
            fails += 1
            if GONE[why] ~= true or fails > 3 then
                fail(why)
                return
            end
            host.log("grouping markers: once more: " .. why)
            calm, heard, want, waited = 0, number, true, 0
            CROWD.check()
        elseif tonumber(p.set) ~= nil and tonumber(p.table) ~= nil then
            at_table, heard, last, other = tonumber(p.table), p.set, nil, nil
            for no, b in pairs(table.clone(blocks)) do
                if b.told and b.over <= heard then
                    blocks[no] = nil
                end
            end
            if heard == number then
                host.log(string.format("grouping markers: set %d, %d entries in %d blocks, %d markers, %s ms", number, split.total, #(split.groups or {}), CROWD.n, tostring(p.ms)))
            end
        end
    end
    calm += dt
    if calm > 30 then
        fails, tries = 0, 0
    end
    since += dt
    split.sync(shades)
    local whole = hand_over(shades, part)
    if heard < number then
        waited += dt
        if waited > PATIENCE then
            fail("no answer from the add-on")
            return
        end
    elseif want then
        waited += dt
        commit(shades, room, whole)
    else
        needs = {}
    end
    pictures()
    local extra = {} -- the markers for the minimap: on the open map their entries have one already
    for _, m in ipairs(host.extra()) do
        table.insert(extra, string.format("%x %x", m[1], m[2]))
    end
    table.sort(extra)
    local all = table.concat(extra, " ")
    if all ~= extra_d then
        extra_d = all
        host.events.emit(NAME .. "pins_near", { d = all })
    end
    local x, y = host.goal()
    local at = if x ~= nil then string.format("%.1f %.1f", x, y) else ""
    if at ~= goal_at then
        goal_at = at
        host.events.emit(NAME .. "pins_goal", { x = x, y = y })
    end
end
function split.busy(): boolean
    return on and (want or heard < number or split.part() < 1)
end
-- Is a subcategory on the map that the add-on has nothing of yet?
function split.lacks(shades: { any }): boolean
    for _, s in ipairs(shades) do
        if s.all ~= nil then
            local slot = slots[s.key]
            if slot == nil or slot.cur == nil then
                return true
            end
            for _, b in ipairs(slot.cur.blocks) do
                if b.set == nil or b.set > heard then
                    return true
                end
            end
        end
    end
    return false
end
-- How much of what is on its way to the add-on is there, as a part of 1.
function split.part(): number
    local n, done = 0, 0
    for _, slot in pairs(slots) do
        local piece = slot.next
        if piece ~= nil then
            n += piece.n
            if piece.step == "sort" then
                done += piece.k * 0.2
            elseif piece.step == "send" then
                local sent = piece.k
                for i = 1, piece.row - 1 do
                    sent += piece.blocks[i].n
                end
                done += piece.n * 0.2 + sent * 0.6
            else
                done += piece.n * 0.8
            end
        elseif slot.cur ~= nil then
            n += slot.cur.n
            done += slot.cur.n
        end
    end
    return if n > 0 then done / n else 1
end

-- On the open map ---------------------------------------------------------------------------

local MAGIC, ENTRIES, ORDER, INSIDE = 0x3150434C, 32, 64032, 129568
local function entry_of(p: number): (any, number) -- which block an entry's number in the table belongs to, and which entry of the subcategory it is
    local b = blocks[p // IN_BLOCK]
    if b == nil then
        return nil, 0
    end
    local j = p % IN_BLOCK + 1
    return b, if b.idx ~= nil then b.idx[j] else j
end
local head_v, left_out = -1, 0
-- While the map is open nothing is cleared up, and each read is a new buffer: so the head of the table is read once for each drawn frame.
local in_frame, seen_at = false, false :: any -- false: not read yet in this frame
function split.frame(begins: boolean)
    in_frame, seen_at = begins, false
end
local function read_head(): number?
    if not on or at_table == nil then
        return nil
    end
    local b = host.read(at_table, 32)
    if b == nil or buffer.readu32(b, 0) ~= MAGIC or buffer.readu32(b, 12) ~= 1 then
        left_out = 0
        return nil
    end
    head_v, left_out = buffer.readu32(b, 4), buffer.readu32(b, 16)
    return at_table
end
local function table_at(): number? -- where the table is, while the add-on moves markers
    if not in_frame then
        return read_head()
    elseif seen_at == false then
        seen_at = read_head()
    end
    return seen_at
end
-- How many entries in view have no marker.
function split.missing(): number
    return if table_at() ~= nil then left_out else 0
end

-- last: the same table as long as the marker shows the same
-- What a marker shows now, as pins.live.at does. False: not one of the supply.
function split.at(id: number): any
    if not on then
        return false
    end
    if last == nil or last.id ~= id then
        if other ~= nil and other.id == id then
            last, other = other, last
        else
            last, other = { id = id, row = CROWD.row(id) }, last
        end
    end
    if last.row == nil or table_at() == nil then
        return false
    end
    if head_v == last.v or head_v % 2 == 1 then
        return last.of -- the same, or it is being written: as before
    end
    local e = host.read(at_table + ENTRIES + (last.row - 1) * 20, 20)
    local again = host.read(at_table + 4, 4)
    if e == nil or again == nil or buffer.readu32(again, 0) ~= head_v or buffer.readu32(e, 0) ~= id then
        return last.of
    end
    last.v = head_v
    local list, p, first, n = buffer.readi32(e, 4), buffer.readi32(e, 8), buffer.readi32(e, 12), buffer.readi32(e, 16)
    if last.p == p and last.n == n and last.first == first and last.list == list then
        return last.of
    end
    last.list, last.p, last.first, last.n, last.of, last.forced = list, p, first, n, nil, nil
    if p >= 0 then
        local b, i = entry_of(p)
        if b ~= nil then
            local x, y = host.where(b.s, i)
            local spot = b.s.spots[i]
            last.of = { id = id, spot = spot, cat = spot.cat, name = spot.name, x = x, y = y, words = " " }
        end
    end
    return last.of
end
local function each(f: (any, number, number) -> boolean) -- of the marker split.at was asked for: f(block, entry, its number), until it says true. At most 300
    local n = math.min(last.n, 300)
    local b = if n > 0 then host.read(at_table + ORDER + last.first * 4, n * 4) else nil
    for j = 0, if b ~= nil then n - 1 else -1 do
        local p = buffer.readi32(b, j * 4)
        local of, i = entry_of(p)
        if of ~= nil and f(of, i, p) then
            return
        end
    end
end

-- The others behind a marker go into `out`, at most 300. None: it is not one of the supply, or it stands for one.
function split.others(id: number, out: { any })
    if split.at(id) and last.of ~= nil then
        local own = last.p
        each(function(b, i, p)
            if p ~= own then
                table.insert(out, b.s.spots[i])
            end
            return false
        end)
    end
end

-- Which entry of marker `id` is `spot`, by its number, and where that is. Nil: the marker doesn't stand for it.
function split.place_of(id: number, spot: any): (number?, number?, number?, number?)
    if not split.at(id) then
        return nil
    end
    local no, x, y, z = nil, nil, nil, nil
    each(function(b, i, p)
        if b.s.spots[i] == spot then
            no = p
            x, y, z = host.where(b.s, i)
        end
        return no ~= nil
    end)
    return no, x, y, z
end
-- The names of a category's other entries on the map around a place: animals share theirs.
function split.around(cat: any, x: number, y: number, far: number, tell: (string) -> ())
    for _, slot in pairs(slots) do
        for _, b in ipairs(if slot.cur ~= nil and slot.cur.s.cat == cat then slot.cur.blocks else {}) do
            local at, all = b.s.at, b.s.all
            for j = 1, if b.idx == nil then math.min(b.n, 1000) else 0 do
                if math.abs(buffer.readf32(at, j * 16 - 16) - x) < far and math.abs(buffer.readf32(at, j * 16 - 12) - y) < far and (buffer.readu8(all, j - 1) == 1 or b.s.view ~= 1) then
                    tell(b.s.spots[j].name)
                end
            end
        end
    end
end
-- The marker is to go to the place of `spot`, and the destination with it. No event gets through while the map is open: PROTOCOL.md, "The bell".
-- Returns where that place is.
local TAIL, BITS, PAGE = 130056, 20, 4096
local bell: any = nil -- what the add-on was told last: { p, rings, n }
local function ring(p: number)
    local b = host.read(at_table + TAIL, 16)
    local at = if b ~= nil then buffer.readu32(b, 8) + buffer.readu32(b, 12) * 4294967296 else 0
    if at == 0 then
        bell = nil
        return
    end
    bell.rings = buffer.readu32(b, 4)
    for i = 0, BITS - 1 do
        if p // 2 ^ i % 2 == 1 then
            host.read(at + i * PAGE, 1)
        end
    end
    host.read(at + BITS * PAGE, 1)
end
function split.send(id: number, spot: any): (number?, number?, number?, number?)
    local p, x, y, z = split.place_of(id, spot)
    if p ~= nil then
        bell = { p = p, n = 0 }
        ring(p)
    end
    return p, x, y, z
end
-- Every drawn frame of the open map: was it heard? If not, again, a few times.
function split.heard()
    if bell == nil then
        return
    end
    local b = if table_at() ~= nil then host.read(at_table + TAIL, 8) else nil
    if b == nil or buffer.readu32(b, 4) ~= bell.rings then
        bell = nil
        return
    end
    bell.n += 1
    if bell.n % 30 == 0 then
        if bell.n >= 90 then
            bell = nil
        else
            ring(bell.p)
        end
    end
end
-- The marker of ours that stands for the destination's place. Nil: none does.
function split.goal_id(): number?
    local b = if table_at() ~= nil then host.read(at_table + TAIL, 4) else nil
    local id = if b ~= nil then buffer.readu32(b, 0) else 0
    return if id ~= 0 then id else nil
end

-- The box the game draws beside the marker under the cursor: left, top, right, bottom as parts of the screen. False: there is none now. Nil: not known.
local BOX = 130072
function split.label(): (any, number?, number?, number?)
    local b = if on and at_table ~= nil then host.read(at_table + BOX, 28) else nil
    if b == nil or buffer.readu32(b, 0) ~= buffer.readu32(b, 24) or buffer.readu32(b, 4) == 0 then
        return nil
    elseif buffer.readu32(b, 4) ~= 2 then
        return false
    end
    return buffer.readf32(b, 8), buffer.readf32(b, 12), buffer.readf32(b, 16), buffer.readf32(b, 20)
end

-- What is behind a marker, a row for each kind of list with { cat, n, found }, the most first, and how many places in all.
-- Nil: it stands for one place, or the add-on hasn't said yet (then the second is how many).
function split.inside(id: number): (any, number)
    if not split.at(id) or last.n < 2 then
        return nil, 0
    end
    local b = host.read(at_table + INSIDE, 488)
    local version = host.read(at_table + 4, 4)
    if b == nil or version == nil or buffer.readu32(version, 0) % 2 == 1 or buffer.readu32(b, 0) ~= id then
        return nil, last.n
    end
    local rows, by = {}, {}
    for i = 1, math.min(buffer.readu32(b, 4), 60) do
        local list, n = buffer.readi32(b, i * 8), buffer.readi32(b, i * 8 + 4) -- block * 2, and one more for what is collected
        local g = if list >= 0 then blocks[list // 2] else nil
        if g ~= nil then
            local r = by[g.cat.id]
            if r == nil then
                r = { cat = g.cat, n = 0, found = 0 }
                by[g.cat.id] = r
                table.insert(rows, r)
            end
            r.n += n
            r.found += if list % 2 == 1 then n else 0
        end
    end
    table.sort(rows, function(a, c)
        return a.n > c.n
    end)
    return rows, last.n
end

-- Does it stand for lists that the player keeps apart? Only the limit does that.
function split.forced(id: number): boolean
    if not split.at(id) or last.n < 2 then
        return false
    end
    if last.forced == nil then
        local rows = split.inside(id)
        if rows == nil then
            return false -- the add-on hasn't said yet
        end
        last.forced = false
        for _, r in ipairs(rows) do
            local a, b = r.cat.id, rows[1].cat.id
            last.forced = last.forced or (kind_now[a] or a) ~= (kind_now[b] or b)
        end
    end
    return last.forced
end

-- The game's own name of the marker under the cursor, while no card shows. All markers that move have the same, blank one: only the one under
-- the cursor is ever seen.
function split.name(id: number?)
    local of = if id ~= nil and id ~= 0 then split.at(id) else false
    host.say(if of then host.words(of, last.n) else " ")
end

return split
