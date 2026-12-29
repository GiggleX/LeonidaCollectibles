--!nonstrict
-- The menu's writing. The game shows only 400 pieces a frame and every letter is one, so a full page used to lose
-- bars and shorten names. Here the letters keep their font and place, but VISE's own layer draws them: no limit there.
-- Until that layer has the font, the writing goes the old way (free.open stays false).
-- VISE hands its layer the font only once, when a script first asks for it. Asked before the layer is up, the layer
-- never gets it. So the kit has to wait with its question until the layer has called (or a minute has passed).
local free = { ready = false, open = false, Draw = nil, layer = false, waited = 0 }

local building, shown = {}, {}
local drew, told = false, false
local silent = 0 -- drawings of the menu since VISE's layer last called

-- Around one drawing of the menu.
function free.begin()
    drew = true
    silent = silent + 1
    local st = free.Draw.state
    free.open = free.ready and silent < 30 and st.backend == "game" and free.Draw.font_source() == "game"
    building = {}
    if not st.skipped then -- a second tick in one frame draws nothing: what is shown stays
        free.fresh = true
    end
end

function free.finish()
    if free.fresh then
        shown = building
        free.fresh = false
    end
    free.open = false
end

-- Like Draw.text, with the same answers.
function free.text(text, x, y, o)
    local Draw = free.Draw
    local st = Draw.state
    if not free.open or st.skipped or (o ~= nil and o.measure) then
        return Draw.text(text, x, y, o)
    end
    local backend, record, count = st.backend, st.record, st.count
    local got = {}
    st.backend, st.record = "record", got
    local ok, w, h = pcall(Draw.text, text, x, y, o)
    st.backend, st.record, st.count = backend, record, count
    if not ok then
        return Draw.text(text, x, y, o)
    end
    for _, p in ipairs(got) do
        if p[1] ~= "glyph" or p[10] ~= got[1][10] or (free.key ~= nil and p[10] ~= free.key) then
            return Draw.text(text, x, y, o) -- a letter the game's font does not have
        end
    end
    table.move(got, 1, #got, #building + 1, building)
    return w, h
end

-- On every tick, before the menu draws: a closed menu leaves nothing behind.
function free.tick(dt)
    if not free.asked then
        local st = free.Draw.state
        if free.layer or free.waited >= 60 then
            free.asked = true
            st.look_asked = -math.huge
            vise.log("leonidacollectibles: menu: the game's font may load, VISE's layer is " .. (if free.layer then "up" else "not there"))
        else
            free.waited = free.waited + dt
            st.look_asked = math.huge
        end
    end
    if not drew then
        shown = {}
    end
    drew = false
end

-- The old way: how long names may be. The same for every row picked, or they would change while moving.
local steady, least = nil, 0
function free.steady(page, long)
    if page ~= steady then
        steady, least = page, long
    end
    least = math.min(least, long)
    return least
end

-- On every frame of VISE's layer.
local function frame()
    local ui = vise.ui
    silent = 0
    free.layer = true
    if not drew and #shown == 0 or ui.draw_game_atlas == nil then
        return
    end
    if not free.ready then
        local atlas = vise.gameui.game_atlas()
        if type(atlas) ~= "table" then
            return
        end
        free.key = atlas.key
        free.ready = ui.draw_game_atlas(0, 0, 1, 1, 0, 0, 0.001, 0.001, 1, 1, 1, 0) == true -- the first tries load the font
        free.tries = (free.tries or 0) + 1
        if not free.ready and free.tries == 120 then
            vise.log("leonidacollectibles: menu: VISE's layer has no font, the writing stays within the game's limit")
        end
        if free.ready and not told then
            told = true
            vise.log("leonidacollectibles: menu: the writing is drawn without the game's limit")
        end
        return
    end
    local w, h = ui.viewport_size()
    if w < 100 or h < 100 then
        return
    end
    local sx, sy = w / free.Draw.state.width, h / 1080
    for _, p in ipairs(shown) do
        if not ui.draw_game_atlas(p[2] * sx, p[3] * sy, p[4] * sx, p[5] * sy, p[12], p[13], p[14], p[15], p[6] / 255, p[7] / 255, p[8] / 255, p[9]) then
            free.ready = false -- back to the old way with the next tick
            return
        end
    end
end

function free.frame()
    local ok, why = pcall(frame)
    if not ok then
        free.ready = false -- the writing goes the old way
        error(why)
    end
end

return free
