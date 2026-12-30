--!nonstrict
-- The higher limit for map markers (experimental, off by default). The mod's add-on raises it while the game starts and keeps the switch itself,
-- one for each launcher: nothing of it is saved here. This is the script's half: it hears what the limit is, shows the switch in the settings
-- and says it when the add-on had to switch it off. Events: PROTOCOL.md of the add-on, "Higher marker limit".
local limit = { state = nil } -- state: what the add-on said last. Nil: no add-on, or one that can't do it
local NAME, MOST = "leonida_collectibles:", 3100 -- MOST: tested in the game, it crashes from about 3,330 on
local host = nil
local news = nil

function limit.on()
    return limit.state ~= nil and limit.state.on == true
end
-- What there is to know about it now, for the settings. Nil: nothing.
function limit.say()
    local p, L = limit.state, host.L
    if p == nil then
        return L("This needs the newest version of the mod's add-on. It is missing or blocked, or the game has another version.")
    elseif p.raised == true then
        return L("Active: up to 3,100 map markers.")
    elseif p.why == "file" then
        return L("The add-on can't save this switch. Check that its folder can be written to.")
    elseif p.why == "early" then
        return L("VISE's setting enable_plugin_watch has to be off for this.")
    elseif p.why == "late" or p.why == "other" then
        return L("The limit could not be raised on this launcher. The map markers work as without it.")
    elseif p.restart == true then
        return L("Restart the game to use it.")
    end
    return nil
end
-- The switch was used.
function limit.flip()
    local want = not limit.on()
    if limit.state == nil then
        host.tell(limit.say())
        return
    end
    host.events.emit(NAME .. "limit_set", { on = want }) -- the answer comes inside this call
    if limit.on() ~= want then
        host.tell(host.L("The add-on can't save this switch. Check that its folder can be written to."))
    elseif want then
        host.tell(limit.say())
    end
end

-- with: events, log, L, tell (shows a message), row (its setting), all (called with how many markers there may be in the game altogether)
function limit.use(with)
    host = with
    if with.row ~= nil then -- not a setting of the mod's own: these take the place of its value
        with.row.now, with.row.say, with.row.flip = limit.on, limit.say, limit.flip
        with.row.off = function()
            return limit.state == nil
        end
    end
    with.events.on(NAME .. "limit", function(p)
        if type(p) ~= "table" or type(p.all) ~= "number" or p.all ~= p.all then
            return
        end
        limit.state = p
        local all = math.floor(math.max(1000, math.min(p.all, MOST)))
        with.log(string.format("marker limit: all %d, raised %s, on %s, restart %s, why %s", all, tostring(p.raised == true), tostring(p.on == true), tostring(p.restart == true),
            if type(p.why) == "string" and p.why ~= "" then p.why else "-"))
        if p.news == true then
            news = p.why
        end
        with.all(all)
    end)
end
-- Now and then, once messages can be read: the add-on switched it off at this start.
function limit.tell()
    local why = news
    news = nil
    if why == "crash" then
        host.tell(host.L("The game crashed while the higher map marker limit was in use, so it is switched off now. The crash may have had another cause. You can switch it on again in Settings."))
    elseif why == "start" then
        host.tell(host.L("The last start with the higher map marker limit did not get into the game, so it is switched off now. You can switch it on again in Settings."))
    end
end

return limit
