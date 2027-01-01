--!nonstrict
-- The settings in the wide menu: groups in the second column, the settings of the open one under headers in the third,
-- the picked one with all its choices in the details. The keybinds take the last two columns.
-- Added for Leonida Collectibles. What a setting is and does stays leonidacollectibles.luau's: this finds its line there and says which
-- choice was picked. leonidacollectibles_wide hands over the keys and its drawing tools (the kit).
local HEX = require("leonidacollectibles_hex")
local UNITS = require("leonidacollectibles_units")
local options = { hex = HEX }

-- A group: its name, its icon, and parts that begin with a header. "@": the name of a line that is no setting. A setting that is
-- in none of them would be nowhere, tests/test_options.py looks for that.
local GROUPS = {
    { "Menu", "gear", { "Look", "lang", "theme", "scale", "glyphs", "units" }, { "Order", "@Menu Categories", "order", "sort" }, { "Entry pages", "also" }, { "Messages", "note_at" } },
    { "Progress", "check", { "What counts", "goal", "meteorites", "others" }, { "Marking", "manual", "ask", "@Sessions" }, { "On screen", "box" } },
    { "Story & Missables", "story", { "Story", "story" }, { "Spoilers", "titles", "gear", "cheats", "later" }, { "Missables", "missables", "warn", "warn_style" } },
    { "Map", "map", { "Your selection", "@Everything for 100%", "@Clear the Map", "@Restore Last Selection" }, { "On the map", "icons", "hover", "rows", "shown" }, { "Minimap", "reach", "say" } },
    { "Markers", "near", { "Look", "@Icon Colors", "size" }, { "Combining", "apart", "@Combined Subcategories" }, { "Advanced", "limit" } },
    { "Routes", "explore", { "Routes", "go_on", "tour" }, { "Teleport", "teleport" } },
    { "Keybinds", "arcade" },
    { "Help & About", "book", { "Help", "@Menu Guide", "@Setup", "@Report a Problem" }, { "Updates", "updates", "@Check for Updates" }, { "About", "@Leonida Collectibles", "@Fluxer", "@Based on Save Garage", "@Based on CompletionistVI" }, { "Reset", "@Reset Settings" } },
}
options.GROUPS = GROUPS
local KEYBINDS, COLORS = 7, "Icon Colors"
local HEADS = { "Any time", "With the menu closed", "On the map", "In the menu" } -- of the keybinds, by their row's head
local HINTS = { rows = "Where your subcategories are on the map." } -- for a setting whose own hint is one for each choice
-- A setting that does nothing while another one is off: that one, when, and why. It stands right below it.
local NEEDS = {
    say = { "reach", function(set)
        return set.reach == 0
    end, "Needs Nearby on Minimap. Its value is kept and counts again then." },
    warn = { "missables", function(set)
        return set.missables == false
    end, "Needs Missables on. Its value is kept and counts again then." },
    warn_style = { "warn", function(set)
        return set.missables == false or set.warn == 0
    end, "Needs a Warning of 1 mission or more. Its value is kept and counts again then." },
}
-- What a row does that acts at once. It stands in a frame at its end, and beside the key at the bottom.
local VERBS = { all = "Show", clear = "Clear", restore = "Restore", report = "Write", fluxer = "Copy link", newest = "Check", reset = "Reset", reset_keys = "Reset", reset_colors = "Reset" }
local ROW_H, ROW_GAP, HEAD_H = 34, 3, 30
local BIND_H, BIND_GAP = 36, 3

local host, K = nil, nil -- K: the drawing tools
local function names_of(list) -- "X, Y, LS, RS", as they are called on this controller
    local out = {}
    for i, name in ipairs(list) do
        out[i] = host.pad_name(name)
    end
    return table.concat(out, ", ")
end
local g, row, at = 1, 1, "groups" -- the open group, the picked setting, and which column has the keys: "groups", "rows", "choices" or "binds"
local pick, bind, col = 1, 1, "key"
local sub, back_row = nil, 1 -- a page behind a line: its name, and the line to go back to
local top, from = 0, 1 -- how far the rows are scrolled, and the first choice that is drawn
local lines, known = {}, -1 -- the lines by their setting or their name

function options.use(with, kit)
    host, K = with, kit
end
function options.rest() -- another page, or the menu closed
    HEX.stop()
    at, sub, row, top, from = "groups", nil, 1, 0, 1
end
function options.reset()
    options.rest()
    g, bind, col = 1, 1, "key"
end
function options.at()
    return at
end

-- Two stored settings as one row: Hide Completionist only works while Completionist Mode is off. Both keep their ids and values.
local goal = { id = "goal", start = "all", hint = "What the menu counts and shows.", choices = {
    { "all", "Completionist", "Counts everything there is, in gold." },
    { "needed", "100%", "Counts only what 100% needs, in green. The Completionist subcategories stay in the menu." },
    { "only", "100%, rest hidden", "Counts only what 100% needs, and hides the subcategories that only count for completionists. Extras stay." },
} }
function goal.now()
    return host.all() and "all" or host.set.hide_extras == true and "only" or "needed"
end
function goal.pick(to)
    local function put(id, value) -- as if it was picked in its own row
        local line = lines[id]
        if line ~= nil and (host.set[id] == true) ~= value then
            host.set_to(line, 1)
        end
    end
    put("complete", to == "all")
    if to ~= "all" then -- it can only be changed once the other one is off
        put("hide_extras", to == "only")
    end
end
local GOAL = { name = "Completion Goal", set = goal }

-- The add-on brings a line of its own later on, so they are looked up again when there are more.
local function collect()
    local n = 0
    for _, page in ipairs(host.PAGES) do
        n = n + ((page.binds or page.name == "Map") and #page.lines or 0)
    end
    if n ~= known then
        known, lines = n, {}
        for _, page in ipairs(host.PAGES) do
            for i, l in ipairs((page.binds or page.name == "Map") and page.lines or {}) do
                lines[l.set ~= nil and l.set.id or "@" .. l.name] = l
            end
        end
        lines.goal = GOAL
    end
    return lines
end
local function page_of(name)
    for _, page in ipairs(host.PAGES) do
        if page.name == name then
            return page
        end
    end
    return nil
end

-- The colors of the icons: in the order of the menu, under its categories.
local function by_category(page)
    local out, all, left, last = {}, {}, {}, {}
    for _, l in ipairs(page.lines) do
        if l.set ~= nil and l.set.list ~= nil then
            left[l.set.list] = l
        else
            table.insert(last, l)
        end
    end
    local function put(head, l)
        if head ~= nil then
            table.insert(out, { head = head })
        end
        table.insert(out, { line = l, part = head })
        table.insert(all, l)
    end
    for _, p in ipairs(host.PAGES) do
        if not p.next and not p.sub and not p.binds then
            local head = host.title(p)
            for _, l in ipairs(p.lines) do
                local ids, cat = { l.cat }, host.lists[l.cat or ""]
                for _, kind in ipairs(cat ~= nil and cat.kinds or {}) do -- the stunts are four of them
                    table.insert(ids, kind.id)
                end
                for _, id in ipairs(ids) do
                    if left[id] ~= nil then
                        put(head, left[id])
                        left[id], head = nil, nil
                    end
                end
            end
        end
    end
    local head = "Other"
    for _, l in ipairs(page.lines) do -- what no category shows now
        if l.set ~= nil and l.set.list ~= nil and left[l.set.list] ~= nil then
            put(head, l)
            head = nil
        end
    end
    head = "Reset"
    for _, l in ipairs(last) do
        put(head, l)
        head = nil
    end
    return out, all
end

-- What is in the third column: headers and lines, and which of them can be picked.
local function items()
    local out, all = {}, {}
    if sub == COLORS and page_of(sub) ~= nil then
        return by_category(page_of(sub))
    elseif sub ~= nil then
        local page = page_of(sub)
        for _, l in ipairs(page ~= nil and page.lines or {}) do
            table.insert(out, { line = l })
            table.insert(all, l)
        end
        return out, all
    end
    local by = collect()
    for n = 3, #GROUPS[g] do
        local part, head = GROUPS[g][n], false
        for i = 2, #part do
            local l = by[part[i]]
            if l ~= nil then
                if not head then
                    table.insert(out, { head = part[1] })
                    head = true
                end
                table.insert(out, { line = l })
                table.insert(all, l)
            end
        end
    end
    return out, all
end

local function now_of(s) -- which choice counts
    local now = host.set[s.id]
    if s.now ~= nil then -- kept by the add-on
        now = s.now()
    end
    for i, c in ipairs(s.choices or {}) do
        if c[1] == now or c[1] == "hex" and HEX.is(now) then
            return i
        end
    end
    return 1
end
local function is_switch(s) -- exactly on and off
    local c = s.choices or {}
    return #c == 2 and (c[1][2] == "On" and c[2][2] == "Off" or c[1][2] == "Off" and c[2][2] == "On")
end
local function changed(s) -- is it another one than at the start
    local c = (s.choices or {})[now_of(s)]
    return c ~= nil and c[1] ~= s.start
end
local function idle(s) -- it can be changed, but does nothing now: why
    local need = NEEDS[s.id]
    if need == nil or not need[2](host.set) then
        return nil
    end
    return host.set.missables == false and need[1] == "warn" and NEEDS.warn[3] or need[3]
end
local function dimmed(s)
    return s.off ~= nil and s.off() or idle(s) ~= nil
end

-- The keybinds as they are shown: by where they count. Their own order decides which one wins, so that stays.
local function bind_rows()
    local out = {}
    for head = 1, #HEADS do
        for n = 1, host.binds.count() do
            if host.binds.rows[n].head == head then
                table.insert(out, n)
            end
        end
    end
    return out
end

local function bind_reset() -- the line below them that puts them all back
    local page = page_of("Keybinds")
    for _, l in ipairs(page ~= nil and page.lines or {}) do
        if l.action ~= nil then
            return l
        end
    end
    return nil
end

-- The keys -----------------------------------------------------------------------------------

local function turn(line, to) -- to: which choice. true: it asks for more first
    if line.set.choices[to][1] == "hex" then
        local now = host.set[line.set.id]
        HEX.start(HEX.is(now) and now or HEX.of(host.rgb(now)), host.Input)
        at, pick = "choices", to
        return true
    end
    local by = to - now_of(line.set)
    if line.set.pick ~= nil then
        line.set.pick(line.set.choices[to][1])
    elseif by ~= 0 then
        host.set_to(line, by)
    end
end
local function use_line(line)
    if line == nil then
        return
    elseif line.set ~= nil and is_switch(line.set) then
        turn(line, 3 - now_of(line.set))
    elseif line.set ~= nil then
        at, pick, from = "choices", now_of(line.set), 1
    elseif line.page ~= nil then
        back_row, sub, row, top = row, line.page, 1, 0
    elseif line.cat ~= nil and host.lists[line.cat] ~= nil then
        host.open(host.lists[line.cat], line)
        host.to("spot")
        host.pick(1)
    elseif line.action ~= nil then
        host.action(line)
    end
end
local function put_back(line) -- this one setting as it is at the start
    for n, c in ipairs(line.set.choices) do
        if c[1] == line.set.start then
            turn(line, n)
            return
        end
    end
end
local function enter()
    if g == KEYBINDS then
        at, col = "binds", host.Input.device() == "pad" and "pad" or "key"
    else
        at = "rows"
    end
end
local function open_group(n)
    if n ~= g or sub ~= nil then
        g, sub, row, top, bind = n, nil, 1, 0, 1
    end
end
local function up(from_row) -- one column back
    if at == "choices" then
        at = "rows"
    elseif sub ~= nil then
        sub, row, top = nil, back_row, 0
    else
        at = "groups"
    end
end

-- While a colour code is written, everything that is pressed is for that. M: the mouse, or nil.
function options.writing(M)
    local say = nil
    if M ~= nil then
        local l, r, notch = M.take()
        local what, one = M.on()
        if l or r or notch ~= 0 then
            host.Input.set_device("keyboard")
        end
        if r then
            say = "out"
        elseif notch ~= 0 then
            HEX.turn(notch)
        elseif l and what == "digit" then
            HEX.go(one)
        elseif l and what == "key" and (one == "accept" or one == "back") then
            say = one == "accept" and "done" or "out"
        end
    end
    say = say or HEX.tick()
    if say == "done" then
        local _, all = items()
        HEX.stop()
        if all[row] ~= nil and all[row].set ~= nil and all[row].set.list ~= nil then
            host.set_to(all[row], 0, HEX.value())
        end
        at = "rows"
    elseif say == "out" then
        HEX.stop()
    end
end

-- Menu Pages: a list of the game's own menu, with keys of its own.
function options.pages(dt, list, i)
    local I = host.Input
    if I.pressed("up") or I.pressed("down") then
        host.pick((i - 1 + (I.pressed("down") and 1 or -1)) % math.max(1, #list) + 1)
        return true
    end
    at = "rows"
    return host.old(dt)
end

-- Does it open something? Its row has the arrow then, and right opens it too. What only does something has none: Clear the Map, say.
local function leads(l)
    return l.set == nil and (l.page ~= nil or l.action == "setup" or l.cat ~= nil)
end

-- false: out of the settings, to the categories.
function options.update(fresh)
    local I = host.Input
    local by = I.pressed("down") and 1 or I.pressed("up") and -1 or 0
    local back, left, right = I.pressed("back"), fresh("left"), fresh("right")
    if at == "groups" then
        if by ~= 0 then
            open_group((g - 1 + by) % #GROUPS + 1)
        elseif back or left then
            return false
        elseif right or I.pressed("accept") then
            enter()
        end
        return true
    elseif at == "binds" then
        local rows, reset = bind_rows(), bind_reset()
        local n = #rows + (reset ~= nil and 1 or 0)
        bind = math.min(bind, n)
        local r = host.binds.rows[rows[bind]]
        if by ~= 0 then
            bind = (bind - 1 + by) % n + 1
        elseif r == nil then -- the one that puts them all back
            if left or back then
                at = "groups"
            elseif I.pressed("accept") then
                host.action(reset)
            end
        elseif I.pressed("right") then
            col = "pad"
        elseif left and col == "pad" and r.pad ~= nil then
            col = "key"
        elseif left or back then
            at = "groups"
        elseif I.pressed("accept") then
            host.binds.listen_to(r[col] or r.key)
        end
        return true
    end
    local _, all = items()
    row = math.max(1, math.min(row, #all))
    local line = all[row]
    if at == "choices" and (line == nil or line.set == nil) then
        at = "rows"
    end
    if at == "choices" then
        if by ~= 0 then
            pick = (pick - 1 + by) % #line.set.choices + 1
        elseif back or left then
            at = "rows"
        elseif I.pressed("accept") then
            at = turn(line, pick) and "choices" or "rows"
        end
    elseif by ~= 0 and #all > 0 then
        row = (row - 1 + by) % #all + 1
    elseif back or left then
        up()
    elseif I.pressed("accept") or right and line ~= nil and (leads(line) or line.set ~= nil and not is_switch(line.set)) then
        use_line(line)
    elseif I.pressed("extra") and line ~= nil and line.set ~= nil and changed(line.set) then
        put_back(line)
    end
    return true
end

-- The mouse. true: something here was clicked.
function options.click(what, one, two)
    if what == "group" then
        host.shut()
        open_group(one)
        at = "groups"
        if g == KEYBINDS then
            enter()
        end
    elseif what == "option" then
        local _, all = items()
        local again = at == "rows" and row == one
        at, row = "rows", one
        local l = all[one]
        if l ~= nil and (again or l.set ~= nil and is_switch(l.set)) then
            use_line(l)
        end
    elseif what == "choice" then
        local _, all = items()
        if all[row] ~= nil and all[row].set ~= nil then
            at = turn(all[row], one) and "choices" or "rows"
        end
    elseif what == "bind" then
        local again = at == "binds" and bind == one and col == two
        at, bind, col = "binds", one, two
        if again then
            local r = host.binds.rows[bind_rows()[one]]
            if r == nil then
                host.action(bind_reset())
            else
                host.binds.listen_to(r[two] or r.key)
            end
        end
    else
        return false
    end
    return true
end
-- The wheel turns what is under it. where: the column.
function options.wheel(where)
    if where == "groups" then
        host.shut()
        at, sub = "groups", nil
    elseif g == KEYBINDS then
        if at ~= "binds" then
            enter()
        end
    elseif at == "groups" or where == "rows" then
        at = "rows"
    end
end

-- What is to be seen ------------------------------------------------------------------------

local function word(l) -- on the right of its row, and what kind of end that is
    local s = l.set
    if s ~= nil then
        local c = s.choices[now_of(s)]
        if c ~= nil and c[1] == "hex" then
            return host.set[s.id], "value"
        end
        return c ~= nil and UNITS.text(host.L(c[2])) or "", is_switch(s) and (c[2] == "On" and "on" or "off") or "value"
    elseif leads(l) then
        return "", "arrow"
    elseif VERBS[l.action] ~= nil then
        return host.L(VERBS[l.action]), "verb"
    end
    return host.L(l.value or ""), "plain"
end

-- keys_on: the keys are here, not on the categories. hint: puts a key at the bottom.
function options.build(m, keys_on, cat, list, i, about_line, hint)
    collect()
    local o = { groups = {}, rows = {}, at = keys_on and at or "", g = g }
    m.options, m.left, m.right = o, m.left or {}, {}
    for n, group in ipairs(GROUPS) do
        o.groups[n] = { name = host.L(group[1]), icon = group[2], on = n == g }
    end
    local L = host.binds.listen
    o.title = host.L(sub or GROUPS[g][1])
    if g == KEYBINDS then
        o.binds, m.over = {}, true
        local head, rows = nil, bind_rows()
        bind = math.min(bind, #rows + (bind_reset() ~= nil and 1 or 0))
        for nth, n in ipairs(rows) do
            local r = host.binds.rows[n]
            if r.head ~= head then
                head = r.head
                table.insert(o.binds, { head = host.L(HEADS[head]) })
                if head == 3 then
                    table.insert(o.binds, { info = host.F("On the map, the game uses some keys and buttons itself, and those may not work here. On a controller, take %s. %s and the D-pad may not work.", names_of(host.binds.SURE), names_of({ "LT", "RT" })) })
                end
            end
            local one = { nth = nth, name = host.L(r.name), note = r.note ~= nil and host.L(r.note) or "" }
            for _, c in ipairs({ "key", "pad" }) do
                if r[c] ~= nil then
                    local by = host.binds.taken(r[c])
                    local text, off = host.binds.text(r[c])
                    if c == "pad" and not off then
                        text = host.pad_name(text)
                    end
                    one[c] = { text = off and host.L(text) or text, off = off, taken = by ~= nil, on = o.at == "binds" and nth == bind and (col == c or col == "pad" and r.pad == nil) }
                    if by ~= nil then
                        one.warn = host.F("Already used by \"%s\"", host.L(by))
                    elseif host.binds.unsure(r[c]) ~= nil then
                        one.warn = one.warn or host.F("%s may not work on the game's map.", host.pad_name(host.binds.unsure(r[c])))
                    end
                end
            end
            one.on = nth == bind
            table.insert(o.binds, one)
        end
        local reset = bind_reset()
        if reset ~= nil then
            table.insert(o.binds, { head = host.L("Reset") })
            table.insert(o.binds, { nth = #rows + 1, name = host.L(reset.name), verb = host.L("Reset"), on = bind > #rows, lit = o.at == "binds" and bind > #rows })
        end
        if L.on ~= nil and m.toast == nil then
            m.toast = L.hint()
        end
        if o.at == "binds" then
            hint(m.right, "accept", bind > #rows and "Reset" or "Set a new key")
        end
    elseif cat ~= nil then -- Menu Pages
        o.title = host.L("Menu Categories")
        for n, s in ipairs(list) do
            local r = host.inner_row(n, n == i)
            table.insert(o.rows, { nth = n, name = r.label, value = r.value, how = "plain", icon = r.icon, dim = r.dim, on = n == i, entry = true })
        end
        o.at = keys_on and "rows" or ""
        m.detail = about_line(host.open_line() or lines["@Menu Categories"])
        if keys_on then
            hint(m.left, "left", "Move")
            hint(m.left, "extra", "Reset")
            hint(m.right, "accept", "Show")
        end
    else
        local all, lines_ = items()
        row = math.max(1, math.min(row, #lines_))
        local nth, part = 0, nil
        for _, one in ipairs(all) do
            if one.head ~= nil then
                table.insert(o.rows, { head = host.L(one.head) })
            else
                nth = nth + 1
                local l = one.line
                local value, how = word(l)
                local r = { nth = nth, name = host.L(l.set ~= nil and l.set.short or l.name), value = value, how = how, on = nth == row and at ~= "groups", dim = l.set ~= nil and dimmed(l.set),
                    under = l.set ~= nil and NEEDS[l.set.id] ~= nil, changed = l.set ~= nil and changed(l.set), loss = how == "verb" and value == host.L("Reset"), logo = l.name == "Leonida Collectibles" }
                if sub ~= nil and l.action == nil then
                    local was = host.line_row(l, false)
                    r.icon, r.tint = was.icon, was.tint
                end
                table.insert(o.rows, r)
            end
        end
        for n = 1, #all do -- the header above the picked one
            if all[n].head ~= nil then
                part = all[n].head
            elseif all[n].line == lines_[row] then
                break
            end
        end
        local line = lines_[row]
        if at == "groups" or line == nil then
            local heads = {}
            for n = 3, #GROUPS[g] do
                table.insert(heads, host.L(GROUPS[g][n][1]))
            end
            m.detail = { list = true, name = host.L(GROUPS[g][1]), icon = GROUPS[g][2], text = table.concat(heads, ", ") }
        elseif line.legend or line.set == nil and sub ~= nil and line.action == nil then
            m.detail = about_line(line)
        else
            local s = line.set
            local own = { name = host.L(s ~= nil and s.short or line.name), icon = sub ~= nil and line.action == nil and host.icon(line) or GROUPS[g][2], tint = s ~= nil and s.list ~= nil and host.rgb(host.set[s.id]) or nil,
                group = host.L(sub or GROUPS[g][1]) .. (part ~= nil and " · " .. host.L(part) or ""), notes = {}, logo = line.name == "Leonida Collectibles" }
            if s == nil then
                own.hint = host.mask(line.hint or "")
                for _, n in ipairs(line.notes or {}) do
                    table.insert(own.notes, n)
                end
                if line.state ~= nil then
                    table.insert(own.notes, { "i", "Info", line.state, tells = true })
                elseif VERBS[line.action] == "Reset" then
                    table.insert(own.notes, { "i", "Info", "It asks once more before it resets.", tells = true })
                end
            else
                own.hint = s.say ~= nil and (s.say() or "") or host.L(HINTS[s.id] or s.hint or "")
                own.choices, own.now, own.pick, own.id, own.dim, own.changed = {}, now_of(s), o.at == "choices" and pick or nil, s.id, dimmed(s), changed(s)
                if idle(s) ~= nil then
                    table.insert(own.notes, { "i", "Info", idle(s), tells = true })
                end
                if s.risk ~= nil then
                    table.insert(own.notes, { "!", "Hint", s.risk })
                end
            end
            for n, c in ipairs(s ~= nil and s.choices or {}) do
                own.choices[n] = { name = UNITS.text(host.L(c[2])), text = c[3] ~= nil and host.L(c[3]) or nil, default = c[1] == s.start,
                    colours = s.id == "theme" and K.theme(c[1]) or s.list ~= nil and { host.rgb(c[1]) } or nil }
                if c[1] == "hex" then
                    local one, code = own.choices[n], HEX.on and HEX.value() or host.set[s.id]
                    one.writing = HEX.on
                    if HEX.is(code) then
                        one.name, one.colours = one.name .. "  " .. code, { HEX.rgb(code) }
                    end
                end
            end
            o.about = own
        end
        if o.at == "groups" then
            hint(m.right, "accept", "Open")
        elseif o.at == "choices" then
            hint(m.right, "accept", HEX.on and "Save" or "Choose")
            if HEX.on then -- Q and E turn no page now
                table.remove(m.left, 1)
            end
        elseif o.at == "rows" and line ~= nil and line.set ~= nil then
            local _, how = word(line)
            hint(m.right, "accept", how == "on" and "Turn off" or how == "off" and "Turn on" or "Change", line.set.off ~= nil and line.set.off())
            if changed(line.set) then
                hint(m.left, "extra", "Back to default")
            end
        elseif o.at == "rows" and line ~= nil and (leads(line) or VERBS[line.action] ~= nil) then
            hint(m.right, "accept", VERBS[line.action] or "Open")
        end
    end
    if o.at == "groups" and g == KEYBINDS then
        hint(m.right, "accept", "Open")
    end
    return o
end

-- Drawing -----------------------------------------------------------------------------------

local WHITE, DARK = { 255, 255, 255 }, { 0, 0, 0, 0.3 }
local function switch(x, y, on, lit, C)
    K.rect(x, y, 42, 22, on and (lit and C.ink or C.accent) or lit and DARK or C.bar, K.LOOK.box)
    K.rect(on and x + 23 or x + 3, y + 3, 16, 16, WHITE, K.LOOK.box)
end
local function sized(text, size, weight, room) -- a little smaller where it has no room
    while size > 16 and K.width(text, size, weight) > room do
        size = size - 1
    end
    return size
end
local function arrow(right, mid, c)
    K.icon("forth", right - 20, mid - 10, 20, c)
end

local VERB = 19
-- A word in a frame, which ends at right. Returns how wide it is.
local function verb(text, right, mid, c, edge)
    local w, h = K.width(text, VERB, 1) + 20, 24
    local x, y = right - w, mid - h / 2
    K.rect(x, y, w, 1, edge)
    K.rect(x, y + h - 1, w, 1, edge)
    K.rect(x, y + 1, 1, h - 2, edge)
    K.rect(right - 1, y + 1, 1, h - 2, edge)
    K.write(text, x + 10, mid - VERB * K.CAPS, VERB, c, 1)
    return w
end

local function groups_draw(o, C, x, y, w)
    for n, one in ipairs(o.groups) do
        local lit = one.on and o.at == "groups"
        local ink = lit and C.ink or C.text
        K.row_box(x, y, w, ROW_H, C, one.on, lit, n == #o.groups)
        K.zone("group", x, y, w, ROW_H, n)
        K.icon(one.icon, x + 11, y + ROW_H / 2 - 12, 24, lit and C.ink or C.accent)
        arrow(x + w - 10, y + ROW_H / 2, lit and C.ink or C.soft)
        local size = sized(one.name, K.ROW, 1, w - 80)
        K.write(one.name, x + 43, y + ROW_H / 2 - size * K.CAPS, size, ink, 1, 0, w - 44 - 36)
        y = y + ROW_H + ROW_GAP
    end
end

-- Only whole rows show; the picked one always does.
local function scrolled(rows, high, gap, room)
    local all, tops, a, b = 0, {}, 0, 0
    for n, r in ipairs(rows) do
        tops[n] = all
        if r.on then
            local from = n
            while rows[from - 1] ~= nil and (rows[from - 1].head ~= nil or rows[from - 1].info ~= nil) do
                from = from - 1
            end
            a, b = tops[from], all + (r.tall or high)
        end
        all = all + (r.head ~= nil and HEAD_H or r.tall or high + gap)
    end
    top = K.follow(a, b, top, room, all)
    return tops, all
end
local function rows_draw(o, C, x, y, w, room)
    local tops, all = scrolled(o.rows, ROW_H, ROW_GAP, room)
    for n, r in ipairs(o.rows) do
        local ry = y + tops[n] - top
        if ry < y - 1 or ry + (r.head ~= nil and HEAD_H or ROW_H) > y + room + 1 then
            -- not in view
        elseif r.head ~= nil then
            K.label(r.head, x + 6, ry + 17 - K.LOOK.label * K.CAPS, C.accent, w - 12)
        else
            local lit, mid = r.on and o.at == "rows", ry + ROW_H / 2
            local open = r.on and o.at == "choices"
            K.row_box(x, ry, w, ROW_H, C, open, lit, o.rows[n + 1] == nil or o.rows[n + 1].head ~= nil)
            K.zone(r.entry and "entry" or "option", x, ry, w, ROW_H, r.nth)
            local ink, soft, right, left = lit and C.ink or C.text, lit and C.ink or C.soft, x + w - 12, x + 12
            local pale = r.dim and not lit and 0.55 or 1
            if r.under then -- it belongs to the one above
                K.rect(x + 14, mid - 14, 2, 14, C.bar)
                K.rect(x + 14, mid - 2, 10, 2, C.bar)
                left = left + 21
            end
            if r.icon ~= nil then
                K.icon(r.icon, x + 12, mid - 11, 22, lit and C.ink or r.tint or r.dim and C.soft or C.accent)
                left = x + 44
            end
            if r.how == "on" or r.how == "off" then
                right = right - 42
                switch(right, mid - 11, r.how == "on" and not r.dim, lit, C)
            elseif r.how == "arrow" then
                arrow(right + 2, mid, soft)
                right = right - 18
            elseif r.how == "verb" then
                right = right - verb(r.value, right, mid, lit and C.ink or r.loss and C.loss or C.text, lit and C.ink or r.loss and C.loss or C.soft)
            else
                if r.how == "value" then -- right leads to its choices
                    arrow(right + 2, mid, soft)
                    right = right - 27
                end
                local free = right - left - math.min(w * 0.6, K.width(r.name, K.ROW, 1)) - 14 - (r.changed and 16 or 0)
                local size = sized(r.value, K.FAR, 1, free)
                right = right - K.write(r.value, right, mid - size * K.CAPS, size, lit and C.ink or r.how == "value" and C.gold or C.soft, 1, 2, free, pale)
            end
            if r.changed then -- another one than at the start
                K.rect(right - 16, mid - 3.5, 7, 7, lit and C.ink or C.gold, 3.5)
                right = right - 16
            end
            if r.logo then
                if lit then
                    K.rect(left - 4, mid - 14, 216, 28, C.col1, K.LOOK.box)
                end
                K.logo(left, 208, C, mid - 12)
            else
                local size = sized(r.name, K.ROW, 1, right - 12 - left)
                K.write(r.name, left, mid - size * K.CAPS, size, r.dim and not lit and C.soft or ink, 1, 0, right - 12 - left, pale)
            end
        end
    end
    K.scroller(x + w + 2, y, room, { top, room, all }, C)
end

local function about_draw(a, C, x, y, w, bottom)
    y = K.top({ name = a.name, icon = a.icon, tint = a.tint, logo = a.logo }, C, { a.group, "soft" }) + 10
    if a.hint ~= "" then
        local all = K.lines_of(a.hint, K.LOOK.body, w - 24)
        local high = 6 + 22 + #all * 22 + 7
        K.rect(x, y, w, high, C.s1, K.LOOK.box)
        K.label("Description", x + 12, y + 6, C.soft, w - 24)
        for n, line in ipairs(all) do
            K.write(line, x + 12, y + 28 + (n - 1) * 22, K.LOOK.body, C.text)
        end
        y = y + high + 8
    end
    for _, n in ipairs(a.notes) do
        y = K.notes({ n }, x - 14, y, w + 28, C) + 8
    end
    if a.choices == nil then
        return
    end
    y = y + 6
    local room = w - 24
    if a.changed then
        room = room - K.write(host.L("Changed"), x + w - 12, y, K.LOOK.label, C.gold, 1, 2, 160) - 10
    end
    K.label("Choices", x + 12, y, C.accent, room)
    y = y + 27
    -- how high each of them is
    local wraps, high, gap = {}, {}, ROW_GAP
    local fits = 0
    for n, c in ipairs(a.choices) do
        wraps[n] = c.text ~= nil and K.lines_of(c.text, K.LOOK.small, w - 53) or {}
        high[n] = #wraps[n] > 0 and 30 + #wraps[n] * 20 + 6 or 34
        fits = fits + high[n] + gap
    end
    local want = a.pick or a.now
    if fits - gap <= bottom - y then
        from = 1
    else
        from = math.min(from, want)
        while true do -- down until the picked one is whole
            local h = 0
            for n = from, want do
                h = h + high[n] + gap
            end
            if h - gap <= bottom - y or from >= want then
                break
            end
            from = from + 1
        end
    end
    local first, all, before, shown = y, 0, 0, 0
    for n, c in ipairs(a.choices) do
        if n < from then
            before = before + high[n] + gap
        elseif y + high[n] <= bottom and shown == n - from then
            shown = shown + 1
            local lit, now = a.pick == n, a.now == n
            K.row_box(x, y, w, high[n], C, now, lit, n == #a.choices)
            K.zone("choice", x, y, w, high[n], n)
            local ink, soft, mid = lit and C.ink or C.text, lit and C.ink or C.soft, y + 17
            K.rect(x + 12, mid - 9, 19, 19, lit and C.ink or now and C.accent or C.soft, 9.5)
            K.rect(x + 14, mid - 7, 15, 15, lit and C.accent or now and C.open or C.lists1, 7.5)
            if now then
                K.rect(x + 17, mid - 4, 9, 9, lit and C.ink or C.accent, 4.5)
            end
            local right = x + w - 12
            for q = #(c.colours or {}), 1, -1 do
                K.rect(right - 22, mid - 11, 22, 22, c.colours[q], 4)
                right = right - 28
            end
            if c.default then
                right = right - K.write(host.L("Default"), right, mid - K.LOOK.small * K.CAPS, K.LOOK.small, soft, 0, 2, 120) - 10
            end
            local size = sized(c.name, K.FAR, 1, right - x - 45)
            if c.writing then
                K.write("#", x + 41, mid - K.ROW * K.CAPS, K.ROW, ink, 1)
                for i, d in ipairs(HEX.digits) do
                    local cx, here = x + 59 + (i - 1) * 31, HEX.at == i
                    K.zone("digit", cx - 1, mid - 16, 30, 32, i)
                    K.rect(cx, mid - 15, 28, 30, here and C.text or C.lists1, 5)
                    K.write(d, cx + 14, mid - K.ROW * K.CAPS, K.ROW, here and C.lists1 or C.text, 1, 1)
                end
            else
                K.write(c.name, x + 41, mid - size * K.CAPS, size, ink, 1, 0, right - x - 45, a.dim and not lit and 0.55 or 1)
            end
            for q, line in ipairs(wraps[n]) do
                K.write(line, x + 41, y + 30 + (q - 1) * 20, K.LOOK.small, soft)
            end
            y = y + high[n] + gap
        end
        all = all + high[n] + gap
    end
    K.scroller(x + w + 1, first, bottom - first, { before, bottom - first, all - gap }, C)
end

local function binds_draw(o, C, x, y, right, room)
    local px = right - 170
    local kx = px - 200
    K.write(host.L("Keyboard"), kx + 65, y - 23 - K.SMALL * K.CAPS, K.SMALL, C.soft, 0, 1, 190)
    K.write(host.L("Controller"), px + 85, y - 23 - K.SMALL * K.CAPS, K.SMALL, C.soft, 0, 1, 190)
    for _, b in ipairs(o.binds) do
        if b.info ~= nil then
            b.lines = K.lines_of(b.info, 20, right - x - 4)
            b.tall = #b.lines * 24 + 8
        elseif b.head == nil and b.verb == nil then -- a note stands behind the name. A warning, and a note without room there, gets a line of its own below
            local note = b.warn or b.note
            b.below = note ~= "" and (b.warn ~= nil or K.width(b.name, K.ROW, 1) + K.width(note, K.SMALL) + 40 > kx - x)
            b.tall = b.below and BIND_H + 22 + BIND_GAP or nil
        end
    end
    local tops, all = scrolled(o.binds, BIND_H, BIND_GAP, room)
    for n, b in ipairs(o.binds) do
        local ry = y + tops[n] - top
        if ry < y - 1 or ry + (b.head ~= nil and HEAD_H or b.tall ~= nil and b.tall - BIND_GAP or BIND_H) > y + room + 1 then
            -- not in view
        elseif b.head ~= nil then
            K.label(b.head, x + 6, ry + 17 - K.LOOK.label * K.CAPS, C.accent, kx - x - 20)
        elseif b.verb ~= nil then
            local mid = ry + BIND_H / 2
            K.row_box(x, ry, right - x + 8, BIND_H, C, false, b.lit, true)
            K.zone("bind", x, ry, right - x + 8, BIND_H, b.nth, "key")
            K.write(b.name, x + 14, mid - K.ROW * K.CAPS, K.ROW, b.lit and C.ink or C.text, 1, 0, kx - x - 24)
            verb(b.verb, right, mid, b.lit and C.ink or C.loss, b.lit and C.ink or C.loss)
        elseif b.info ~= nil then
            for q, line in ipairs(b.lines) do
                K.write(line, x + 4, ry + (q - 1) * 24, 20, C.soft)
            end
        else
            local mid = ry + BIND_H / 2
            K.row_box(x, ry, right - x + 8, b.below and BIND_H + 22 or BIND_H, C, false, false, o.binds[n + 1] == nil or o.binds[n + 1].head ~= nil)
            local note = b.warn or b.note
            local w = K.write(b.name, x + 14, mid - K.ROW * K.CAPS, K.ROW, C.text, 1, 0, kx - x - 24)
            local c = b.warn ~= nil and C.gold or C.soft
            if b.below then
                K.write(note, x + 14, mid + 24 - K.SMALL * K.CAPS, K.SMALL, c, 0, 0, kx - x - 24)
            elseif note ~= "" then
                K.write(note, x + 30 + w, mid - K.SMALL * K.CAPS, K.SMALL, c)
            end
            for _, d in ipairs({ { b.key, kx, 130 }, { b.pad, px, 170, true } }) do
                local v, cx, cw = d[1], d[2], d[3]
                if v == nil then
                    K.write("-", cx + cw / 2, mid - K.SMALL * K.CAPS, K.SMALL, C.soft, 1, 1)
                else
                    K.zone("bind", cx, mid - 15, cw, 30, b.nth, d[4] and "pad" or "key")
                    if v.on then
                        K.picked(cx, mid - 15, cw, 30, C, K.LOOK.box)
                    else
                        K.frame(cx, mid - 15, cw, 30, C, v.off and C.col2 or C.s2, K.LOOK.box, v.taken and C.gold or v.off and C.s1 or nil, v.taken and 2 or 1)
                    end
                    if d[4] and not v.off then
                        K.key(v.text, cx + cw / 2 - K.key_width(v.text, true, 26) / 2, mid - 13, 26, C, true, v.on, v.taken and 0.45 or 1)
                    else
                        K.write(v.text, cx + cw / 2, mid - K.SMALL * K.CAPS, K.SMALL, v.on and C.ink or (v.off or v.taken) and C.soft or C.text, 1, 1, cw - 14)
                    end
                end
            end
        end
    end
    K.scroller(right + 12, y, room, { top, room, all }, C)
end

-- box: where the columns are. The panels are there already.
function options.draw(m, box)
    local o, C = m.options, m.C
    groups_draw(o, C, box.lists + 8, box.y + 4, box.mid - box.lists - 12)
    local x = box.mid + 8
    local room = box.bottom - box.y - 8
    if o.binds ~= nil then
        K.heading(o.title, x, box.right - 12 - x, C, 400)
        return binds_draw(o, C, x, box.y, box.right - 30, room)
    end
    local w = box.side - 11 - x
    K.heading(o.title, x, w, C, w - 8)
    rows_draw(o, C, x, box.y, w, room)
    if o.about ~= nil then
        about_draw(o.about, C, box.side + 8, box.y - 30, box.right - box.side - 21, box.bottom - 10)
    end
end

return options
