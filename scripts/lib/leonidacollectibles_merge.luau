--!strict
-- Which places may share an icon on the open map, and how close they have to be. Places of one list always may. These are the
-- lists that may do so together, each with a switch of its own, and how the distance is set.
local merge = {}

-- The switch, its name, whether it starts on, and its lists: none is in two of them.
local TOGETHER: { any } = {
    { "stunts", "Stunts", true, { "jump", "base", "bridge", "knife" }, "Combines stunt jumps, base jumps, bridges and knife flights." },
    { "animals", "Animals + Bret's Decks", true, { "animal", "deck" }, "Combines animals and the ones on Bret's target decks." },
    { "safes", "Safes", true, { "safe", "safeb" }, "Combines safes with a code and other safes." },
    { "clothes", "Clothing + Shoes", true, { "clothes", "shoes" }, "Combines clothing stores and shoe stores." },
    { "books", "Books + Book Swaps", true, { "book", "bookswap" }, "Combines magazines, books and book swaps." },
    { "fish", "Fish + Fishing Spots", false, { "fish", "fishing" }, "Combines fish species and fishing spots." },
    { "sea", "Sea Finds", false, { "underwater", "dive", "ocio", "doubloon", "bottle" }, "Combines underwater finds, dive sites, the Ocio wreck, doubloons and messages in a bottle." },
    { "art", "Street Art + Scans", false, { "art", "mural", "tag", "billboard", "waink" }, "Combines Ahol Street Art, 1010 murals, No Flusher tags, Peewees billboards and WAiNK locations." },
    { "crimes", "Robberies", false, { "stickup", "smash", "bank", "vault", "payday", "drivethru" }, "Combines everything you can rob: stores, banks, vaults, payday loans and drive-throughs." },
    { "gangs", "Gangs + Kitty Litter Labs", false, { "gang", "kitty" }, "Combines gang operations and Kitty Litter labs." },
    { "races", "Races + Trials", false, { "race", "trial", "drone" }, "Combines races, race challenges and drone trials." },
    { "games", "Games + Sports", false, { "arcade", "pool", "golf", "range", "hoop" }, "Combines arcade machines, pool, mini golf, shooting ranges and hoops." },
    { "cars", "Vehicles + Garages", false, { "standout", "wyman", "garage" }, "Combines vehicles and garages." },
    { "loot", "Loot Boxes + Packages", false, { "lootbox", "package" }, "Combines yellow loot boxes and hidden packages." },
    { "shops", "Shops & Services", false, { "salon", "food", "store", "fuel", "money", "leisure" }, "Combines all subcategories of Shops & Services." },
}
merge.TOGETHER = TOGETHER
local OVERLAP = 10 -- thousandths of the map's width: from there on icons cover each other
local NEEDED, TIDY = 1, 10 -- the two choices that are no distance

function merge.add(settings: { any })
    table.insert(settings, { id = "apart", name = "Combine Distance", start = 0, hint = "How close two markers of the same kind are on the map when they combine. The mod never uses more markers than the game has room for, also with the higher limit: if they would not fit, markers combine from further apart, and if that is not enough, related subcategories combine as well.", choices = {
        { 0, "Automatic", "Markers only combine when they would overlap, and from further apart where they would run out. It uses the room there is." },
        { 1, "Only when needed", "Every entry keeps its own marker, even where markers overlap. Markers only combine when the game has no room for more, and then only as many as it takes." },
        { 10, "Automatic, tidier", "Like Automatic, but the more subcategories you show, the earlier markers combine on the zoomed-out map." },
        { 5, "Small", "Markers may cover each other by half before they combine. The most markers." },
        { 20, "Medium", "Markers combine from about one and a half icon widths apart." },
        { 35, "Large", "Markers combine from about three icon widths apart." },
        { 60, "Very large", "Markers combine from about five icon widths apart. The tidiest map." } } })
    for _, t in ipairs(TOGETHER) do
        table.insert(settings, { id = "merge_" .. t[1], name = t[2], start = t[3], merged = true, icon = t[4][1], hint = t[5], choices = { { true, "On" }, { false, "Off" } } })
    end
end

-- For a new set of markers. kind: the list each one goes with, by its own; wider: the same with every switch on, for where the limit leaves no
-- other way; apart: how far, 0 only when needed; calm: earlier on the zoomed-out map; how: a text that changes when a setting does.
export type Now = { kind: { [string]: string }, wider: { [string]: string }, apart: number, calm: boolean, how: string }
function merge.now(set: { [string]: any }): Now
    local kind: { [string]: string }, wider: { [string]: string }, text = {}, {}, tostring(set.apart)
    for _, t in ipairs(TOGETHER) do
        local on = set["merge_" .. t[1]] == true
        text ..= if on then "+" else "-"
        for _, id in ipairs(t[4]) do
            wider[id] = t[4][1]
            if on then
                kind[id] = t[4][1]
            end
        end
    end
    local picked = set.apart
    local far = if picked == NEEDED then 0 elseif picked == TIDY or type(picked) ~= "number" or picked <= 0 then OVERLAP else picked
    return { kind = kind, wider = wider, apart = far, calm = picked == TIDY, how = text }
end
return merge
