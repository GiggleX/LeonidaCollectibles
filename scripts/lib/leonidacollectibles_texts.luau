-- The long texts: clues, which picture a spot has, the names of the clothes, the descriptions of the vehicles, the language of the menu.
-- They are only needed one at a time, so they stay in the small script leonidacollectibles_map, which has memory of its own (BUILDING.md).
-- This script asks for one and has the answer at once. Without the small script they are loaded here.
-- In plain Lua, for the tests.

local LETTERS = require("leonidacollectibles_letters")
local WORDS = require("leonidacollectibles_words")
local NAMES = require("leonidacollectibles_names")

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

-- "Security: High; Take value: $100" in a clue: the menu finds these by their English names and translates the name itself.
local FACTS = { Gang = true, Security = true, ["Take value"] = true, ["Key valuables"] = true, Robbery = true }
local function parts_of(text)
    local out = {}
    for part in string.gmatch(text .. ";", "%s*([^;]*);") do
        out[#out + 1] = part
    end
    return out
end
local function with_facts(english, mine)
    local a, b = parts_of(english), parts_of(mine)
    if #a < 2 or #a ~= #b then
        return mine
    end
    for i, part in ipairs(a) do
        local name = string.match(part, "^([A-Z][%a ]+): ")
        local at = name ~= nil and FACTS[name] and string.find(b[i], ":", 1, true) or nil
        if at ~= nil then
            b[i] = name .. ": " .. string.match(string.sub(b[i], at + 1), "^%s*(.*)$")
        end
    end
    return table.concat(b, "; ")
end

-- A piece of clothing: the game's own name, or else the translation, or the English one.
local wide = false -- can everything be drawn now, Chinese too?
local function piece_name(english, group, n)
    local s = NAMES.mode ~= nil and NAMES.of(group * 10000 + n) or nil
    if s == true then
        return english
    end
    local ours = WORDS.of(english)
    return s ~= nil and (wide or not NAMES.far(s)) and NAMES.whole(s, ours) or ours
end
local held, names = nil, nil -- the names of one group of clothes, as a list
local own = {}
function own.clue(id)
    local c = line_of(file("leonidacollectibles_cards3"), id) or line_of(file("leonidacollectibles_cards1"), id) or line_of(file("leonidacollectibles_cards2"), id) -- 3 has the newer ones
    local say, how = NAMES.told(id) -- the game's own description, in the game's language
    if say ~= nil and (how == "m" or NAMES.far(say) and not wide) then
        say = nil
    elseif say ~= nil and string.find(how, "c", 1, true) ~= nil then
        say = WORDS.of("Challenge") .. ": " .. say
    end
    if say ~= nil and string.find(how, "n", 1, true) ~= nil then
        return say .. "\1\2" -- instead of the note
    elseif c == nil then
        return nil
    end
    local english = string.sub(c, 2)
    local mine = WORDS.of(english)
    mine = mine ~= english and with_facts(english, mine) or english
    if say ~= nil then -- it takes the place of the first part, before "; Security: High"
        local rest = string.find(mine, "; ", 1, true)
        mine = say .. (rest ~= nil and string.sub(mine, rest) or "")
    end
    return mine ~= english and mine .. "\1" .. english or english -- the English one is needed too: names of hidden missions are found in it
end
function own.official(id) -- which part of its texts is the game's own description: "c" the clue, "n" the note. false: none
    local s = line_of(file("leonidacollectibles_official"), id)
    return s ~= nil and string.sub(s, -1) or false
end
function own.unique(id) -- the parts of a standout car or a weapon variant that no shop sells
    return line_of(file("leonidacollectibles_unique"), id)
end
function own.picture(id) -- file, width, height
    return line_of(file("leonidacollectibles_pictures"), id)
end
function own.icon(list) -- its drawing for the map, 2 KB
    return file("leonidacollectibles_icons")[list]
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
    return names[id] ~= nil and piece_name(names[id], group, id) or nil
end
-- Which piece of clothing has this code of the game? 10,000 times the number of its group, and its number in there.
function own.code(hash)
    local code = string.format("%08x", hash)
    for g, text in ipairs(file("leonidacollectibles_stores_codes")) do
        local at = string.find(text, code, 1, true)
        while at ~= nil do
            if at % 8 == 1 then
                return g * 10000 + (at + 7) / 8
            end
            at = string.find(text, code, at + 1, true)
        end
    end
    return nil
end
-- Does this word fit? Numbers and short words only where a word begins: "3" is in "3 Hole", but not in "Jump 103".
local whole_word, long = nil, false -- the last word looked for: thousands of texts are looked through for the same few
function texts.fits(text, word)
    if word ~= whole_word then
        whole_word, long = word, string.find(word, "%D") ~= nil and (LETTERS.count(word) >= 3 or string.byte(word) >= 224) -- 224: letters that are half a word
    end
    if long then
        return string.find(text, word, 1, true) ~= nil
    end
    local at = string.find(text, word, 1, true)
    while at ~= nil do
        if at == 1 or string.find(string.sub(text, at - 1, at - 1), "[%w\x80-\xFF]") == nil then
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
        local mine, too = piece_name(name, group, n), false -- found in the translation or in English
        for _, w in ipairs(words) do
            all = all and texts.fits(low, w)
        end
        if not all and mine ~= name then
            local small = string.gsub(LETTERS.plain(mine), "%-", " ")
            too = true
            for _, w in ipairs(words) do
                too = too and texts.fits(small, w)
            end
        end
        if all or too then
            out[#out + 1] = n .. " " .. mine
            if #out >= MOST then
                break
            end
        end
    end
    return table.concat(out, "\n")
end
function own.about(id, lang) -- the game's own words, taken out of the player's game by install.bat
    local s = NAMES.about(id)
    if s ~= nil and (wide or not NAMES.far(s)) then
        return s
    end
    return file("leonidacollectibles_about_" .. lang)[id]
end
-- The language with this code. "wait": a part of it was read, ask again. "menu": the menu's texts are read, ask again for the rest.
-- "ready": all of it is read. false: there is none, or no room for it.
function own.lang(code)
    if code == "test?" then -- did a translator put a file there to try?
        return WORDS.there("test")
    end
    if WORDS.code ~= code and gcinfo() > 10000 then -- every language tried stays in memory until the scripts start anew
        vise.log("leonidacollectibles: no room for " .. code .. ", restart the game to change the language")
        return false
    elseif WORDS.code ~= code and not WORDS.start(code) then
        WORDS.code = nil
        vise.log("leonidacollectibles: no texts in " .. code)
        return false
    end
    if WORDS.done then
        return "ready"
    elseif WORDS.step(200) then
        vise.log("leonidacollectibles: " .. WORDS.n .. " texts in " .. code)
        for i = 1, math.min(#WORDS.bad, 10) do
            vise.log("leonidacollectibles: " .. code .. ", left out: " .. WORDS.bad[i])
        end
        return "ready"
    end
    return WORDS.menu and "menu" or "wait"
end
function own.show(on) -- can the language be drawn now? Otherwise the long texts are in English too
    WORDS.show = on
    return true
end
function own.word(english) -- true: no language was read here
    if WORDS.code == nil or not WORDS.menu then
        return true
    end
    return WORDS.get(english)
end
function own.words(list) -- many at once: the same list with the translations, false where there is none
    if WORDS.code == nil or not WORDS.menu then
        return true
    end
    for i, english in ipairs(list) do
        list[i] = WORDS.get(english) or false
    end
    return list
end

-- The game's own names (leonidacollectibles_names). what: "en" or "game", the language the game is in; with "+" while everything can be drawn.
-- "wait": not read yet. Otherwise a number: another one, and there are more names.
function own.names(what)
    wide = string.sub(what, -1) == "+"
    return NAMES.use((string.gsub(what, "%+", "")))
end
function own.told(ids) -- many at once: the game's descriptions of these missions and tasks, by their codes
    local out = {}
    for i, id in ipairs(ids) do
        local s = NAMES.told(id)
        out[i] = s ~= nil and (wide or not NAMES.far(s)) and s or false
    end
    return out
end
function own.game(ids) -- many at once: the names of these entries, true: the English one, false: none
    local out = {}
    for i, id in ipairs(ids) do
        out[i] = NAMES.of(id) or false
    end
    return out
end

local cold = { "leonidacollectibles_icons", "leonidacollectibles_needs", "leonidacollectibles_cards3", "leonidacollectibles_cards1", "leonidacollectibles_cards2", "leonidacollectibles_pictures", "leonidacollectibles_stores_codes", "leonidacollectibles_stores_names" }
function texts.warm(dt)
    NAMES.step(dt)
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
            if type(what) == "table" and what[1] == nil then
                found = find(what.id, what.of)
            else
                found = find(what)
            end
            vise.events.emit("leonidacollectibles_answer", found or false)
        end)
    end
end

-- In the big one. kind: clue, unique, picture, icon, need, piece, code, about, lang, show, word, words, names, told or game. of: the group or the language.
local answer = nil
local born = vise.perf ~= nil and vise.perf.now_ms() or 0
if vise.events ~= nil then
    vise.events.on("leonidacollectibles_answer", function(found)
        answer = found
    end)
end
-- The answer as it is, not kept. nil: the small script may not run yet.
function texts.ask(kind, id, of)
    if vise.events ~= nil then
        answer = nil
        vise.events.emit("leonidacollectibles_ask_" .. kind, of ~= nil and { id = id, of = of } or id)
        texts.asked = texts.asked + 1
        if answer == nil and vise.perf.now_ms() - born < 8000 then
            return nil
        end
    end
    local found = answer
    if found == nil then
        found = own[kind](id, of) or false
    end
    answer = nil
    return found
end
function texts.forget() -- another language
    texts.last = {}
end
texts.last = {} -- the last one of each kind: a menu asks for the same one on every frame
function texts.get(kind, id, of)
    local l = texts.last[kind]
    if l ~= nil and l.id == id and l.of == of then
        return l.found
    end
    local found = texts.ask(kind, id, of)
    if found == nil then
        return nil
    end
    found = found or nil
    texts.last[kind] = { id = id, of = of, found = found }
    return found
end

return texts
