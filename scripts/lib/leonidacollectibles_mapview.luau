-- Reads the game's open map: its projection, where its cursor is, which marker it has selected, and the controller's buttons.
-- Used by the small script leonidacollectibles_map, which has memory of its own for it, and by leonidacollectibles_hover when that one is not there.
-- It only reads the game's memory. How the map's camera and cursor are read: Leonida-Map-Tracker (MIT), native_map_cam.cpp.
-- Written in the part of Luau that plain Lua shares, so tests/run_tests.py can run it without the game.

-- names: the numbers it tells. of_m: those that are a part of the projection, and which. events: what each is told by.
local view = { base = nil, sees = false, checked = false, now = {}, take = {}, events = {}, of_m = {},
    names = { "open", "pick", "buttons", "w", "h", "x", "y", "z", "m1", "m2", "m4", "m5", "m6", "m8", "m9", "m10", "m12", "m13", "m14", "m16" } }
for i, name in ipairs(view.names) do
    view.events[i] = "leonidacollectibles_map_" .. name
end
for i, part in ipairs({ 1, 2, 4, 5, 6, 8, 9, 10, 12, 13, 14, 16 }) do
    view.of_m[8 + i] = part
end

-- Build 1.0.2.1. Offsets in the game image and in its map objects.
local MAP_MANAGER, EVENT_HUB, CHECK_AT = 0x74FC260, 0x7F00518, 0x22DA8C0
local CHECK = { 0x56, 0x48, 0x83, 0xEC, 0x30, 0x48, 0x89, 0xCE }
local CHANNEL = 0x23
local MARKERS, MARKERS_CODE = 0x999ABD0, 0xC1A840 -- the game's markers, and the code that gets them
local MARKERS_CHECK = { 0x48, 0x8B, 0x05, 0x89, 0x03, 0xD8, 0x08, 0xC3 }
local SELECTED = 0x650 -- in there: the marker the map's cursor has snapped onto, 0 for none. The game shows its name then

local function log(text)
    vise.log("leonidacollectibles: hover: " .. text)
end
local said = {}
local function say_once(what, why)
    if not said[what] then
        said[what] = true
        log(what .. ": " .. tostring(why))
    end
end

-- Reading ---------------------------------------------------------------------------------

local function read(at, size)
    return vise.memory.read(at, size)
end
local function pointer_in(b, at)
    if b == nil then
        return nil
    end
    local p = buffer.readu32(b, at) + buffer.readu32(b, at + 4) * 4294967296
    if p < 65536 or p >= 140737488355328 or p % 4 ~= 0 then
        return nil
    end
    return p
end
local function pointer(at)
    return pointer_in(read(at, 8), 0)
end
local function byte(at)
    local b = read(at, 1)
    return b ~= nil and buffer.readu8(b, 0) or nil
end

-- On the tick, where natives work: where the game is, and that it is the build we know.
function view.find_game()
    if view.checked then
        return
    end
    local ok, base = pcall(vise.native.call, "VISE::_GAME_IMAGE_BASE", "->u64")
    base = ok and tonumber(base) or nil
    if base == nil or base == 0 then
        say_once("waiting for the game's address", base)
        return
    end
    view.checked = true
    local b = read(base + CHECK_AT, 8)
    for i = 1, 8 do
        if b == nil or buffer.readu8(b, i - 1) ~= CHECK[i] then
            log("this is not the game build it knows: no cards on the map")
            return
        end
    end
    view.base = base -- the keys on the map work from here on, whatever comes next
    b = read(base + MARKERS_CODE, 8)
    for i = 1, 8 do
        if b == nil or buffer.readu8(b, i - 1) ~= MARKERS_CHECK[i] then
            log("it can not tell which marker is selected: no cards on the map, only its keys")
            return
        end
    end
    view.sees = true
    log("ready")
end

-- Every read asks Windows about that memory first, which is slow in the running game: a few reads a frame, each with all that
-- lies close together. Where the camera is was looked up in five steps or more on every frame: it is kept now, checked on
-- every frame, and looked up again when the check fails, and now and then anyway.
local CAM_AT, CAM_SIZE = 0x148, 0x1C4 -- of the camera: its flags, at 0x78 what it shows, at 0x1B8 its centre
local function camera_at(cam)
    local c = read(cam + CAM_AT, CAM_SIZE)
    if c ~= nil and buffer.readu32(c, 0) % 2048 < 1024 and buffer.readu8(c, 0xB) == 1 and buffer.readu8(c, 0xD) == 1 then
        local shown = pointer_in(c, 0x78)
        if shown ~= nil and byte(shown + 0x1ABF4) == 1 then
            return c, shown
        end
    end
    return nil
end

-- The map's camera while the map is open, or nil.
local function find_camera()
    local hub = pointer(view.base + EVENT_HUB)
    if hub == nil then
        return nil
    end
    local h = read(hub + 0x20, 12)
    local buckets = pointer_in(h, 0)
    local count = h ~= nil and buffer.readu32(h, 8) or 0
    if buckets == nil or count == 0 or count > 65536 then
        return nil
    end
    local entry, list = pointer(buckets + CHANNEL % count * 8), nil
    for _ = 1, 32 do
        local e = entry ~= nil and read(entry, 0x30) or nil
        if e == nil then
            return nil
        end
        if buffer.readu32(e, 0) == CHANNEL then
            list = pointer_in(e, 8)
            break
        end
        entry = pointer_in(e, 0x28)
    end
    for _ = 1, 16 do
        if list == nil then
            return nil
        end
        local cam = list - 0x2B0
        if cam % 16 == 0 and pointer(cam) ~= nil then
            local c, shown = camera_at(cam)
            if c ~= nil then
                return cam, c, shown
            end
        end
        list = pointer(list + 0x10)
    end
    return nil
end

-- 4 columns of 4, as the game keeps them. The same few tables every frame: scripts stand still while the map is open, and
-- VISE only clears up on their tick, so what a frame leaves behind adds up.
local M = { {}, {}, {}, {}, {}, {}, {} }
local function matrix(b, at, m)
    for i = 0, 15 do
        m[i + 1] = buffer.readf32(b, at + i * 4)
    end
    return m
end
local function times(a, b, r)
    for c = 0, 3 do
        for i = 1, 4 do
            r[c * 4 + i] = a[i] * b[c * 4 + 1] + a[4 + i] * b[c * 4 + 2] + a[8 + i] * b[c * 4 + 3] + a[12 + i] * b[c * 4 + 4]
        end
    end
    return r
end

local function project(v, x, y, up)
    local m, z = v.m, v.z + (up or 0)
    local w = m[4] * x + m[8] * y + m[12] * z + m[16]
    if not (w > 0.0001) then
        return nil
    end
    return (m[1] * x + m[5] * y + m[9] * z + m[13]) / w / v.w, (m[2] * x + m[6] * y + m[10] * z + m[14]) / w / v.h
end

-- What is kept from frame to frame: where the map and its camera are.
local kept_map, kept_cam, uses = nil, nil, 0
local OFTEN = 30 -- frames
local function camera()
    if kept_cam ~= nil and uses < OFTEN then
        local c, shown = camera_at(kept_cam)
        if c ~= nil then
            return c, shown
        end
    end
    local cam, c, shown = find_camera()
    kept_cam, uses = cam, 0
    return c, shown
end

-- The open map: its projection, and where its cursor is (0 to 1 over the screen).
local function look(screen_w, screen_h)
    uses = uses + 1
    if kept_map == nil or uses >= OFTEN then
        kept_map = pointer(view.base + MAP_MANAGER)
        uses = kept_cam ~= nil and uses or 0
    end
    local aim = kept_map ~= nil and read(kept_map + 0x40D, 43) or nil -- is it open, and at 0x23 what it moves to
    if aim == nil or buffer.readu8(aim, 0) ~= 1 then
        if aim == nil then
            kept_map = nil
        end
        kept_cam = nil
        return nil
    end
    local cam, shown = camera()
    if cam == nil then
        return nil
    end
    local size, port = read(shown + 0x19A44, 28), read(shown + 0x1A4E0, 0x240)
    if size == nil or port == nil then
        return nil
    end
    local v = view.now
    v.w, v.h, v.z = buffer.readf32(size, 0), buffer.readf32(size, 4), buffer.readf32(cam, 0x1C0)
    if not (v.w >= 100 and v.w <= 16384 and v.h >= 100 and v.h <= 16384) then
        return nil
    end
    v.m = times(matrix(port, 0x200, M[1]), times(times(matrix(port, 0x80, M[2]), matrix(port, 0x40, M[3]), M[4]), matrix(port, 0, M[5]), M[6]), M[7])
    local cx, cy = buffer.readf32(size, 20) / v.w, buffer.readf32(size, 24) / v.h
    -- The camera's centre is the middle of the screen: when it is not, the map was projected for another size.
    local mx, my = project(v, buffer.readf32(cam, 0x1B8), buffer.readf32(cam, 0x1BC))
    if mx == nil then
        return nil
    end
    local pw, ph = mx * 2 * v.w, my * 2 * v.h
    if math.abs(pw - v.w) > 8 or math.abs(ph - v.h) > 8 then
        for _, s in ipairs({ { screen_w, screen_h }, { 3840, 2160 }, { 2560, 1440 }, { 1920, 1080 }, { 1664, 936 }, { 1280, 720 } }) do
            if math.abs(pw - s[1]) <= 8 and math.abs(ph - s[2]) <= 8 then
                v.w, v.h = s[1], s[2]
                break
            end
        end
    end
    -- With a controller the cursor stays in the middle, and what the map moves to is under it.
    local steered = (cx ~= 0 or cy ~= 0) and cx >= 0 and cx <= 1 and cy >= 0 and cy <= 1
        and (math.abs(cx - 0.5) >= 0.002 or math.abs(cy - 0.5) >= 0.002)
    if steered then
        v.x, v.y = cx, cy
    else
        v.x, v.y = project(v, buffer.readf32(aim, 0x23), buffer.readf32(aim, 0x27))
        if v.x == nil then
            v.x, v.y = 0.5, 0.5
        end
    end
    if not said.open then
        said.open = true
        log(string.format("the map is open: view %.0f x %.0f, screen %.0f x %.0f, middle %.3f %.3f, cursor %.3f %.3f, aim %.3f %.3f",
            v.w, v.h, screen_w, screen_h, mx, my, cx, cy, v.x, v.y))
    end
    if steered and not said.steered then
        said.steered = true
        log(string.format("the map's cursor is moved: %.3f %.3f", cx, cy))
    end
    return v
end

local function selected()
    local markers = view.sees and pointer(view.base + MARKERS) or nil
    local b = markers ~= nil and read(markers + SELECTED, 4) or nil
    return b ~= nil and buffer.readu32(b, 0) or 0
end

-- The controller. VISE only looks at it while scripts run, and the game's own named controls stand still on the open map,
-- so this is the game's first look at the controller: one bit a button, 0x10 for the upper one (Y, triangle).
local BUTTON_BITS = 0x9AB1D10
local function buttons()
    local b = read(view.base + BUTTON_BITS, 4)
    return b ~= nil and buffer.readu32(b, 0) or 0
end

-- Every drawn frame: tell(i, value) for each number that is not what it was. again: all of them, next time.
local last = {}
function view.again()
    last = {}
end
function view.tell_here(i, value)
    view.take[i](value)
end
local function put(i, value, tell)
    if last[i] ~= value then
        last[i] = value
        tell(i, value)
    end
end
function view.frame(w, h, tell)
    if view.base == nil then
        return
    end
    local v = look(w, h)
    if v == nil then
        put(1, 0, tell)
        return
    end
    v.pick, v.buttons = selected(), buttons()
    for i, name in ipairs(view.names) do -- "open" is the first one: the rest is there before it
        if i > 1 then
            put(i, view.of_m[i] ~= nil and v.m[view.of_m[i]] or v[name], tell)
        end
    end
    put(1, 1, tell)
end

return view
