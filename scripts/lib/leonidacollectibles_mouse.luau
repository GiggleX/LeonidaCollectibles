--!nonstrict
-- The mod's side of the add-on: the mouse in the wide menu, and the notice about a newer release.
-- Added for Leonida Collectibles. The add-on is a program of its own that may be missing, blocked, or gone at any moment:
-- everything here only happens while it answers, and without it nothing in the menu changes. They talk through VISE's events.
local mouse = { known = false, live = false, shown = false, x = 0.5, y = 0.5, n = 0 }

local NAME = "leonida_collectibles:"
local PROTOCOL = 1
local SILENT = 0.5 -- so long without a word, and the mouse is gone
local host = nil
local kind, a, b, X, Y, W, H = {}, {}, {}, {}, {}, {}, {} -- what can be clicked, written down as it is drawn; the tables stay
local wide, high = 1920, 1080 -- the picture in the menu's own measure
local open, silent = false, 0
local held, left, right, wheel = 0, false, false, 0
local asked, wait = 0, 0
local letting, out = 0, false -- so many more times it hears that the mouse is free; another mod opened
local sent, told, logged = nil, nil, nil

local function number(v, low, most)
    if type(v) ~= "number" or v ~= v then
        return nil
    end
    return math.max(low, math.min(most, v))
end

local function gone()
    mouse.live, mouse.shown, mouse.n = false, false, 0
    left, right, wheel, silent = false, false, 0, 0
end

-- A link for the clipboard: the add-on answers once. The answer can come while it is still being asked.
local waits, waited = nil, 0
local function copied(ok)
    local answer = waits
    waits = nil
    if answer ~= nil then
        answer(ok)
    end
end
function mouse.copy(link, answer) -- answer: called with true or false
    waits, waited = answer, 0
    host.events.emit(NAME .. "copy_link", { url = link })
end

-- The player asks if there is a newer version. The add-on answers once; answer(ok, version, newer).
local checks, checking = nil, 0
local function checked(ok, version)
    local answer = checks
    checks = nil
    if answer ~= nil then
        answer(ok, version, ok and mouse.newer(version, host.version))
    end
end
function mouse.check(answer)
    if checks == nil then
        checks, checking = answer, 0
        host.events.emit(NAME .. "check_now", {})
    end
end
local function is_version(v)
    return type(v) == "string" and #v <= 20 and string.find(v, "^%d[%d%.]*$") ~= nil
end

-- "1.10.0" is newer than "1.9".
function mouse.newer(one, than)
    local x, y = {}, {}
    for d in string.gmatch(one, "%d+") do
        table.insert(x, tonumber(d))
    end
    for d in string.gmatch(than, "%d+") do
        table.insert(y, tonumber(d))
    end
    for i = 1, math.max(#x, #y) do
        if (x[i] or 0) ~= (y[i] or 0) then
            return (x[i] or 0) > (y[i] or 0)
        end
    end
    return false
end

-- What is new in the release: one line a language, "en: Fixes crashes." It came over the internet, so only a short, plain text gets through.
local MOST_NEWS = 200 -- bytes
local function news_of(text)
    local out = {}
    if type(text) == "string" then
        for id, said in string.gmatch(text .. "\n", "(%l%l): *([^\r\n]*)[\r\n]") do
            said = string.gsub(said, "%c", "")
            if out[id] == nil and #said > 0 and #said <= MOST_NEWS then
                out[id] = said
            end
        end
    end
    return out
end

-- with: events, set, version, known (called once the add-on is there), notice (called with the newer version, and what is new in it by language).
function mouse.use(with)
    host = with
    host.events.on(NAME .. "addon", function(p)
        if type(p) == "table" and p.protocol == PROTOCOL then
            sent = nil
            if not mouse.known then
                mouse.known = true
                host.known(tostring(p.version))
            end
            mouse.can_copy = p.copy_link == true
            mouse.zoom = p.pins == 9 -- it can group the markers of the open map by zoom
            if mouse.can_check ~= (p.check_now == true) then
                mouse.can_check = p.check_now == true
                if host.can_check ~= nil then
                    host.can_check(mouse.can_check)
                end
            end
        end
    end)
    host.events.on(NAME .. "yield", function() -- another mod's menu has the mouse now: this one closes
        out = open
    end)
    host.events.on(NAME .. "copied", function(p)
        copied(type(p) == "table" and p.ok == true)
    end)
    host.events.on(NAME .. "checked", function(p)
        local good = type(p) == "table" and p.ok == true and is_version(p.version)
        checked(good, good and p.version or nil)
    end)
    host.events.on(NAME .. "pointer", function(p)
        if not open or not mouse.known or type(p) ~= "table" then
            return
        end
        local x, y = number(p.x, 0, 1), number(p.y, 0, 1)
        if x == nil or y == nil then
            return
        end
        local now = math.floor(number(p.buttons, 0, 255) or 0)
        if not mouse.live then
            mouse.live, held = true, now -- what is held already is no click
        end
        mouse.x, mouse.y, silent = x, y, 0
        if now % 2 == 1 and held % 2 == 0 then
            left = true
        end
        if math.floor(now / 2) % 2 == 1 and math.floor(held / 2) % 2 == 0 then
            right = true
        end
        held = now
        wheel = number(wheel + (number(p.wheel, -1200, 1200) or 0), -1200, 1200)
        if p.moved == true or left or right or wheel ~= 0 then
            mouse.shown = true
        end
    end)
    host.events.on(NAME .. "latest", function(p)
        local v = type(p) == "table" and p.version or nil
        if not is_version(v) or host.set.updates == false or told == v then
            return
        end
        local newer = mouse.newer(v, host.version)
        if host.log ~= nil and logged ~= v then -- once for each version, not every 30 minutes
            logged = v
            host.log("the newest version on GitHub is " .. v .. ", this is " .. host.version .. ": " .. (newer and "newer" or "not newer"))
        end
        if newer then
            told = v
            host.notice(v, news_of(p.news))
        end
    end)
end

-- Nobody answered for about 20 seconds: it is missing or blocked. Or it is one of before, which can't do what the map needs.
function mouse.missing()
    if mouse.known then
        return not mouse.zoom
    end
    return asked > 4
end

-- On every tick. on: the wide menu is open.
function mouse.tick(dt, on)
    if checks ~= nil then
        checking = checking + dt
        if checking > 20 then
            checked(false)
        end
    end
    if waits ~= nil then
        waited = waited + dt
        if waited > 2 then
            copied(false)
        end
    end
    if open and dt > 0.5 then -- the game stood still (its pause menu): given back, and asked for anew. The add-on begins afresh then
        mouse.stop()
        return
    end
    dt = math.min(dt, 0.1) -- a long tick is not the add-on's silence
    if not mouse.known then
        wait = wait - dt
        if wait <= 0 and asked < 12 then
            asked, wait = asked + 1, 5
            host.events.emit(NAME .. "hello")
        end
        return
    end
    local want = host.set.updates ~= false
    if want ~= sent then
        sent = want
        host.events.emit(NAME .. (want and "updates_on" or "updates_off"))
    end
    if letting > 0 and not on then -- said more than once: a word that got lost must not keep the camera still
        letting = letting - 1
        host.events.emit(NAME .. "mouse_off")
    end
    if on then
        open = true
        if mouse.live then
            silent = silent + dt
            if silent > SILENT then
                gone()
            end
        end
        host.events.emit(NAME .. "mouse_on")
    elseif open then
        mouse.stop()
    end
end

-- The menu closed, or the script ends.
function mouse.stop()
    if open then
        open, out, letting = false, false, 10
        gone()
        host.events.emit(NAME .. "mouse_off")
    end
end

-- Does the menu have to close? Once.
function mouse.leaves()
    local yes = out
    out = false
    return yes
end

-- What can be clicked ----------------------------------------------------------------------

function mouse.begin(w, h)
    wide, high, mouse.n = w, h, 0
end
function mouse.zone(what, x, y, w, h, one, two)
    local n = mouse.n + 1
    mouse.n = n
    kind[n], X[n], Y[n], W[n], H[n], a[n], b[n] = what, x, y, w, h, one or false, two or false
end
function mouse.clear() -- a question lies over everything
    mouse.n = 0
end

function mouse.place()
    return mouse.x * wide, mouse.y * high
end

-- What the pointer is on: the kind, its two values and its place. The last one drawn is on top.
function mouse.on()
    local x, y = mouse.x * wide, mouse.y * high
    for n = mouse.n, 1, -1 do
        if x >= X[n] and y >= Y[n] and x < X[n] + W[n] and y < Y[n] + H[n] then
            return kind[n], a[n], b[n], X[n], Y[n], W[n], H[n]
        end
    end
    return nil
end

-- What was done since the last tick, each once: a left click, a right click, and a notch of the wheel (1 up, -1 down).
function mouse.take()
    local l, r, notch = left, right, 0
    left, right = false, false
    if wheel >= 120 then
        notch, wheel = 1, wheel - 120
    elseif wheel <= -120 then
        notch, wheel = -1, wheel + 120
    end
    return l, r, notch
end

return mouse
