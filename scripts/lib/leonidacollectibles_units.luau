-- Distances in the units the game uses: metres and kilometres, or feet and miles. The big script asks the game for its setting.
local units = { metric = true }
local FOOT, MILE = 0.3048, 1609.344

-- From the game. True: it is another one than before.
function units.set(metric)
    local other = units.metric ~= metric
    units.metric = metric
    return other
end

-- A distance in metres, in words. round: to ten of them, for lists.
function units.far(d, round)
    local one, sign, long, big = 1, "%d m", 1000, "%.1f km"
    if not units.metric then
        one, sign, long, big = FOOT, "%d ft", MILE, "%.1f mi"
    end
    local n, to = d / one, round and 10 or 1
    if n < (round and 995 or 1000) then
        return string.format(sign, math.floor(n / to + 0.5) * to)
    end
    return string.format(big, d / long)
end

-- How much higher or lower, as a text with a number: { the text, the number }.
function units.height(up)
    local n = math.abs(up)
    if units.metric then
        return up > 0 and "%d m above you" or "%d m below you", n
    end
    return up > 0 and "%d ft above you" or "%d ft below you", math.floor(n / FOOT + 0.5)
end

-- A text that is written with metres, such as "300 m" or "Within 500 m".
function units.text(text)
    if units.metric then
        return text
    end
    for _, sign in ipairs({ " m", " м" }) do -- as Russian writes it
        local a, b = string.find(text, "%d+" .. sign)
        if a ~= nil then
            local d = tonumber(string.match(string.sub(text, a, b), "%d+"))
            local far = d < 1000 * FOOT and math.floor(d / FOOT / 5 + 0.5) * 5 .. " ft" or units.far(d)
            return string.sub(text, 1, a - 1) .. far .. string.sub(text, b + 1)
        end
    end
    return text
end

return units
