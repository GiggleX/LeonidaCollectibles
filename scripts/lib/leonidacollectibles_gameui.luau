--!nonstrict
-- What the mod needs of VISE's game_ui: icons, styles and rows of our own on the game's map, taking markers away, and the player's
-- destination. game_ui does much more, takes 230 KB, and keeps two tables with a line for every marker.
-- After game_ui and game_ui_native of VISE (MIT, see licenses).

if vise.platform == "ps5" then
    return require("game_ui")
end

local GameUI = { map = { destination = {} } }
local map = GameUI.map
local GONE = "the native bridge is not installed"

-- vise.gameui.map[name](...): what it gives, or nil/false and why
local function bridge(name, ...)
    local g = vise.gameui
    local f = g ~= nil and g.map ~= nil and g.map[name] or nil
    if f == nil then
        return nil, GONE
    end
    local ok, got, why = pcall(f, ...)
    if not ok then
        return nil, tostring(got)
    elseif got == nil or got == false then
        return nil, why or "the native bridge refused the call"
    end
    return got, nil
end

-- Three kinds that are held by name. Each "add" is a hold of its own, also of the same name: the one before goes once the new one is there.
local held = { style = {}, sprite = {}, row = {} }
local late = {} -- sprites that could not go yet, a style or a marker still had them: { hash, ... }
local function let_go(kind, hash)
    local ok, why = bridge(kind .. "_remove", hash)
    if ok == nil and why ~= GONE and kind == "sprite" then
        table.insert(late, hash)
    end
    return ok ~= nil, why
end
local function add(kind)
    return function(name, opts)
        local id, why = bridge(kind .. "_add", name, opts)
        if type(id) ~= "number" then
            return nil, why or "the native bridge returned no id"
        end
        if held[kind][name] ~= nil then
            let_go(kind, held[kind][name])
        end
        held[kind][name] = id
        return id, nil
    end
end
local function remove(kind)
    return function(name)
        local id = held[kind][name]
        if id == nil then
            return false, "no map " .. kind .. " " .. tostring(name)
        end
        local ok, why = let_go(kind, id)
        if ok or kind == "sprite" then -- a sprite that can't go yet is in `late`
            held[kind][name] = nil
        end
        return ok, why
    end
end
map.style, map.remove_style = add("style"), remove("style")
map.sprite, map.remove_sprite = add("sprite"), remove("sprite")
map.row, map.remove_row = add("row"), remove("row")

-- Markers ---------------------------------------------------------------------------

local leaving = {} -- those the game would not take away yet: it only does that for the script that made them, so on a later tick
local function take(id) -- the game reads the number from a place and writes 0 there when it is done
    local b = buffer.create(4)
    buffer.writei32(b, 0, id)
    return pcall(vise.native.call, "MAP::REMOVE_BLIP", "buf->", b) and buffer.readi32(b, 0) == 0
end
local function gone(id) -- "does it exist" only answers for the script that made it; its place, for all: 0, 0, 0 when there is none
    local ok, x, y, z = pcall(vise.native.call, "MAP::GET_BLIP_COORDS", "i32->v3", id)
    if ok and (x ~= 0 or y ~= 0 or z ~= 0) then
        return false
    end
    local ok2, there = pcall(vise.native.call, "MAP::DOES_BLIP_EXIST", "i32->b", id)
    return ok2 and there == false
end
function GameUI.remove_blip(id)
    if type(id) ~= "number" or id == 0 or not vise.native.available() then
        return false
    end
    if take(id) or gone(id) then
        leaving[id] = nil
    else
        leaving[id] = true
    end
    return true
end
function GameUI.made(id) -- a new marker can have the number of one that is gone
    leaving[id] = nil
end

-- On every tick.
function GameUI.update()
    if not vise.native.available() then
        return
    end
    if next(leaving) ~= nil then
        for id in pairs(table.clone(leaving)) do
            if take(id) or gone(id) then
                leaving[id] = nil
            end
        end
    end
    if late[1] ~= nil then -- one a tick
        local hash = table.remove(late, 1)
        let_go("sprite", hash)
    end
end

-- The player's destination -------------------------------------------------------------

local to = map.destination
function to.get()
    if not vise.native.available() then
        return nil
    end
    local ok, on = pcall(vise.native.call, "MAP::IS_WAYPOINT_ACTIVE", "->b")
    if not ok or on ~= true then
        return nil
    end
    local ok2, x, y, z = pcall(vise.native.call, "MAP::_GET_WAYPOINT_COORDS", "->v3")
    if not ok2 or type(x) ~= "number" or type(y) ~= "number" or type(z) ~= "number" or x ~= x or y ~= y then
        return nil
    end
    return { x = x, y = y, z = z }
end
local function tell(name, sig, ...)
    if not vise.native.available() then
        return false, "the game's natives are not available"
    end
    local ok, why = pcall(vise.native.call, name, sig, ...)
    return ok, if ok then nil else tostring(why)
end
function to.set_coords(at)
    return tell("HUD::_SET_NEW_WAYPOINT_AT_COORD", "f32,f32,f32,i32->", at.x, at.y, at.z or 0, 0)
end
function to.clear()
    return tell("MAP::SET_WAYPOINT_OFF", "->")
end

-- When the script goes: our own unload took the markers away; now what they looked like. Inner rows before the row they are in.
vise.on_unload(function(reason)
    if reason == "shutdown" then -- the game closes: no natives any more
        return
    end
    for name in pairs(table.clone(held.style)) do
        map.remove_style(name)
    end
    for _ = 1, 2 do
        for name in pairs(table.clone(held.row)) do
            map.remove_row(name)
        end
    end
    for name in pairs(table.clone(held.sprite)) do
        map.remove_sprite(name)
    end
end)

return GameUI
