--!nonstrict
-- One press of a button is one step, and the game gets none of them while the menu is open.
-- The game passes a press on under several names, some of them a little later, and VISE reads the controller itself. Read
-- together, a short press can end in one and begin again in the other. So once VISE has seen the controller, only VISE is
-- asked. That also leaves nothing in the game that the menu still needs: every name of these buttons can be held back.

local buttons = { sees = false, typing = false } -- typing: a key of the menu was down just now
local host = nil
local NAMES = { up = "DPAD_UP", down = "DPAD_DOWN", left = "DPAD_LEFT", right = "DPAD_RIGHT", accept = "A", back = "B", tab_left = "LB", tab_right = "RB" }
local AXES = { up = { "LY", 1 }, down = { "LY", -1 }, left = { "LX", -1 }, right = { "LX", 1 } }
local WAYS = { "up", "down", "left", "right" }
local SURE = { up = true, down = true, accept = true, back = true } -- in a vehicle the others are also what the triggers are for the game
local clock, alone = 0, {}

local function down(name)
    local ok, on = pcall(vise.input.pad_is_down, name)
    return ok and on == true
end

local function own(action, name)
    if down(name) then
        return true
    end
    local axis = AXES[action]
    if axis == nil or vise.input.pad_axis == nil then
        return false
    end
    local ok, v = pcall(vise.input.pad_axis, axis[1])
    if not ok or type(v) ~= "number" or v * axis[2] <= 0.6 then
        return false
    end
    local fine, other = pcall(vise.input.pad_axis, axis[1] == "LX" and "LY" or "LX") -- held at a slant: only the stronger way counts
    other = fine and type(other) == "number" and math.abs(other) or 0
    return math.abs(v) > other or axis[1] == "LY" and math.abs(v) == other
end

-- readers: how the game is asked for each action. button: the controller button of a menu action that can be set.
function buttons.gate(readers, button)
    for action, read in pairs(table.clone(readers)) do
        local fixed = NAMES[action]
        if fixed ~= nil or button(action) ~= nil then
            readers[action] = function()
                local name = fixed or button(action)
                if fixed == nil and name ~= "X" and name ~= "Y" then
                    return read() -- only VISE is asked there already
                elseif own(action, name) then
                    if not buttons.sees then
                        buttons.sees = true
                        host.log("controls: VISE sees the controller, the game's names are not needed")
                    end
                    alone[action] = nil
                    return true
                elseif not buttons.sees then
                    return read()
                end
                -- Another controller that only the game sees: a real press lasts, an echo does not.
                if SURE[action] and read() then
                    alone[action] = alone[action] or clock
                    if clock - alone[action] > 0.4 then
                        buttons.sees, alone[action] = false, nil
                    end
                else
                    alone[action] = nil
                end
                return false
            end
        end
    end
end

-- A slow frame is not a held button, and a gap of a moment is not a new press.
local SLOW, GAP = 0.05, 0.045
local was, was_next, gap_held, gap_next, gap_age = {}, {}, {}, {}, {}
function buttons.poll(poll, dt)
    local s = host.Input.state
    clock = clock + dt
    for _, a in ipairs(WAYS) do
        was[a], was_next[a] = s.held[a], s.next_repeat[a]
    end
    poll(math.min(dt, SLOW))
    for _, a in ipairs(WAYS) do
        local now = s.held[a]
        if was[a] ~= nil and now == nil then
            gap_held[a], gap_next[a], gap_age[a] = was[a], was_next[a], 0
        elseif gap_age[a] ~= nil then
            gap_age[a] = gap_age[a] + dt
            if now ~= nil and gap_age[a] <= GAP and s.device == "pad" then
                s.pressed[a] = nil
                s.held[a], s.next_repeat[a] = gap_held[a] + math.min(dt, SLOW), gap_next[a]
            end
            if now ~= nil or gap_age[a] > GAP then
                gap_age[a] = nil
            end
        end
    end
end

-- What the D-pad does in the game, on foot and in a vehicle.
local CROSS = { "INPUT_PHONE", "INPUT_REVEAL_HUD", "INPUT_CHARACTER_WHEEL", "INPUT_INTERACT_OPTION1", "INPUT_INTERACT_OPTION2", "INPUT_PLAYER_MENU",
    "INPUT_DETONATE", "INPUT_VEH_HEADLIGHT" }
-- What the menu itself could be read from, for the game's own menus.
local MENU = { "INPUT_GAME_MENU_UP", "INPUT_GAME_MENU_DOWN", "INPUT_GAME_MENU_LEFT", "INPUT_GAME_MENU_RIGHT", "INPUT_GAME_MENU_ACCEPT", "INPUT_GAME_MENU_CANCEL",
    "INPUT_GAME_MENU_OPTION", "INPUT_GAME_MENU_TAB_LEFT", "INPUT_GAME_MENU_TAB_RIGHT", "INPUT_CELLPHONE_CANCEL" }
-- Not held back: walking, looking and the wheel (they are no buttons of the menu), the pedals while it rolls, and the pause menu.
local KEEP = { INPUT_FRONTEND_PAUSE = true, INPUT_VEH_ACCELERATE = true, INPUT_VEH_BRAKE = true }
local left = 0 -- ticks to go once the menu has closed
local all, needed, cross = nil, nil, nil -- needed: a controller that only the game sees is read by these

-- PAD::DISABLE_CONTROL_ACTION, by its number: this runs a few hundred times a tick.
local function each(call, list, related)
    for _, id in ipairs(list) do
        call("0xF863094301664992", "i32,u32,b->", 0, id, related)
        call("0xF863094301664992", "i32,u32,b->", 2, id, related)
    end
end
local function off(list, related)
    local ok, why = pcall(each, host.call, list, related)
    if not ok and not buttons.failed then
        buttons.failed = true
        host.log("controls: the game's buttons can't be held back: " .. tostring(why))
    end
end

local function build()
    if all == nil then
        all, needed, cross = {}, {}, {}
        local seen, reads = {}, {}
        for _, name in pairs(host.read) do
            reads[name] = true
        end
        for _, list in ipairs({ CROSS, MENU, host.foot, host.car, host.read, host.wide, host.probe }) do
            for _, name in pairs(list) do
                if not seen[name] and not KEEP[name] then
                    seen[name] = true
                    local menu = reads[name] or string.find(name, "^INPUT_FRONTEND_") or string.find(name, "^INPUT_SCRIPT_") or string.find(name, "^INPUT_GAME_MENU_")
                    table.insert(menu and needed or all, vise.joaat(name))
                end
            end
        end
        for i, name in ipairs(CROSS) do
            cross[i] = vise.joaat(name)
        end
    end
end

function buttons.block()
    build()
    off(all, false)
    if buttons.sees or buttons.typing or left > 0 and not host.busy() then
        off(needed, false)
        off(cross, true) -- and what else is on the same button
    end
end

-- The D-pad only, while the stick of a shortcut is held in.
function buttons.block_cross()
    build()
    off(cross, false)
end

-- After the menu has closed: until everything is let go, and two ticks more, the press that closed it is not the game's.
local PADS = { "DPAD_UP", "DPAD_DOWN", "DPAD_LEFT", "DPAD_RIGHT", "A", "B", "X", "Y", "LB", "RB", "LS", "RS", "BACK" }
local still = nil -- what was down when it closed. Pressed after that, a button is the game's again
local function key_down(key)
    local ok, on = pcall(vise.input.is_down, key)
    return ok and on == true
end
function buttons.after(open, keys)
    if open then
        left, still = 3, nil
        return
    elseif left <= 0 then
        return
    end
    if still == nil then
        still = {}
        for _, name in ipairs(PADS) do
            still[name] = down(name) and down or nil
        end
        for _, key in pairs(keys) do
            still[key] = still[key] or key_down(key) and key_down or nil
        end
    end
    left = left - 1
    for name, is in pairs(still) do
        if is(name) then
            left = 3
        else
            still[name] = nil
        end
    end
    buttons.block()
end

-- Which device is in use, also while the menu is closed: what is drawn on the open map goes by it, and scripts stand still
-- there. A key can reach the game as a button too: the controller only counts a moment after the last key.
local KEYS = { "W", "A", "S", "D", "E", "F", "M", "Q", "UP", "DOWN", "LEFT", "RIGHT", "RETURN", "SPACE", "ESCAPE", "TAB", "SHIFT", "CTRL", "MOUSE1", "MOUSE2" }
local PAD_ALL = { "DPAD_UP", "DPAD_DOWN", "DPAD_LEFT", "DPAD_RIGHT", "A", "B", "X", "Y", "LB", "RB", "LS", "RS", "BACK", "START" }
local STICKS = { "LX", "LY", "RX", "RY", "LT", "RT" }
function buttons.any_key()
    for _, key in ipairs(KEYS) do
        if key_down(key) then
            return true
        end
    end
    return false
end
local key_age, look_age = 9, 0
function buttons.device(dt)
    key_age, look_age = key_age + dt, look_age + dt
    if look_age < 0.05 then
        return
    end
    look_age = 0
    if buttons.any_key() then
        key_age = 0
        host.Input.set_device("keyboard")
    elseif key_age > 0.3 and host.Input.device() ~= "pad" then
        local on = false
        for _, name in ipairs(PAD_ALL) do
            on = on or down(name)
        end
        for _, name in ipairs(STICKS) do
            local ok, v = pcall(vise.input.pad_axis, name)
            on = on or ok and type(v) == "number" and math.abs(v) > 0.4
        end
        if on then
            host.Input.set_device("pad")
        end
    end
end

function buttons.use(with)
    host = with
end

return buttons
