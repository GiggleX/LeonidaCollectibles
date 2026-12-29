--!nonstrict
-- To a spot at once. Off unless the player turns it on in Settings. Added for Leonida Collectibles.
-- The place is loaded first and the player only then put there. The way it waits: VISE's own example, leonida_tour (MIT).
local teleport = { busy = false }
local job = nil

local function call(name, how, ...)
    return pcall(vise.native.call, name, how, ...)
end
local function yes(name, how, ...)
    local ok, on = call(name, how, ...)
    return ok and on == true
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

-- Returns why it can not, or nil when it is on its way. done(true or false): it is there, or it gave up.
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
    teleport.busy = true
    call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", job.who, true)
    call("STREAMING::SET_FOCUS_POS_AND_VEL", "v3,v3->", x, y, z, 0, 0, 0)
    if yes("STREAMING::IS_LOAD_SCENE_ACTIVE", "->b") then
        call("STREAMING::LOAD_SCENE_STOP", "->")
    end
    job.scene = yes("STREAMING::LOAD_SCENE_START_SPHERE", "v3,f32,i32->b", x, y, z, 60, 0)
    call("STREAMING::REQUEST_COLLISION_AT_COORD", "v3->", x, y, z)
    return nil
end

function teleport.tick(dt)
    local j = job
    if j == nil then
        return
    end
    j.age = j.age + dt
    if j.there ~= nil then
        if j.age - j.there >= 0.75 then
            finish()
            j.done(true)
        end
        return
    end
    if not yes("ENTITY::DOES_ENTITY_EXIST", "h->b", j.who) or j.age > 12 then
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
    if j.ready < 5 or j.age < 0.5 then
        return
    end
    call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", j.who, j.x, j.y, j.z + (j.car and 1.2 or 1), false, false, false, 0)
    if j.car then
        call("VEHICLE::SET_VEHICLE_ON_GROUND_PROPERLY", "h,b,i32,b->b", j.who, true, 0, true)
    end
    call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", j.who, false)
    j.there = j.age
end

return teleport
