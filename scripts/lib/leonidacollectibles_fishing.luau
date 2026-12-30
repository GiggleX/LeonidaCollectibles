--!nonstrict
-- The 35 fishing spots, each made by the game for one kind of fish. Which ones were used, the game does not keep. So a spot is ticked when the game
-- counts one more catch while the player is there (fishing.tick), or by hand. Fish Species is another list, and nothing here touches it.
-- To take the automatic part out: fishing.tick and its call in tools/fishing.py.
local fishing = {}
local NEAR = 130 -- metres: the spots reach 100
local ALSO: { [string]: string } = {
    ["fishing--1164--5624"] = "Stoplight Parrotfish",
    ["fishing--2088-4516"] = "Candy Fish,Rock Sea Bass",
    ["fishing--4373-2486"] = "American Eel,Channel Catfish,Largemouth Bass,Redbreast Sunfish",
    ["fishing--2234-4606"] = "Channel Catfish",
    ["fishing--3845--5813"] = "Atlantic Thread Herring",
    ["fishing--3483--4750"] = "Channel Catfish,Redfin Pickerel",
    ["fishing--4216--3805"] = "Channel Catfish,Largemouth Bass",
    ["fishing--2518--6803"] = "Black Grouper,Bluestriped Grunt,Cobia,Green Moray Eel,Littlehead Porgy,Red Lionfish,Stoplight Parrotfish,Yellowtail Snapper",
    ["fishing--4933-8231"] = "Black Drum",
    ["fishing--2017-8855"] = "Striped Bass",
    ["fishing--8529--1382"] = "Yellowfin Tuna",
} -- made by tools/fishing.py: what else lives there

-- "Also here: ..." for a card, or nil.
function fishing.also(id: string, L: (string) -> string): string?
    local names = ALSO[id]
    if names == nil then
        return nil
    end
    local out = {}
    for one in string.gmatch(names, "[^,]+") do
        table.insert(out, L(one))
    end
    return string.format(L("Also here: %s"), table.concat(out, ", "))
end

local at, caught = nil, 0 -- the spot the player is at, and the catches when last looked
-- with: spots, fish (the list of kinds), found, count(code) of a kind, pos() or nil, tick(spot), log. Every 5 seconds.
function fishing.tick(with: any)
    local x, y = with.pos()
    local here, best = nil, NEAR * NEAR
    if x ~= nil then
        for _, s in ipairs(with.spots) do
            local d = (s.x - x) ^ 2 + (s.y - y) ^ 2
            if d < best then
                here, best = s, d
            end
        end
    end
    if here == nil or with.found[here.id] then
        at = nil
        return
    end
    local n = 0
    for _, s in ipairs(with.fish) do
        for _, code in ipairs(with.keys(s)) do
            n += with.count(code)
        end
    end
    local more = n - caught
    if at == here and more >= 1 and more <= 5 then -- more than that is another save
        with.log("fishing spot " .. here.id .. " ticked: a catch was counted here")
        with.tick(here)
    end
    at, caught = here, n
end

return fishing
