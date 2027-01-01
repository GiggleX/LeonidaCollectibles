-- A colour of one's own, written as six digits (#FF8800). On a keyboard they are typed, on a controller the D-pad picks a digit and
-- changes it. There are always six, so what is there is a colour at any time. Added for Leonida Collectibles.
local hex = { on = false, at = 1, digits = {} }

local DIGITS, INPUT, KEYS = "0123456789ABCDEF", nil, {}
for n = 1, 16 do
    local d = string.sub(DIGITS, n, n)
    table.insert(KEYS, { d, d })
    if n <= 10 then
        table.insert(KEYS, { "NUMPAD" .. d, d })
    end
end
local known = {} -- the same table for the same colour: who keeps one sees by that whether it changed
local last, held = false, {}

function hex.is(what)
    return type(what) == "string" and #what == 7 and string.match(what, "^#%x%x%x%x%x%x$") ~= nil
end
function hex.rgb(what) -- red, green, blue and how solid
    if known[what] == nil then
        local c = { 0, 0, 0, 1 }
        for i = 1, 3 do
            c[i] = tonumber(string.sub(what, i * 2, i * 2 + 1), 16)
        end
        known[what] = c
    end
    return known[what]
end
function hex.of(c)
    return string.format("#%02X%02X%02X", c[1], c[2], c[3])
end
function hex.value()
    return "#" .. table.concat(hex.digits)
end

function hex.start(from, input)
    INPUT = input
    hex.on, hex.at, last, held = true, 1, false, {}
    for i = 1, 6 do
        hex.digits[i] = string.upper(string.sub(from, i + 1, i + 1))
    end
    for _, k in ipairs(KEYS) do -- a key that is held as it opens counts only once it was let go
        local ok, down = pcall(vise.input.is_down, k[1])
        held[k[1]] = ok and down == true or nil
    end
end
function hex.stop()
    hex.on = false
end
-- Are its letters keys of the keyboard now? Nothing else may use them then.
function hex.typing()
    return hex.on and INPUT.device() ~= "pad"
end
function hex.go(n)
    hex.at, last = n, false
end
function hex.turn(by)
    local now = string.find(DIGITS, hex.digits[hex.at], 1, true)
    now = (now - 1 + by) % 16 + 1
    hex.digits[hex.at], last = string.sub(DIGITS, now, now), false
end

-- On every tick: "done", "out", or nil while it goes on.
function hex.tick()
    for _, k in ipairs(KEYS) do
        local ok, hit = pcall(vise.input.just_pressed, k[1])
        if held[k[1]] then
            local ok2, down = pcall(vise.input.is_down, k[1])
            held[k[1]] = ok2 and down == true or nil
        elseif ok and hit == true then
            hex.digits[hex.at] = k[2]
            last = hex.at == 6
            hex.at = math.min(6, hex.at + 1)
            INPUT.set_device("keyboard")
            return nil
        end
    end
    if INPUT.pressed("left") then
        hex.go((hex.at - 2) % 6 + 1)
    elseif INPUT.pressed("right") then
        hex.go(hex.at % 6 + 1)
    elseif INPUT.pressed("up") then
        hex.turn(1)
    elseif INPUT.pressed("down") then
        hex.turn(-1)
    elseif INPUT.pressed("accept") then
        return "done"
    elseif INPUT.pressed("back") then
        if INPUT.device() == "pad" or hex.at == 1 then
            return "out"
        elseif last then -- the last digit was typed just now: that one again
            last = false
        else
            hex.at = hex.at - 1
        end
    end
    return nil
end

return hex
