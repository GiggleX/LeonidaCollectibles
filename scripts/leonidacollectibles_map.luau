-- Part of Leonida Collectibles, added to CompletionistVI: reads the game's open map for leonidacollectibles.luau and tells it what changed,
-- and keeps the long texts.
-- A script of its own, because it has its own memory then: scripts stand still while the map is open, and only their tick clears up.

local view = require("leonidacollectibles_mapview")
local texts = require("leonidacollectibles_texts")
local layer = require("leonidacollectibles_layer")
local STAY = require("leonidacollectibles_stay")
texts.serve() -- and it keeps the long texts

local function tell(i, value)
    vise.events.emit(view.events[i], value)
end

local function tell_bit(what) -- which bit a button of the controller is
    vise.events.emit("leonidacollectibles_map_here", what)
end

vise.events.on("leonidacollectibles_map_ask", function()
    view.again()
    if view.base ~= nil then
        vise.events.emit("leonidacollectibles_map_here", true)
    end
    for name in pairs(view.proven) do
        tell_bit(name .. " " .. string.format("%d", view.bits[name]))
    end
end)

local due = 0
local times = 0
local function told(why, left)
    times += 1
    if times > 5 then -- it may come back with every picture
        return
    end
    vise.log("leonidacollectibles: map: " .. (if left ~= nil then "too much work at once, " .. left .. " more times possible: " else "") .. tostring(why))
end
local step = STAY.over(6, function(dt)
    view.learn(tell_bit)
    texts.warm(dt) -- one file a tick: loading them all at the first question took 30 ms
    if view.checked then
        return
    end
    due = due + dt
    if due < 0.5 or not vise.native.available() then
        return
    end
    due = 0
    view.find_game()
    if view.base ~= nil then
        vise.events.emit("leonidacollectibles_map_here", true)
    end
end, told)
for n = 1, 6 do
    vise.on_tick(function(dt)
        step(n, dt)
    end)
end

local broken = false
local function look()
    if broken or view.base == nil then
        return
    end
    local w, h = vise.ui.viewport_size()
    if w < 100 or h < 100 then
        return
    end
    local ok, why = pcall(view.frame, w, h, tell)
    if not ok and string.find(tostring(why), "not enough memory", 1, true) == nil then
        broken = true
        vise.log("leonidacollectibles: the map can not be read: " .. tostring(why))
        vise.events.emit("leonidacollectibles_map_here", false)
    end
end
local show = STAY.over(6, function()
    layer.run(look) -- draws nothing, but must not run twice where VISE asks two layers
end, told)
for n = 1, 6 do
    vise.ui.on_hud(function()
        show(n)
    end)
end

vise.on_unload(function()
    vise.events.emit("leonidacollectibles_map_here", false)
end)
