--!nonstrict
-- What is not shown: entries of an edition the player does not have, tools they do not have yet, and cheats they have not unlocked.
-- A hidden entry leaves cat.spots, which is what the menu, the map and the search go through. cat.every keeps the whole list for what
-- reads the game, and cat.off holds the numbers of the entries that count for nothing (hidden, or shown without being available).
-- Added for Leonida Collectibles. In plain Lua, for tests/test_veil.py.
local LETTERS = require("leonidacollectibles_letters")
local veil = { version = 0 }
local host = nil
local STEP = 16 -- as in leonidacollectibles_rows

-- The game's own unlocks, checked in the game on 31 December 2026 with the edition and the pack turned on and off. GTA+ was only seen locked.
-- Vehicles and weapons: the lists of the game's file stats_story000 that belong to each unlock.
local EDITIONS = {
    { unlock = 0xb8b5876a, need = "You can't collect this entry: it needs the *Ultimate Edition*, which isn't active in your game.", lists = { "wyman" }, ids = {
        "garage--3989--3006", "k-fbc312fd", "s-tropical-manchez", "s-preziosa-cheetah", "s-endurance-mamba-gt", "s-revival-kit-car", "s-axanthic-transgressor",
        "k-4a48c34c", "s-born-free-deviant", "s-typhoon-squalo", "k-599a84fe", "k-818f19bc", "k-bfab262",
        "m-deviant", "m-transgressor", "m-riataclassic", "m-wymankitcar", "g-revolver_long_default", "x-enduro", "x-buggy", "x-retrobuild", "x-squalo" } },
    { unlock = 0x8afa2756, need = "You can't collect this entry: it needs the *Vintage Vice City Pack*, which isn't active in your game.", lists = {}, ids = { "m-stanier55", "garage-1951-862" } },
    { unlock = 0x01bad7d5, need = "You can't collect this entry: it needs *GTA+*, which isn't active in your game.", lists = {}, ids = { "k-fdc63d86", "garage--671-1386" } },
}
local LISTS = { "vehicle", "weapon", "standout", "variant", "garage", "wyman", "equipment", "cheat" }
local STORY = 0xca39875f -- the last story mission is done
local of, of_list = {}, {} -- id -> its edition, list -> its edition
for _, e in ipairs(EDITIONS) do
    for _, id in ipairs(e.ids) do
        of[id] = e
    end
    for _, id in ipairs(e.lists) do
        of_list[id] = e
    end
end
-- Each cheat's unlock (round 5, cheats.tsv; the ids: Save Garage, GPL-3.0).
local CHEATS = {
    ["cheat-93c167e8"] = 0x7f287fc1, ["cheat-731194da"] = 0x1dbf68a3, ["cheat-eb403ceb"] = 0x008ed056, ["cheat-6ea8045f"] = 0xb4d6e48e,
    ["cheat-0c7d4ae2"] = 0x5469bc9c, ["cheat-1c461386"] = 0xc8ebd173, ["cheat-91a70a6b"] = 0x19129ec4, ["cheat-e29bc6d2"] = 0x469e81ec,
    ["cheat-33ac72c7"] = 0xaa4633e9, ["cheat-9a79a2b4"] = 0xd0a22d4c, ["cheat-25f5ca4f"] = 0xfde0f9ee, ["cheat-69ea7515"] = 0x9dee5781,
    ["cheat-ab40ebc9"] = 0x3adb11e6, ["cheat-45114a22"] = 0x813bb5b8, ["cheat-e7fb8d9d"] = 0x6f326b08, ["cheat-b47e7a74"] = 0x65f55e03,
    ["cheat-3ad12871"] = 0x92817186, ["cheat-4d256389"] = 0x64957d65, ["cheat-2185857e"] = 0xf57f51bf, ["cheat-7251a43b"] = 0x6c8e9cd4,
    ["cheat-357874b7"] = 0x56bb6e7c, ["cheat-9b29a915"] = 0x1e0527b4, ["cheat-03ace5ed"] = 0x8d026b8a, ["cheat-f01756a3"] = 0x139e9b12,
    ["cheat-d40c07aa"] = 0xb92c5887, ["cheat-69d73f42"] = 0xf0623e2a, ["cheat-fb6c7959"] = 0x2891bfcc, ["cheat-73049a44"] = 0xafbb1143,
    ["cheat-95e3faca"] = 0x17f89863, ["cheat-81b4c218"] = 0xd6b40416, ["cheat-cc6427bc"] = 0x298f1645, ["cheat-ce2b3393"] = 0x04d370a8,
    ["cheat-ccda9645"] = 0x2429a411, ["cheat-a976680f"] = 0x9cd9ebef, ["cheat-869e9aa8"] = 0x474db6d9, ["cheat-71d02e27"] = 0x26404ec9,
    ["cheat-5d5dc42e"] = 0xe13de1d8, ["cheat-fbd6b7fe"] = 0x6a5de5c5, ["cheat-d67c8051"] = 0xa7ad0fda, ["cheat-6ca2e622"] = 0xc6d9590b,
    ["cheat-c2737d73"] = 0xbb1b89c4, ["cheat-e9902a97"] = 0x0e0ac767, ["cheat-9896d0e2"] = 0x2f1e4968, ["cheat-d7c77713"] = 0xe117791c,
    ["cheat-6ae016a0"] = 0xd5998d92, ["cheat-676be3fa"] = 0x9b194b6f, ["cheat-95f34935"] = 0xd32171b5, ["cheat-c77c2c46"] = 0xa43f93f2,
    ["cheat-b0f97f25"] = 0xb5fe376f, ["cheat-9f3bdbaa"] = 0x7ec5c8ff, ["cheat-8194a05c"] = 0x90676c42, ["cheat-7f9c9c6c"] = 0x5b080184,
    ["cheat-6683ea3b"] = 0x6cd2a519, ["cheat-5428c585"] = 0x8053cbf3, ["cheat-1bb8d4be"] = 0x91e96f1e, ["cheat-38d30eda"] = 0x5b9e0288,
    ["cheat-54a75aa0"] = 0xbb75eddf, ["cheat-5ae6671e"] = 0xa8d04890, ["cheat-303291b7"] = 0xbb7eeded, ["cheat-4664be1b"] = 0x853f816f,
    ["cheat-fe29adb2"] = 0x980126f2, ["cheat-0bfc4957"] = 0xf1bbda66,
}
veil.CHEATS, veil.EDITIONS = CHEATS, EDITIONS

local story, keys = false, {}

-- with: set, found, lists by id, near (the list of all lists), L
function veil.use(with)
    host = with
end

local function edition(id, cat)
    return of[id] or cat ~= nil and of_list[cat] or nil
end
-- Not shown at all, by id. For the missables, which are no entries of a list.
function veil.gone(id, cat)
    local e = edition(id, cat)
    return e ~= nil and not e.owned and host.set.others ~= true
end
-- Shown, but it can't be collected: why. nil: it can.
function veil.need(id, cat)
    local e = edition(id, cat)
    return e ~= nil and not e.owned and e.need or nil
end

-- Marks the cheats the save has. ask(unlock): true, false, or nil when the game can't be asked.
function veil.cheats(ask)
    for id, unlock in pairs(CHEATS) do
        if ask(unlock) == true then
            host.found[id] = true
        end
    end
end

-- Looks again at what the player has. Without ask nothing is known, so all of it is hidden.
-- Gives back the lists that changed, by id, or nil. The caller draws them again.
function veil.look(ask)
    local before = {}
    for i, e in ipairs(EDITIONS) do
        before[i] = e.owned
        e.owned = ask ~= nil and ask(e.unlock) == true
    end
    story = ask ~= nil and ask(STORY) == true
    local set, found, changed = host.set, host.found, nil
    for i, e in ipairs(EDITIONS) do
        if before[i] ~= e.owned then
            changed = changed or {}
        end
    end
    if veil.others ~= set.others then
        veil.others, changed = set.others, changed or {}
    end
    local editions = changed ~= nil -- else nothing can be new in their lists
    for _, name in ipairs(LISTS) do
        local cat = host.lists[name]
        if cat ~= nil and (editions or name == "equipment" or name == "cheat") then
            local every = cat.every or cat.spots
            local spots, off, needs, less, key = {}, {}, nil, 0, {}
            for i, s in ipairs(every) do
                local hide, out = false, false
                if name == "equipment" then
                    hide = set.gear ~= true and not found[s[1] or s.id]
                elseif name == "cheat" then
                    hide = set.cheats ~= true and not (story and found[s[1] or s.id])
                    out = hide
                else
                    local id = s.id
                    local why = veil.need(id, name)
                    out = why ~= nil
                    hide = out and set.others ~= true
                    if out then
                        less = less + 1
                        needs = needs or {}
                        needs[id] = why
                    end
                end
                if hide then
                    key[#key + 1] = i
                else
                    spots[#spots + 1] = s
                end
                if out then
                    off[#off + 1] = (s[1] or 0) / STEP
                    key[#key + 1] = -i
                end
            end
            local now = table.concat(key, " ")
            if now ~= (keys[name] or "") then
                keys[name] = now
                changed = changed or {}
                changed[name] = true
                cat.whole = cat.whole or cat.total
                cat.every, cat.spots = every, #spots == #every and every or spots
                cat.off, cat.needs_too = #off > 0 and off or nil, needs
                cat.hides = #spots < #every
                -- one that is only shown keeps its number of entries: its line is an Extra and counts for nothing
                cat.total = of_list[name] ~= nil and cat.whole or cat.whole - less
                cat.less = less
            end
        end
    end
    if changed ~= nil then
        veil.version = veil.version + 1
    end
    return changed
end
-- Is this whole list hidden?
function veil.away(id)
    local e = of_list[id]
    return e ~= nil and not e.owned and host.set.others ~= true
end
function veil.owns(id) -- the edition a list needs
    local e = of_list[id]
    return e == nil or e.owned == true
end

-- Texts without the names of tools the player does not have. What is swapped is English: like the names of hidden missions, a text that
-- had one is put into the player's language again, and stays in English where that has no words for it.
local LATER = "a tool that you get later"
local TOOLS = {
    { "equip-cut-off-tool", { "Cut-Off Tool", "cutter tool", "cutting tool" }, { { "the cutter tool (Chapter 3)", LATER }, { "the cutter tool", LATER }, { "the cutting tool, which you get later in the story", LATER }, { "no Cut-Off Tool needed", "no tool needed" }, { "the Cut-Off Tool, which you get in chapter 3", LATER }, { "the Cut-Off Tool", LATER }, { "Cut-Off Tool", LATER } } },
    { "equip-key-cloner", { "Key Cloner", "key cloner" }, { { "the Key Cloner from chapter 3", LATER }, { "the Key Cloner, which comes later in the story", LATER }, { "the Key Cloner", LATER }, { "the key cloner", LATER }, { "Key Cloner", LATER } } },
    { "equip-metal-detector", { "metal detector", "Metal Detector" }, { { "the metal detector", LATER }, { "a metal detector", LATER }, { "Metal Detector", LATER } } },
    { "equip-dye-pack-jammer", { "Dye Pack Jammer" }, { { "the Dye Pack Jammer", LATER }, { "Dye Pack Jammer", LATER } } },
    { "equip-binoculars", { "binoculars" }, { { "binoculars or a sniper scope", "a sniper scope" } } },
}
veil.TOOLS = TOOLS
-- What comes out most often, here so that it gets translations. A text is put into the player's language sentence by sentence.
veil.SAID = { "You need a tool that you get later.", "Open it with a tool that you get later.", "Open them with a tool that you get later.",
    "Use a tool that you get later.", "Use a tool that you get later to find it.", "Dig it up with a tool that you get later.", "Open the containers with a tool that you get later.",
    "Study, hunt or photograph an animal to discover it. To study an animal, look at it through a sniper scope.",
    "Drive the blue Banshee out through the showroom window in the south of Vice City. You need a tool that you get later." }
function veil.knows(tool)
    return host.set.gear == true or host.found[tool] == true
end
local function swap(text, from, to)
    local at = 1
    while true do
        local a, b = string.find(text, from, at, true)
        if a == nil then
            return text
        end
        text = string.sub(text, 1, a - 1) .. to .. string.sub(text, b + 1)
        at = a + #to
    end
end
function veil.mask(text)
    for _, t in ipairs(TOOLS) do
        for _, word in ipairs(t[2]) do
            if string.find(text, word, 1, true) ~= nil and not veil.knows(t[1]) then
                text = LETTERS.plainly(text)
                for _, pair in ipairs(t[3]) do
                    text = swap(text, pair[1], pair[2])
                end
                break
            end
        end
    end
    return text
end

-- What the player can't do yet at a kind of robbery: a text, or nil. Only once the save was read.
local WARN = {
    payday = { "You can't do Payday Loan Jobs yet: you need the *Dye Pack Jammer*.", "You can't do Payday Loan Jobs yet: you need a tool that you get later." },
    bank = { "You can't complete Bank Jobs yet: you need the *Dye Pack Jammer*.", "You can't complete Bank Jobs yet: you need a tool that you get later." },
}
function veil.warn(id)
    local w, tools = WARN[id], host.lists.equipment
    if w == nil or tools == nil or tools.waiting or host.found["equip-dye-pack-jammer"] then
        return nil
    end
    return w[host.set.gear == true and 1 or 2]
end

return veil
