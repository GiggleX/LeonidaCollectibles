--!nonstrict
-- Some lists are of things you do, not of things you collect: a race is done, a flamingo collected. The English text for each. Added for Leonida Collectibles.
local said = {}

local DOING = " mission task story trophy race trial challenge stunt jump base bridge knife range drone pool golf gym videogame dive sit hoop fishing"
    .. " stickup smash bank payday vault drivethru towatm safe safeb gang drug kitty waink tag art mural egg scoop kirk ocio "
local DONE = {
    ["Mark as collected?"] = "Mark as done?",
    ["Remove from Collected?"] = "Mark as not done?",
    ["Mark as collected"] = "Mark as done",
    ["Remove from Collected"] = "Mark as not done",
    ["Press again: yes, I collected it"] = "Press again: yes, it's done",
    ["To collect"] = "To do",
    ["Collected"] = "Done",
    ["collected"] = "done",
    ["All collected."] = "All done.",
    ["%d of %d collected. The collected ones are grey."] = "%d of %d done. The done ones are grey.",
    ["%d of %d collected. The collected ones are small and faded."] = "%d of %d done. The done ones are small and faded.",
    ["Automatically marks as collected"] = "Automatically marks as done",
    ["Automatically marked as collected"] = "Automatically marked as done",
    ["Collected in the mod"] = "Done in the mod",
    ["1 not marked as collected yet"] = "1 not marked as done yet",
    ["%d not marked as collected yet"] = "%d not marked as done yet",
    ["1 too many marked as collected"] = "1 too many marked as done",
    ["%d too many marked as collected"] = "%d too many marked as done",
    ["Mark the ones you have as collected: %s on an entry."] = "Mark the ones you did as done: %s on an entry.",
    ["Look through Collected and remove what you don't have."] = "Look through Done and remove what you haven't done.",
    ["%d more were collected before, and the game doesn't say which ones. Mark those yourself."] = "%d more were done before, and the game doesn't say which ones. Mark those yourself.",
    ["Group, %d of %d collected"] = "Group, %d of %d done",
}

-- list: its id, or nil for several lists at once.
function said.of(list, text)
    if list ~= nil and string.find(DOING, " " .. list .. " ", 1, true) ~= nil then
        return DONE[text] or text
    end
    return text
end

return said
