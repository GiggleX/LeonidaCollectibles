--!nonstrict
-- When the UI kit may ask for the game's font. VISE hands its own drawing layer the font only once, when a script first asks for it. Asked
-- before the layer is up, the layer never gets it, and the menu loses the game's button pictures. So the kit has to wait with its question
-- until the layer has called (or a minute has passed).
local free = { Draw = nil, layer = false, waited = 0 }

function free.tick(dt)
    if free.asked then
        return
    end
    local st = free.Draw.state
    if free.layer or free.waited >= 60 then
        free.asked = true
        st.look_asked = -math.huge
        vise.log("leonidacollectibles: menu: the game's font may load, VISE's layer is " .. (free.layer and "up" or "not there"))
    else
        free.waited = free.waited + dt
        st.look_asked = math.huge
    end
end

-- On every frame of VISE's layer.
function free.frame()
    free.layer = true
end

return free
