-- Which safe was emptied just now. Added for Leonida Collectibles.
-- The game keeps no list of emptied safes that can be relied on, and a gang operation does not always count one. But it adds the money
-- to a total of its own, "earned from safes". When that total goes up, it is the safe the player stands at. If two safes could be
-- meant, nothing is marked, and the log says so. In plain Lua, for tests/test_emptied.py.
local emptied = {}
local host = nil

local STEP = 0.5 -- seconds between two looks
local REACH = 2.5 -- metres from a safe to the player who empties it
local CLEAR = 0.5 -- metres the closest one has to be closer than the next one
local SETTLE = 10 -- seconds after loading in which the total may still become that of another save

local wait, settle = 0, SETTLE
local total = nil

-- with: safes (lists of spots), money() -> the total or nil, player() -> x, y, z or nil, loading(), found, open(ids, from), log
function emptied.use(with)
    host = with
    emptied.reset()
end
-- Another save.
function emptied.reset()
    wait, settle, total = 0, SETTLE, nil
end

-- The safe the player is at. nil and true: more than one could be meant.
local function which(x, y, z)
    local best, at, next_at = nil, nil, nil
    for _, list in ipairs(host.safes) do
        for _, s in ipairs(list) do
            local dx, dy, dz = s.x - x, s.y - y, s.z - z
            if dx * dx + dy * dy <= REACH * REACH and math.abs(dz) <= REACH then
                local d = math.sqrt(dx * dx + dy * dy + dz * dz) -- with the height: some stand right above each other
                if at == nil or d < at then
                    best, at, next_at = s, d, at
                elseif next_at == nil or d < next_at then
                    next_at = d
                end
            end
        end
    end
    if next_at ~= nil and next_at - at < CLEAR then
        return nil, true
    end
    return best, false
end

function emptied.tick(dt)
    wait = wait - dt
    if wait > 0 then
        return
    end
    wait = STEP
    if host.loading() then
        settle, total = SETTLE, nil
        return
    end
    local now = host.money()
    if now == nil then
        return
    end
    if settle > 0 then
        settle, total = settle - STEP, now
        return
    end
    local before = total
    total = now
    if before == nil or now <= before then
        return
    end
    local x, y, z = host.player()
    if x == nil or z == nil then
        return
    end
    local safe, more = which(x, y, z)
    if safe == nil then
        host.log("emptied: money from a safe, but " .. (more and "more than one could be meant" or "none we know is here") .. string.format(", at %.1f %.1f %.1f", x, y, z))
    elseif not host.found[safe[1] or safe.id] then
        host.open({ safe.id }, "the safe itself: its money was taken")
    end
end

return emptied
