-- Letters of all languages: capitals, small letters, and where a line may break. string.upper and string.lower only know A to Z.
-- In plain Lua, for the tests.

local letters = { turkish = false } -- there i and I are two letters, each with its own capital

local up, low = {}, {}
local function utf(c)
    if c < 0x800 then
        return string.char(0xC0 + math.floor(c / 64), 0x80 + c % 64)
    end
    return string.char(0xE0 + math.floor(c / 4096), 0x80 + math.floor(c / 64) % 64, 0x80 + c % 64)
end
local function pair(big, small)
    up[utf(small)], low[utf(big)] = utf(big), utf(small)
end
local function run(first, last, away) -- the small letter is so many places after the big one
    for c = first, last do
        pair(c, c + away)
    end
end
local function turns(first, last) -- big, small, big, small
    for c = first, last, 2 do
        pair(c, c + 1)
    end
end
run(0xC0, 0xD6, 32)
run(0xD8, 0xDE, 32)
turns(0x100, 0x12E)
turns(0x132, 0x136)
turns(0x139, 0x147)
turns(0x14A, 0x176)
turns(0x179, 0x17D)
pair(0x178, 0xFF)
turns(0x218, 0x21A)
run(0x391, 0x3A1, 32) -- Greek
run(0x3A3, 0x3AB, 32)
for big, small in pairs({ [0x386] = 0x3AC, [0x388] = 0x3AD, [0x389] = 0x3AE, [0x38A] = 0x3AF, [0x38C] = 0x3CC, [0x38E] = 0x3CD, [0x38F] = 0x3CE }) do
    pair(big, small)
end
up[utf(0x3C2)] = utf(0x3A3) -- the s at the end of a word
run(0x410, 0x42F, 32) -- Cyrillic
run(0x400, 0x40F, 80)
turns(0x460, 0x480)
turns(0x48A, 0x4BE)
turns(0x4D0, 0x4FE)
up["ß"] = "SS"
up["ı"] = "I"

local TWO = "[\xC3-\xD3][\x80-\xBF]"
function letters.up(s)
    if letters.turkish then
        s = string.gsub(s, "i", "İ")
    end
    if string.find(s, "[\xC3-\xD3]") ~= nil then
        s = string.gsub(s, TWO, up)
    end
    if string.find(s, "\xE1", 1, true) ~= nil then -- Vietnamese: 1E00 to 1EFF, in turns
        s = string.gsub(s, "(\xE1[\xB8-\xBB])([\x80-\xBF])", function(a, b)
            local c = string.byte(b)
            return c % 2 == 1 and not (string.byte(a, 2) == 0xBA and c >= 0x96 and c <= 0x9F) and a .. string.char(c - 1) or nil
        end)
    end
    return string.upper(s)
end
function letters.low(s)
    if letters.turkish then
        s = string.gsub(string.gsub(s, "I", "ı"), "İ", "i")
    end
    if string.find(s, "[\xC3-\xD3]") ~= nil then
        s = string.gsub(s, TWO, low)
    end
    return string.lower(s)
end

-- For the search: small, and without the marks that people leave out when they type.
local bare = {}
for base, all in pairs({ a = "àáâãäåāăą", c = "çćĉċč", d = "ďđ", e = "èéêëēĕėęě", g = "ĝğġģ", h = "ĥħ", i = "ìíîïĩīĭįıi", j = "ĵ", k = "ķ", l = "ĺļľŀł",
    n = "ñńņňŉ", o = "òóôõöøōŏő", r = "ŕŗř", s = "śŝşšș", t = "ţťŧț", u = "ùúûüũūŭůűų", w = "ŵ", y = "ýÿŷ", z = "źżž", ss = "ß", ae = "æ", oe = "œ" }) do
    for letter in string.gmatch(all, "[\xC3-\xC8][\x80-\xBF]") do
        bare[letter] = base
    end
end
function letters.plain(s)
    if string.find(s, "[\x80-\xFF]") == nil then -- nearly always
        return string.lower(s)
    end
    return (string.gsub(letters.low(s), "[\xC3-\xC8][\x80-\xBF]", bare))
end

function letters.count(s) -- letters, not bytes
    local _, more = string.gsub(s, "[\x80-\xBF]", "")
    return #s - more
end

-- A text as the pieces a line is made of, each with what stands before it: "" or a space. Words, and single letters
-- where a language writes without spaces (Chinese, Japanese, Thai).
local LOOSE = "[\xE0\xE3-\xEC\xEF][\x80-\xBF][\x80-\xBF]"
-- Names that stand out: a text has them between two stars, *like this*. For drawing they become \1 and \2, on every line anew.
local function marked(name)
    return "\1" .. name .. "\2"
end
local function bare_name(name)
    return name
end
local STARS = "%*([^%s%*][^%*]*)%*" -- a code that is not shown, ****, stays as it is
function letters.bold(text)
    return string.find(text, "*", 1, true) == nil and text or (string.gsub(text, STARS, marked))
end
function letters.plainly(text) -- without: where only one kind of letters can be shown
    return string.find(text, "*", 1, true) == nil and text or (string.gsub(text, STARS, bare_name))
end
-- A line that ends inside a name: it closes there, and the next line opens it again.
function letters.broken(line, word)
    local at, open = 1, false
    while true do
        local a = string.find(line, "[\1\2]", at)
        if a == nil then
            break
        end
        open, at = string.byte(line, a) == 1, a + 1
    end
    if open then
        return line .. "\2", "\1" .. word
    end
    return line, word
end
-- The parts of a line: each(part, how), how is nil, "bold" or "key" (between two `).
function letters.parts(line, each)
    local at, how = 1, nil
    while true do
        local a = string.find(line, "[`\1\2]", at)
        local part = string.sub(line, at, a == nil and #line or a - 1)
        if part ~= "" then
            each(part, how)
        end
        if a == nil then
            return
        end
        local c = string.byte(line, a)
        how, at = c == 96 and how ~= "key" and "key" or c == 1 and "bold" or nil, a + 1
    end
end
function letters.pieces(text)
    local out, n = {}, 0
    if string.find(text, "[\xE0\xE3-\xEC\xEF]") == nil then
        for word in string.gmatch(text, "%S+") do
            out[n + 1], out[n + 2] = " ", word
            n = n + 2
        end
        return out
    end
    for word in string.gmatch(text, "%S+") do
        local before, at = " ", 1
        while at <= #word do
            local a, b = string.find(word, LOOSE, at)
            if a ~= nil and string.byte(word, a) == 0xE0 and string.byte(word, a + 1) < 0xB8 then
                a, b = nil, nil -- Hindi and its neighbours have spaces
            end
            local stop = a == nil and #word or a == at and b or a - 1
            out[n + 1], out[n + 2] = before, string.sub(word, at, stop)
            n, before, at = n + 2, "", stop + 1
        end
    end
    return out
end

return letters
