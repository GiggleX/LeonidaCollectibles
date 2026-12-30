-- The menu's texts in the language picked. The language itself is kept by the small script (leonidacollectibles_words): this one
-- asks for a text when it is first shown, and keeps only those. Until the language is read, everything is in English.
-- In plain Lua, for the tests.

local TEXTS = require("leonidacollectibles_texts")
local LETTERS = require("leonidacollectibles_letters")
local LANGS = require("leonidacollectibles_langs")
local LAYER = require("leonidacollectibles_layer")
local NAMES = require("leonidacollectibles_names")

local speak = { id = "en", ready = true, rev = 0 } -- rev: another one, and texts kept elsewhere are old
local MOST = 400 -- texts kept
local kept, n = {}, 0 -- English = translation, or false: there is none
local all, showing = true, nil -- all: the long texts are read too. showing: what the small script was told
local due = nil -- seconds until the language is read
local script = nil -- the letters of the language: nil for Latin, "cyrillic" or "other"

speak.WHY = "This language only shows correctly while the mod's add-on draws the menu. If the menu stays in English: set frame_gen_compat to safe in vise.ini and restart the game. That setting also counts for other mods."
-- What Settings offers after the first ones.
function speak.choices(out)
    for _, l in ipairs(LANGS) do
        out[#out + 1] = { l[1], l[2], l[4] == "other" and speak.WHY or nil }
    end
    return out
end
-- The language for the game's own one. The game gives the hash of its code, as a signed number.
function speak.of_game(number)
    local function is(code)
        for _, one in ipairs({ code, (string.gsub(code, "-", "_", 1)) }) do
            local hash = vise.joaat(one)
            if hash == number or hash == number + 4294967296 then
                return true
            end
        end
        return false
    end
    speak.game = (is("en") or is("en-us") or is("en-gb")) and "en" or "game"
    for _, l in ipairs(LANGS) do
        if l[4] ~= "other" then
            if is(l[1]) or is(l[1] .. "-" .. l[1]) then
                return l[1]
            end
            for _, one in ipairs(l[3] or {}) do
                if is(one) then
                    return l[1]
                end
            end
        end
    end
    return "en"
end

function speak.use(id)
    speak.id, speak.ready, speak.rev = id, id == "en", speak.rev + 1
    LETTERS.turkish, script = id == "tr", nil
    for _, l in ipairs(LANGS) do
        script = l[1] == id and l[4] or script
    end
    kept, n = {}, 0
    all = id == "en"
    due = due ~= nil and 1 or 0 -- the first one at once
end
-- Did a translator put a file there to try? nil: not known yet.
function speak.test()
    return TEXTS.ask("lang", "test?")
end
local function quiet() -- in English, for now
    return speak.id == "en" or not speak.ready or script == "other" and not LAYER.mine
end
local function anew()
    if TEXTS.ask("show", not quiet()) ~= nil then
        showing = not quiet()
    end
    kept, n = {}, 0
    speak.rev = speak.rev + 1
    TEXTS.forget()
    return true
end
-- Every tick. True when texts have to be shown anew: the menu's are there, later the long ones, or the language can be drawn now.
function speak.tick(dt)
    if speak.ready and all then
        return showing ~= not quiet() and anew()
    elseif due > 0 then
        due = due - (dt or 0)
        return false -- the player may still be choosing
    end
    local got = TEXTS.ask("lang", speak.id) -- nil: nobody answers yet. "wait": it is being read.
    if got == nil or got == "wait" or got == "menu" and speak.ready then
        return false
    end
    speak.ready, all = true, got ~= "menu"
    if got == false then -- no file for it
        speak.id = "en"
    end
    return anew()
end

local function ask(s)
    local got = TEXTS.ask("word", s)
    if got == true then -- the small script started anew, without its language
        speak.ready = false
        return nil
    end
    return got or false
end
local find
-- A text the mod puts together while it runs has no line of its own in a language file. Its parts have: with %d for the numbers
-- ("closes in %d"), sentence by sentence, with or without its full stop, and the closest store without its name. All of it or nothing: half a sentence helps nobody.
local function made(s)
    local got = false
    if string.find(s, "%d") ~= nil and string.find(s, "%", 1, true) == nil then
        local numbers = {}
        local text = string.gsub(s, "%d+", function(x)
            numbers[#numbers + 1] = tonumber(x)
            return "%d"
        end)
        got = #numbers <= 3 and ask(text) or false
        if got then
            return string.format(got, table.unpack(numbers))
        end
    end
    local store = string.match(s, "^Closest store: (.+)%.$")
    if store ~= nil then
        local name, more = string.match(store, "^(.-), and (%d+) more$")
        local head, tail = find("Closest store:", true), more ~= nil and find("and %d more", true)
        return head and (more == nil or tail) and head .. " " .. (find(name or store, true) or name or store) .. (more ~= nil and ", " .. string.format(tail, tonumber(more)) or "") .. "." or false
    end
    if #s < 700 and string.find(s, ". ", 1, true) ~= nil then
        local out, at = {}, 1
        while at <= #s do
            local to = string.find(s, ". ", at, true) or #s
            local one = find(string.sub(s, at, to), true)
            if not one then
                return false
            end
            out[#out + 1], at = one, to + 2
        end
        return table.concat(out, " ")
    end
    if string.sub(s, -1) == "." then -- "Lucia: 3 of 134."
        local bare = find(string.sub(s, 1, -2), true)
        return bare and bare .. "." or false
    end
    return false
end
function find(s, keep)
    local got = kept[s]
    if got ~= nil then
        return got
    end
    got = ask(s)
    if got == false then
        local head, rest = string.match(s, "^(%a+: )(.+)$") -- "Set: ...", "Challenge: ..."
        local to = head ~= nil and find(head, true) or nil
        if head ~= nil and keep then -- "Lucia: Tops": both parts
            local name, what = find(string.sub(head, 1, -3), true), find(rest, true)
            to = to or name and name .. ": "
            rest, to = what or rest, to or what and head
        end
        got = to and to .. rest or keep and made(s) or false
    end
    if keep and got ~= nil then
        if n >= MOST then
            kept, n = {}, 0
        end
        kept[s], n = got, n + 1
    end
    return got
end
function speak.L(s)
    if quiet() then
        return s
    end
    return find(s, true) or s
end
-- The same for the search, which looks through thousands of them: it keeps none.
function speak.peek(s)
    if quiet() then
        return s
    end
    return find(s, false) or s
end
-- The names of entries come from the game itself where it has them, in the language the game is set to: that is what players see there.
-- Every tick. True when there are names that weren't there before.
local next_ask, seen, drawn, far = 0, nil, nil, false -- seen: the names taken over. far: some can only be drawn by the add-on
function speak.names(dt)
    if speak.game == nil or speak.game == "en" and speak.id == "en" then
        return false
    end
    next_ask = next_ask - (dt or 0)
    if next_ask > 0 and drawn == LAYER.mine then
        return false
    end
    next_ask = 2
    local rev = TEXTS.ask("names", speak.game .. (LAYER.mine and "+" or ""))
    if type(rev) ~= "number" then
        return false
    end
    local new = rev ~= seen or far and drawn ~= LAYER.mine
    seen, drawn = rev, LAYER.mine
    if new and rev > 0 then
        TEXTS.forget()
        return true
    end
    return false
end
-- Up to 200 names at once, for thousands of them. ids: the entries they belong to. nil: not now.
function speak.many(list, ids)
    local got = quiet() and table.clone(list) or TEXTS.ask("words", table.clone(list))
    if type(got) ~= "table" then
        return nil
    end
    local own = ids ~= nil and seen ~= nil and seen > 0 and TEXTS.ask("game", ids) or {}
    for i, s in ipairs(list) do
        got[i] = got[i] or string.find(s, "^%a+: ") ~= nil and speak.peek(s) or s
        local name = own[i]
        if name == true then
            got[i] = s
        elseif name then
            local other = NAMES.far(name)
            far = far or other
            got[i] = (LAYER.mine or not other) and NAMES.whole(name, got[i]) or got[i]
        end
    end
    return got
end
-- The game's descriptions of missions and tasks, by their codes. false: none for that one.
function speak.told(ids)
    return seen ~= nil and seen > 0 and TEXTS.ask("told", ids) or {}
end
function speak.F(text, ...)
    return string.format(speak.L(text), ...)
end

-- What the game's own font and the UI kit write (messages, the names on the map): they lack some letters of Latin, which are written plainly.
local PLAIN = { ["á"] = "a", ["í"] = "i", ["ó"] = "o", ["ú"] = "u", ["Á"] = "A", ["É"] = "E", ["Í"] = "I",
    ["Ó"] = "O", ["Ú"] = "U", ["Ñ"] = "N", ["¿"] = "", ["¡"] = "", ["ă"] = "a", ["â"] = "a", ["î"] = "i", ["ș"] = "s", ["ț"] = "t",
    ["ß"] = "ss", ["Ä"] = "Ae", ["Ö"] = "Oe", ["Ü"] = "Ue",
    ["ã"] = "a", ["õ"] = "o", ["ê"] = "e", ["ô"] = "o", ["Ã"] = "A", ["Õ"] = "O", ["Ê"] = "E", ["Ô"] = "O",
    ["ş"] = "s", ["ţ"] = "t", ["Ă"] = "A", ["Â"] = "A", ["Î"] = "I", ["Ș"] = "S", ["Ț"] = "T", ["Ş"] = "S", ["Ţ"] = "T",
    ["ą"] = "a", ["ć"] = "c", ["ę"] = "e", ["ł"] = "l", ["ń"] = "n", ["ś"] = "s", ["ź"] = "z", ["ż"] = "z", ["Ł"] = "L", ["Ś"] = "S", ["Ż"] = "Z", ["Ć"] = "C" }
function speak.fold(s)
    return (string.gsub(s, "[\xC2-\xDF][\x80-\xBF]", PLAIN)) -- a letter that is not in PLAIN stays
end
function speak.short(s) -- translated, for messages
    return speak.fold(speak.L(s))
end
function speak.latin()
    return script == nil
end
-- The name of an entry on the map: only with letters that the map is known to have, or else in English.
function speak.on_map(name, english)
    return string.find(name, "[\xCE-\xE0\xE3-\xEF]") == nil and speak.fold(name) or english or name
end
function speak.map(s) -- translated, for the map: nobody knows yet if the game writes other letters there
    return script == nil and speak.short(s) or s
end

return speak
