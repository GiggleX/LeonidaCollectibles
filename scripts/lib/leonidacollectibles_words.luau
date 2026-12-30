-- Reads a language file and answers for one text at a time. Runs in the small script (leonidacollectibles_map), through leonidacollectibles_texts.
-- A language file is plain text between "return [==[" and "]==]": one text per line, English = translation.
-- A language has up to four groups of files. Only the first has to be there: the menu, then the names of places (_names), the
-- descriptions (_about) and the clothes (_clothes). All of them say the English text, so an old translation of a changed text never shows.
-- In plain Lua, for the tests.

local words = { bad = {}, n = 0, code = nil, done = true, menu = true, show = true } -- menu: that group is read. show: false while this language can't be drawn
local GROUPS = { "", "_names", "_about", "_clothes" }

local list, text, at, line_no, part, group = {}, nil, 1, 0, 1, 1
local here = {} -- the texts of this group: one that is in two groups is no mistake

local function trim(s)
    local a, b = string.byte(s), string.byte(s, #s)
    if a == nil or a > 32 and b > 32 then -- nearly always, and much cheaper
        return s
    end
    return string.match(s, "^%s*(.-)%s*$")
end
local function marks(s) -- %s, %d ... in their order; two percent signs are only a sign
    local out = ""
    for m in string.gmatch(string.gsub(s, "%%%%", ""), "%%[%d%.]*%a") do
        out = out .. m
    end
    return out
end
local function bad(why)
    words.bad[#words.bad + 1] = (group > 1 and string.sub(GROUPS[group], 2) .. ", " or "") .. (part > 1 and "file " .. part .. ", " or "") .. "line " .. line_no .. ": " .. why
end
local function read(line)
    if line == "" or string.byte(line) == 35 then -- #
        return
    end
    local a, b = string.find(line, " =", 1, true)
    while a ~= nil and b < #line and string.byte(line, b + 1) ~= 32 do
        a, b = string.find(line, " =", b + 1, true)
    end
    if a == nil then
        return bad("no \" = \" in it")
    end
    local key, to = trim(string.sub(line, 1, a - 1)), trim(string.sub(line, b + 1))
    if to == "" then
        return -- stays English
    elseif string.find(line, "%", 1, true) ~= nil and marks(key) ~= marks(to) then
        bad("%s or %d are not the same as in English")
    elseif here[key] then
        bad("this text is there twice")
    else
        here[key] = true
        if list[key] == nil then -- the menu's own word goes first
            list[key], words.n = to, words.n + 1
        end
    end
end

local function file(code, of, nth) -- a long group goes on in ..._2.luau
    local ok, t = pcall(require, "leonidacollectibles_lang_" .. code .. GROUPS[of] .. (nth > 1 and "_" .. nth or ""))
    return ok and type(t) == "string" and t or nil
end
function words.there(code)
    return file(code, 1, 1) ~= nil
end
-- Another language from now on: false when there is no file for it.
function words.start(code)
    list, words.bad, words.n, words.code = {}, {}, 0, code
    text, at, line_no, part, group, here = file(code, 1, 1), 1, 0, 1, 1, {}
    words.done, words.menu = text == nil, text == nil
    return text ~= nil
end
-- So many lines at a time: VISE stops a script that does too much at once. True: all of it is read.
function words.step(most)
    for _ = 1, most do
        if words.done then
            return true
        end
        local stop = string.find(text, "\n", at, true)
        line_no = line_no + 1
        read(trim(string.sub(text, at, (stop or #text + 1) - 1)))
        if stop ~= nil then
            at = stop + 1
        else
            text, at, line_no, part = file(words.code, group, part + 1), 1, 0, part + 1
            while text == nil and group < #GROUPS do
                group, part, here = group + 1, 1, {}
                text = file(words.code, group, 1)
            end
            words.done, words.menu = text == nil, text == nil or group > 1
            if words.done then
                here = {}
            end
        end
    end
    return words.done
end
-- "Landmark 12": the word is enough, in any language.
local function numbered(english)
    local last = string.byte(english, #english)
    if last == nil or last < 48 or last > 57 then
        return nil
    end
    local at = #english -- byte by byte: a pattern costs far more steps
    while at > 1 and last >= 48 and last <= 57 do
        at = at - 1
        last = string.byte(english, at)
    end
    if last ~= 32 then
        return nil
    end
    local to = list[string.sub(english, 1, at - 1)]
    return to ~= nil and to .. string.sub(english, at) or nil
end
-- For the long texts: the translation, or the English one.
function words.of(english)
    return words.show and (list[english] or numbered(english)) or english
end
-- The translation, or nil. Spaces around the English text stay as they are there.
function words.get(english)
    local to = list[english] or numbered(english)
    if to ~= nil then
        return to
    end
    if string.byte(english) == 32 or string.byte(english, #english) == 32 then
        local front, key, back = string.match(english, "^(%s*)(.-)(%s*)$")
        to = list[key]
        return to ~= nil and front .. to .. back or nil
    end
    return nil
end

return words
