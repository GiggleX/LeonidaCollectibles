-- The game's own names of things, in the language the game is set to. Runs in the small script (leonidacollectibles_map), through leonidacollectibles_texts:
-- natives only answer on a script's tick, so its tick reads a few names at a time and keeps them; the big script takes over what it shows.
-- leonidacollectibles_labels says which of the game's labels an entry has (tools/build_labels.py). No label, or nothing behind it: the entry
-- keeps the name it had, translated or in English. A few names the running game can't give (in some languages they have forms for its grammar):
-- install.bat takes those out of the player's game, a file for each language, and they go first. In plain Lua, for the tests.

local names = { mode = nil, rev = 0, missing = 0 } -- rev: another one, and there are names that weren't there before

local A_TICK, LINES = 25, 400 -- entries asked for in one tick, and lines of the list read in one
local AGAIN, TRIES = 30, 4 -- seconds until what the game didn't have yet is asked for again, and how often
local MARK = 0xca9079f9 -- a label whose text is different in every language, and short: the one before was too long for the buffer in Russian. Its CRC-32 is in the name of the language's file

local got = {} -- entry = its name, false: it has a label, but the game had no name for it so far
local told = {} -- entry = the game's description, with "c", "n" or "m" before it (see build_labels.py) or "-"
local list, codes, at = {}, {}, 1 -- those still to ask for
local text, from = nil, 1 -- the list of labels, while it is read
local wait, tries = 0, 0
local out = nil
local asked = 0 -- how often the game was asked which language it is
local file = nil -- the names from the player's own files. nil: not looked for yet, false: there are none

-- What the game writes for a label. nil: nothing. false: it can't be asked at all.
function names.read(label)
    out = out or buffer.create(512)
    local ok, n = pcall(vise.native.call, "VISE::_GET_TEXT_LABEL", "u32,buf,i32->i32", label, out, 512)
    if not ok then
        vise.log("leonidacollectibles: the game's own names can't be read: " .. tostring(n))
        return false
    end
    return n > 0 and buffer.readstring(out, 0, n) or nil
end
local function good(s, most) -- one line, and nothing the game would replace
    s = string.gsub(string.gsub(s, "~n~", " "), "~[^~]*~", "")
    s = string.match(string.gsub(s, "%s+", " "), "^ ?(.-) ?$")
    return s ~= "" and #s <= most and string.find(s, "[%c~<>]") == nil and s or nil
end
local function crc(s)
    local c = 0xFFFFFFFF
    for i = 1, #s do
        c = bit32.bxor(c, string.byte(s, i))
        for _ = 1, 8 do
            c = bit32.bxor(bit32.rshift(c, 1), bit32.band(c, 1) * 0xEDB88320)
        end
    end
    return string.format("%08x", bit32.bnot(c))
end

-- "en": the game is in English, so our names are the game's. "game": it is in another language.
function names.use(mode)
    if names.mode ~= mode then
        names.mode, got, told, list, codes, at, tries, wait, file, asked = mode, {}, {}, {}, {}, 1, 0, 0, nil, 0
        local ok, t = pcall(require, "leonidacollectibles_labels")
        text, from = ok and type(t) == "string" and t or "", 1
    end
    return text == nil and names.rev or "wait"
end
-- The name behind a line's code: "label", "label+label of the colour", "label-", "label&label", and "=" at the end of the first two. nil: nothing yet. false: can't be asked.
local function one(code)
    local first, how, second, number = string.match(code, "^(%x+)([+&=%-]?)(%x*)(=?)$")
    local a = names.read(tonumber(first, 16))
    a = a and good(a, 120) or a and nil
    if not a or how == "" then
        return a
    elseif how == "=" then
        return a .. "\1" -- our own number goes behind it: names.whole
    elseif how == "-" then
        local name, colour = string.match(a, "^(.+) %- (.-)$")
        return name ~= nil and name .. " (" .. colour .. ")" or a
    end
    local b = names.read(tonumber(second, 16))
    b = b and good(b, 120)
    if not b then
        return nil
    end
    return how == "&" and "\2" .. a .. " & " .. b or a .. " (" .. b .. ")" .. (number == "=" and "\1" or "")
end
-- Every tick of the small script.
function names.step(dt)
    if names.mode == nil or names.off then
        return
    elseif text ~= nil then
        for _ = 1, LINES do
            local stop = string.find(text, "\n", from, true)
            if stop == nil then
                text = nil
                names.rev = names.rev + (names.mode == "en" and 1 or 0)
                return
            end
            local id, code = string.match(string.sub(text, from, stop - 1), "^(%S+) (%x%S*)$")
            from = stop + 1
            if id ~= nil then
                if string.sub(id, 1, 1) ~= ">" then
                    id = tonumber(id) or id -- a piece of clothing: 10,000 times the number of its group, and its number in there
                    got[id] = false
                end
                if names.mode ~= "en" then
                    list[#list + 1], codes[#codes + 1] = id, code
                end
            end
        end
        return
    elseif #list == 0 or not vise.native.available() then
        return
    elseif wait > 0 then
        wait = wait - (dt or 0)
        return
    elseif file == nil then
        local s = names.read(MARK)
        if s == false then
            names.off = true
            return
        end
        asked = asked + 1
        if s == nil and asked < 6 then -- right after the start the game may not have it yet
            wait = 2
            return
        end
        local ok, t = false, nil
        if s ~= nil then
            ok, t = pcall(require, "leonidacollectibles_game_" .. crc(s))
        end
        file = ok and type(t) == "table" and type(t.names) == "table" and t or false
        vise.log("leonidacollectibles: names from the game's files: " .. (file and "found" or s == nil and "the game doesn't say its language" or "none for this language"))
        return
    end
    for _ = 1, A_TICK do
        local id, code = list[at], codes[at]
        if code == nil then
            break
        end
        local s
        if type(id) == "string" and string.sub(id, 1, 1) == ">" then
            local label, how = string.match(code, "^(%x%x%x%x%x%x%x%x)(%a*)$")
            s = names.read(tonumber(label, 16))
            local text_of = s and good(s, 511)
            told[string.sub(id, 2)] = text_of and (how ~= "" and how or "-") .. " " .. text_of or nil
        else
            s = file and file.names[id]
            if s ~= nil and s and string.find(code, "[&=]") ~= nil then
                s = string.find(code, "&", 1, true) ~= nil and "\2" .. s or s .. "\1"
            end
            s = s or one(code)
            got[id] = s or false
        end
        if s == false then
            names.off = true
            return
        end
        at = at + 1
    end
    if codes[at] ~= nil then
        return
    end
    -- all were asked for: later once more for those the game had nothing for
    local left, left_codes = {}, {}
    for i, id in ipairs(list) do
        local description = type(id) == "string" and string.sub(id, 1, 1) == ">"
        if description and told[string.sub(id, 2)] == nil or not description and not got[id] then
            left[#left + 1], left_codes[#left_codes + 1] = id, codes[i]
        end
    end
    tries = tries + 1
    if #left < #list then
        names.rev = names.rev + 1
    end
    if #left < #list or tries == 1 then
        vise.log("leonidacollectibles: names from the game: " .. #list - #left .. " read, " .. #left .. " without one")
    end
    names.missing, wait, at = #left, AGAIN * tries, 1
    list, codes = tries < TRIES and left or {}, tries < TRIES and left_codes or {}
end
-- The game's name of an entry. true: the English one is the game's. nil: we have none.
function names.of(id)
    local s = got[id]
    if s == nil then
        return nil
    end
    return names.mode == "en" or s or nil
end
-- Some need a piece of ours, in the menu's language: the number of one of several with the same name, or "Tattoo, " before the names of two.
function names.whole(s, ours)
    if string.sub(s, -1) == "\1" then
        s = string.sub(s, 1, -2)
        local more = string.sub(s, -1) == ")" and string.match(ours, "(, [^,()]*%))$") -- "(Red, old man)"
        if more then
            return string.sub(s, 1, -2) .. more
        end
        return s .. (string.match(ours, "( %([^()]*%))$") or string.match(ours, "( %d+/%d+)$") or "")
    elseif string.sub(s, 1, 1) == "\2" then
        return (string.match(ours, "^([^,]+, )") or "") .. string.sub(s, 2)
    end
    return s
end
-- The game's description of an entry, and what it stands for: "-" for the beginning of our clue, "c" and "n" see build_labels.py, "m" for a mission.
function names.told(id)
    local s = told[id]
    if s == nil then
        return nil
    end
    return string.match(s, "^%S+ (.*)$"), string.match(s, "^%S+")
end
-- The game's description of a vehicle.
function names.about(id)
    return names.mode == "game" and file and type(file.about) == "table" and file.about[id] or nil
end

-- Does it have letters that VISE's own drawing layer lacks (Greek, Hebrew, Arabic, Thai, Chinese, Japanese, Korean)? Only the add-on shows those.
function names.far(s)
    return string.find(s, "[\xCE\xCF\xD5-\xE0\xE3-\xEF]") ~= nil
end

return names
