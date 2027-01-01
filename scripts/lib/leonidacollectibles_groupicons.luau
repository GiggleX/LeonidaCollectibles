--!nonstrict
-- The icons of the groups in Shops & Services: subcategory -> group -> icon. A group that is not here has the icon of its subcategory.
local groupicons = { of = {
    salon = { ["Tattoo Parlors"] = "tattoo" },
    food = { Bars = "bar", ["Counter Restaurants"] = "restaurant", ["Delis & Cafes"] = "cafe", ["Food Trucks"] = "foodtruck", ["Ice Cream"] = "icecream", ["Kiosks & Stands"] = "kiosk" },
    store = { ["Electronics Stores"] = "electronics", ["Jewelry Stores"] = "jewelry", ["Liquor Stores"] = "liquor", ["Other Stores"] = "otherstore", ["Pawn Shops"] = "pawn",
        ["Pawn Shops With Guns"] = "guns", ["Souvenir Stores"] = "souvenir", ["Clothing Stands"] = "stalls", ["Yard Sales"] = "yardsale", ["Payday Loans"] = "payday" },
    fuel = { ["Car Rentals"] = "rental", ["Car Washes"] = "carwash", ["Charge Points"] = "charge", ["Mod Shops"] = "modshop", ["Pay 'n' Spray"] = "spray",
        ["Repair Shops"] = "repair", ["Salvage Yards"] = "salvage", ["Police Impounds"] = "impound" },
    money = { ATMs = "atm", Banks = "bank" },
    leisure = { Gyms = "gym", Nightclubs = "nightclub", ["Shooting Ranges"] = "range", ["Strip Clubs"] = "stripclub" },
} }
-- The icon of an entry's group, or nil.
function groupicons.icon(s)
    local groups = s.cat ~= nil and groupicons.of[s.cat.id] or nil
    return groups ~= nil and groups[s.group or s.set] or nil -- set: in the tables the entries are made from
end
-- What the map knows its icon by: the subcategory, and for a group with an icon of its own that one too, "food_bar".
function groupicons.list(s)
    local icon = groupicons.icon(s)
    return icon ~= nil and s.cat.id .. "_" .. icon or s.cat.id
end
return groupicons
