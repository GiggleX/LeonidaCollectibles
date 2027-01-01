--!nonstrict
-- The game's own description of an entry, and our hint. how: leonidacollectibles_official, text: its clue without the facts, note: what we say besides,
-- is_note: the text is the note. In plain Lua, for the tests.
local function both(a, b)
    return a .. (a ~= "" and b ~= "" and " " or "") .. b
end
return function(how, text, note, is_note)
    if how == "n" then
        return is_note and text or note, is_note and note or text
    elseif how ~= "c" or is_note then
        return "", both(text, note)
    end
    local set, rest = string.match(text, "^(Set: [^;]*); (.*)$")
    rest = rest or text
    local at = string.find(rest, "; ", 1, true)
    local hint = at ~= nil and string.sub(rest, at + 2) or ""
    return at ~= nil and string.sub(rest, 1, at - 1) or rest, both(both(set ~= nil and set .. "." or "", hint), note)
end
