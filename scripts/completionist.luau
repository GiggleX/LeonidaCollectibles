--!nonstrict
-- The mod is leonidacollectibles.luau now. This small file only takes the place of the old one, so that copying the mod by hand doesn't leave
-- two of them running, and hands over the ticks and settings kept under the old name (scripts/.data/completionist.json, which it never changes).
-- install.bat and update.bat move everything themselves and don't install this file. You can delete it once your ticks are in the menu.
-- Read by the update.bat of 1.2.2 and older, leave it like this: name = "Leonida Collectibles", fixed = true, icon = "book", value = "1.3.0"
local function tell(key: string, sub: any, value: any)
    if type(value) ~= "string" then
        vise.events.emit("leonidacollectibles_old_one", { key = key, sub = sub, value = value })
        return
    end
    for from = 1, math.max(1, #value), 2000 do -- VISE takes no long texts here
        vise.events.emit("leonidacollectibles_old_one", { key = key, sub = sub, value = string.sub(value, from, from + 1999), more = from > 1 })
    end
end
vise.events.on("leonidacollectibles_old", function()
    for _, key in ipairs(vise.storage.keys()) do
        local value = vise.storage.get(key)
        if type(value) == "table" then
            for sub, v in pairs(value) do
                tell(key, sub, v)
            end
        else
            tell(key, nil, value)
        end
    end
end)
