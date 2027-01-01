--!nonstrict
-- To a spot at once. Off unless the player turns it on in Settings. Added for Leonida Collectibles.
-- The place is loaded first and the player only then put there. The way it waits: VISE's own example, leonida_tour (MIT).
local teleport = { busy = false }
-- Where to land instead of at the entry itself. The beached whale: the game only puts it there when the player comes into its zone of 210 m from
-- outside. This is 265 m away, on the grass by the beach (seen in the game, 2026-12-31).
teleport.land = { ["m--7220-1467"] = { -7357.4, 1694.3, 1.2 } }
local job = nil
-- The net: a place with a wrong height can be below the ground, and the player falls out of the world. So whoever lands on foot is watched for a
-- moment. DEEP metres below where they were put, straight down and as fast as only a free fall is: back to where they came from.
-- Walking off an edge goes to the side, a jump comes back up, and water slows the fall down. A boat whose height we have too high is a real fall, but
-- it ends in the sea at 0. So near the sea the player also has to be below it, which costs a moment more.
local net = nil
local WATCH, DEEP, SIDE, FAST = 2.5, 3, 2.5, 5 -- seconds, metres, metres, metres per second
local NEAR_SEA, UNDER = 11, -2 -- metres: put there at less than this, back only from below that

local function call(name, how, ...)
    return pcall(vise.native.call, name, how, ...)
end
local function yes(name, how, ...)
    local ok, on = call(name, how, ...)
    return ok and on == true
end

local function at(who)
    local ok, x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", who, true)
    if ok and type(z) == "number" then
        return x, y, z
    end
    return nil
end

-- Not in a mission, a cutscene, a fade, a loading screen or while the game changes between the two. Returns why not.
function teleport.blocked()
    local ok, flag = pcall(function()
        return vise.gameui.mission_flag()
    end)
    if not ok or flag == nil then
        return "The game does not say if a mission is running, so this stays off."
    elseif flag == true then
        return "Not during a mission."
    end
    for _, name in ipairs({ "ANIMSCENE::_IS_CUTSCENE_PLAYING", "CAMERA::IS_SCREEN_FADED_OUT", "DLC::GET_IS_LOADING_SCREEN_ACTIVE", "STREAMING::IS_PLAYER_SWITCH_IN_PROGRESS" }) do
        if yes(name, "->b") then
            return "Not right now."
        end
    end
    return nil
end

local function finish()
    net = nil
    if job == nil then
        return
    end
    if yes("ENTITY::DOES_ENTITY_EXIST", "h->b", job.who) then
        call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", job.who, false)
    end
    if job.scene then
        call("STREAMING::LOAD_SCENE_STOP", "->")
    end
    call("STREAMING::CLEAR_FOCUS", "->")
    job, teleport.busy = nil, false
end
teleport.stop = finish

local function start()
    local j = job
    teleport.busy = true
    call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", j.who, true)
    call("STREAMING::SET_FOCUS_POS_AND_VEL", "v3,v3->", j.x, j.y, j.z, 0, 0, 0)
    if yes("STREAMING::IS_LOAD_SCENE_ACTIVE", "->b") then
        call("STREAMING::LOAD_SCENE_STOP", "->")
    end
    j.scene = yes("STREAMING::LOAD_SCENE_START_SPHERE", "v3,f32,i32->b", j.x, j.y, j.z, 60, 0)
    call("STREAMING::REQUEST_COLLISION_AT_COORD", "v3->", j.x, j.y, j.z)
end

-- Did the player fall through the ground? Then they are on the way back.
local function watch(dt)
    local n = net
    n.age = n.age + dt
    local x, y, z = at(n.who)
    if x == nil or n.age > WATCH then
        net = nil
        return
    end
    n.since = n.since + dt
    if n.since >= 0.1 then -- over a few ticks: a single one says little
        n.speed, n.z, n.since = (n.z - z) / n.since, z, 0
    end
    if math.abs(x - n.x) > SIDE or math.abs(y - n.y) > SIDE then
        net = nil
    elseif n.top - z > DEEP and n.speed > FAST and (n.top >= NEAR_SEA or z < UNDER) then
        net = nil
        local ok, ped = call("PLAYER::PLAYER_PED_ID", "->h")
        local ok2, car = call("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", n.who, false)
        if not ok or ped ~= n.who or ok2 and vise.native.handle_valid(car) or teleport.blocked() ~= nil then
            return
        end
        if job ~= nil then
            finish() -- it was still settling
        end
        job = { who = n.who, x = n.from[1], y = n.from[2], z = n.from[3], age = 0, ready = 0, done = n.done, scene = false, back = true }
        start()
        n.done(false, n.top - z)
    end
end

-- Returns why it can not, or nil when it is on its way. done(true or false): it is there, or it gave up. done(false, metres): it was there, but there is
-- no ground: the player fell that far and goes back. done(true, true): is back.
function teleport.go(x, y, z, done)
    local why = teleport.blocked()
    if why ~= nil or job ~= nil then
        return why or "Not right now."
    end
    local ok, ped = call("PLAYER::PLAYER_PED_ID", "->h")
    if not ok or not vise.native.handle_valid(ped) then
        return "Not right now."
    end
    local ok2, car = call("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", ped, false)
    local drives = ok2 and vise.native.handle_valid(car)
    job = { who = drives and car or ped, car = drives, x = x, y = y, z = z, age = 0, ready = 0, done = done, scene = false }
    net = nil
    local fx, fy, fz = at(ped)
    if fx ~= nil and not drives then
        job.from = { fx, fy, fz }
    end
    start()
    return nil
end

function teleport.tick(dt)
    if net ~= nil then
        watch(dt)
    end
    local j = job
    if j == nil then
        return
    end
    j.age = j.age + dt
    if j.there ~= nil then
        if j.age - j.there >= 0.75 then
            local n = net
            finish()
            net = n
            j.done(true, j.back)
        end
        return
    end
    local late = j.back and j.age > 6 -- on the way back it never gives up: where the player is now, there is nothing
    if not yes("ENTITY::DOES_ENTITY_EXIST", "h->b", j.who) or j.age > 12 and not late then
        finish() -- where the player was: without ground there it would be a fall
        j.done(false)
        return
    end
    call("STREAMING::REQUEST_COLLISION_AT_COORD", "v3->", j.x, j.y, j.z)
    local loaded = not j.scene or j.age > 6 or yes("STREAMING::IS_LOAD_SCENE_LOADED", "->b")
    if loaded and yes("ENTITY::HAS_COLLISION_LOADED_AROUND_POSITION", "v3->b", j.x, j.y, j.z) then
        j.ready = j.ready + 1
    else
        j.ready = 0
    end
    if (j.ready < 5 or j.age < 0.5) and not late then
        return
    end
    local top = j.z + (j.back and 0.1 or j.car and 1.2 or 1) -- back: the middle of the player, as the game gave it
    call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", j.who, j.x, j.y, top, false, false, false, 0)
    if j.car then
        call("VEHICLE::SET_VEHICLE_ON_GROUND_PROPERLY", "h,b,i32,b->b", j.who, true, 0, true)
    end
    call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", j.who, false)
    j.there = j.age
    if j.from ~= nil then
        net = { who = j.who, x = j.x, y = j.y, z = top, top = top, from = j.from, done = j.done, age = 0, since = 0, speed = 0 }
    end
end

return teleport
