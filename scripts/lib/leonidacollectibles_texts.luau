-- The long texts: clues, which picture a spot has, the names of the clothes, the descriptions of the vehicles.
-- They are only needed one at a time, so they stay in the small script leonidacollectibles_map, which has memory of its own (BUILDING.md).
-- This script asks for one and has the answer at once. Without the small script they are loaded here.
-- In plain Lua, for the tests.

local texts = { asked = 0 }

local files = {}
local function file(name)
    if files[name] == nil then
        local ok, t = pcall(require, name)
        files[name] = ok and type(t) == "table" and t or {}
    end
    return files[name]
end
local function line_of(t, id)
    if t[id] ~= nil then
        return t[id]
    elseif t.text == nil then
        return nil
    end
    local _, at = string.find(t.text, "\n" .. id .. " ", 1, true)
    return at ~= nil and string.sub(t.text, at + 1, string.find(t.text, "\n", at, true) - 1) or nil
end

local held, names = nil, nil -- the names of one group of clothes, as a list
local own = {}
function own.clue(id)
    local c = line_of(file("leonidacollectibles_cards3"), id) or line_of(file("leonidacollectibles_cards1"), id) or line_of(file("leonidacollectibles_cards2"), id) -- 3 has the newer ones
    return c ~= nil and string.sub(c, 2) or nil
end
function own.picture(id) -- file, width, height
    return line_of(file("leonidacollectibles_pictures"), id)
end
function own.need(id) -- what a job wants, see leonidacollectibles_jobs
    return line_of(file("leonidacollectibles_needs"), id)
end
function own.piece(id, group) -- the number in its group
    if group ~= held then
        held, names = group, {}
        for name in string.gmatch(file("leonidacollectibles_stores_names")[group] or "", "[^\n]+") do
            names[#names + 1] = name
        end
    end
    return names[id]
end
-- Does this word fit? Numbers and short words only where a word begins: "3" is in "3 Hole", but not in "Jump 103".
function texts.fits(text, word)
    if #word >= 3 and string.find(word, "%D") ~= nil then
        return string.find(text, word, 1, true) ~= nil
    end
    local at = string.find(text, word, 1, true)
    while at ~= nil do
        if at == 1 or string.find(string.sub(text, at - 1, at - 1), "%w") == nil then
            return true
        end
        at = string.find(text, word, at + 1, true)
    end
    return false
end
local MOST = 12
function own.pieces(typed, group) -- the clothes of a group with all these words in their names: a line each, number and name
    local words, out, n = {}, {}, 0
    for w in string.gmatch(typed, "%S+") do
        words[#words + 1] = w
    end
    for name in string.gmatch(file("leonidacollectibles_stores_names")[group] or "", "[^\n]+") do
        n = n + 1
        local low, all = string.gsub(string.lower(name), "%-", " "), true
        for _, w in ipairs(words) do
            all = all and texts.fits(low, w)
        end
        if all then
            out[#out + 1] = n .. " " .. name
            if #out >= MOST then
                break
            end
        end
    end
    return table.concat(out, "\n")
end
function own.about(id, lang) -- the game's own words, taken out of the player's game by install.bat
    return file("leonidacollectibles_about_" .. lang)[id]
end

local cold = { "leonidacollectibles_needs", "leonidacollectibles_cards3", "leonidacollectibles_cards1", "leonidacollectibles_cards2", "leonidacollectibles_pictures", "leonidacollectibles_stores_names" }
function texts.warm()
    local name = table.remove(cold)
    if name ~= nil then
        file(name)
    end
end

-- In the small script: answers.
function texts.serve()
    for kind, find in pairs(own) do
        vise.events.on("leonidacollectibles_ask_" .. kind, function(what)
            local found = nil
            if type(what) == "table" then
                found = find(what.id, what.of)
            else
                found = find(what)
            end
            vise.events.emit("leonidacollectibles_answer", found or false)
        end)
    end
end

-- In the big one. kind: clue, picture, need, piece or about. of: the group or the language.
local answer = nil
local born = vise.perf ~= nil and vise.perf.now_ms() or 0
if vise.events ~= nil then
    vise.events.on("leonidacollectibles_answer", function(found)
        answer = found
    end)
end
local last = {} -- the last one of each kind: a menu asks for the same one on every frame
function texts.get(kind, id, of)
    local l = last[kind]
    if l ~= nil and l.id == id and l.of == of then
        return l.found
    end
    if vise.events ~= nil then
        answer = nil
        vise.events.emit("leonidacollectibles_ask_" .. kind, of ~= nil and { id = id, of = of } or id)
        texts.asked = texts.asked + 1
        if answer == nil and vise.perf.now_ms() - born < 8000 then
            return nil -- it may not run yet
        end
    end
    local found = answer
    if found == nil then
        found = own[kind](id, of)
    end
    answer = nil
    found = found ~= false and found or nil
    last[kind] = { id = id, of = of, found = found }
    return found
end

return texts
