-- The colour of each list's icons on the map: what it starts with, and what the menu offers. Added for Leonida Collectibles.
-- Grey is not in here: it stands for what is found.
local HEX = require("leonidacollectibles_hex")
local colours = {
    choices = { { "pink", "Pink" }, { "red", "Red" }, { "orange", "Orange" }, { "gold", "Gold" }, { "yellow", "Yellow" }, { "lime", "Lime" },
        { "green", "Green" }, { "teal", "Teal" }, { "cyan", "Cyan" }, { "blue", "Blue" }, { "violet", "Violet" }, { "magenta", "Magenta" },
        { "brown", "Brown" }, { "white", "White" },
        { "hex", "Own Colour", "Type a colour code such as #FF8800, or set each digit with up and down." } }, -- kept as that code, never as "hex"
    rgb = {
        pink = { 255, 133, 194, 1 }, red = { 240, 68, 68, 1 }, orange = { 255, 140, 40, 1 }, gold = { 224, 176, 60, 1 }, yellow = { 255, 232, 70, 1 },
        lime = { 176, 236, 70, 1 }, green = { 62, 190, 92, 1 }, teal = { 40, 186, 168, 1 }, cyan = { 90, 220, 250, 1 }, blue = { 84, 140, 255, 1 },
        violet = { 164, 118, 255, 1 }, magenta = { 236, 72, 220, 1 }, brown = { 186, 124, 78, 1 }, white = { 244, 244, 248, 1 },
    } :: { [string]: { number } },
    start = {
        flamingo = "pink", card = "yellow", style = "cyan", gang = "red", standout = "orange", variant = "violet", fish = "blue", fishing = "cyan", animal = "green",
        hoop = "orange", doubloon = "gold", ocio = "gold", watch = "teal", book = "brown", art = "magenta", mural = "magenta", tag = "lime",
        waink = "lime", billboard = "red", underwater = "blue", dive = "teal", meteorite = "brown", kirk = "green", wyman = "red", playlist = "violet",
        jump = "orange", base = "cyan", bridge = "teal", knife = "red", race = "white", trial = "gold", drone = "cyan", range = "red",
        golf = "green", pool = "teal", arcade = "magenta", gym = "orange", sit = "violet", deck = "brown", kitty = "yellow",
        stickup = "green", drivethru = "orange", smash = "cyan", bank = "gold", vault = "yellow", payday = "lime", bookswap = "brown", bottle = "teal", towatm = "teal", safe = "white", safeb = "white",
        clothes = "pink", shoes = "orange", guns = "red", stalls = "yellow",
        scoop = "orange", garage = "blue", egg = "yellow",
        region = "violet", lootbox = "yellow", package = "brown", golfcourse = "lime", armor = "blue", hunting = "orange", unique = "gold", event = "blue",
        salon = "magenta", food = "orange", store = "cyan", fuel = "blue", money = "green", leisure = "violet", scenery = "teal", decor = "white",
    } :: { [string]: string },
}
-- The colour for what a setting says: red, green and blue. Every place that shows a list's colour asks here.
function colours.of(what: any): { number }?
    return colours.rgb[what] or HEX.is(what) and HEX.rgb(what) or nil
end
return colours
