--!strict
-- The game's 55 trophies (achievements on PC) as a page. Each but the platinum one is a goal of the game, and the game says which ones are done.
-- They belong to the profile, not to the save: after a new game the old ones stay done. Some also have a count.
-- What to do is in our own words. Story ones only say the chapter, so that nothing is given away.

local trophies = {}

-- Each: id, name, grade, hint, then what is counted (if anything) and the list of spots that goes with it.
-- of: how many. stat: the game's own count. pct: a line of the 100% list, as a percentage of `of`.
local ALL: { any } = {
    { "platinum", "Vice Got a Price!", "platinum", "Get all the other trophies.", of = 54, count = "others" },
    -- counted by the game
    { "hundred", "A Long Road", "gold", "Reach 100% on the game's Progress pages.", of = 100, count = "overall" },
    { "stunts", "Cunning Stunts", "silver", "Do 250 different stunts: jumps, base jumps, bridges and knife flights.", of = 250, stat = { "uniquestuntscompleted", "totalstunts" }, cat = "jump" },
    { "waink", "You WAiNKer!", "silver", "Scan 100 locations with the *WAiNK app*.", of = 100, pct = "wainklocations", cat = "waink" },
    { "ranges", "The Shootist", "silver", "Win all 42 gold medals at the shooting ranges.", of = 42, stat = { "shootingrangegoldmedals" }, cat = "range" },
    { "cards", "Don't Touch My Deck", "silver", "Complete 3 sets of trading cards, with every colour of each card.", of = 3, count = "sets", cat = "card" },
    { "vaults", "Maximum Withdrawal", "silver", "Rob the vaults of 5 big banks, and get away each time.", of = 5, stat = { "robbedvaultsunique" }, cat = "vault" },
    { "vehicles", "Whip It Good", "bronze", "Discover 100 vehicles. Scanning them with WAiNK counts too.", of = 100, stat = { "studied", 722622767 }, cat = "vehicle" },
    { "challenges", "One Last Thing", "bronze", "Complete 50 of the game's challenges.", of = 50, stat = { "challengescompleted" } },
    { "races", "Earn Cash, Not Kudos", "bronze", "Win 20 different races.", of = 20, stat = { "uniqueraceswon" }, cat = "race" },
    { "meditate", "Positive Mental Attitude", "bronze", "Meditate at every location, as Jason and as Lucia.", of = 18, stat = { "uniquemeditations" }, cat = "sit" },
    { "bills", "Dime on the Dollar", "bronze", "Earn $250,000 by selling marked bills to fences.", of = 250000, stat = { "lifetimemoneyearned", "soldcash" }, money = true },
    -- over time
    { "strangers", "Strangers & Freaks", "silver", "Finish the missions of 8 different strangers. Not every stranger counts. Do Yago's soon after chapter 3 starts: they may run out." },
    { "drones", "Top Fun", "bronze", "Win a drone trial at each of the 14 locations.", cat = "drone" },
    { "gangs", "Pest Control", "bronze", "Rob one illegal operation of each of the 9 gangs.", cat = "gang" },
    { "garages", "Little Boxes", "bronze", "Buy all 8 garages that are for sale.", cat = "garage" },
    { "activities", "Master of None", "bronze", "Do each of the 9 kinds of activities once. Win the race, and score in basketball." },
    { "shopping", "Treat Yo Self", "bronze", "Spend $100,000 in shops." },
    { "scooter", "On the Spot", "bronze", "Register 10 vehicles in the *Scooter Bros app*." },
    { "profile", "Actions Speak Louder", "bronze", "Do 500 things that change your Criminal Profile. They add up as you play." },
    { "strength", "Personal Best", "bronze", "Have Strength at its maximum for Jason and for Lucia at the same time." },
    { "map", "The Goodtime State", "bronze", "Uncover the whole map." },
    -- once
    { "arcade", "Stick Fiddler", "bronze", "Finish every level of one arcade game. Its extra challenges are not needed.", cat = "arcade" },
    { "cal", "Baited My Tackle", "bronze", "Beat Cal in a fishing challenge." },
    { "stars", "Hot Together", "bronze", "Get away from 4 wanted stars together with your partner." },
    { "shops", "Retail Therapy", "bronze", "Rob 3 shops in a row with your partner, and do not lose the police in between." },
    { "focus", "Gunslinger", "bronze", "Take down 5 enemies in one Combat Focus." },
    { "jewelry", "Sneakthief", "bronze", "Rob a jewelry store without being noticed." },
    { "truck", "A Classic Blitz Play", "bronze", "Rob an armored truck and get away." },
    { "airliner", "Catch Me If You Can", "bronze", "Steal a passenger plane at a gate of the airport, and fly away with it." },
    { "tank", "Challenging Tank", "bronze", "Steal a Rhino tank at Mile Zero Air Station, and fire at enemies with it." },
    { "martini", "In The Beginning...", "bronze", "Drink an Apple Martini at the rooftop bar of the Ocean View, in Ocean Beach." },
    { "showroom", "Capital Offense", "bronze", "Drive the blue Banshee out through the showroom window in the south of Vice City. You need the *Key Cloner* from chapter 3." },
    { "bowling", "Let's Go Bowling", "bronze", "Take all 3 valuables at Kingpin Bowling in Port Gellhorn, then lose the police." },
    { "kicks", "Ten Pin", "bronze", "Kick 10 people from a bike in one minute." },
    { "payday", "Bad Luck, I Guess", "bronze", "As Lucia and alone, rob the Payday Loans in Little Cuba again and get away on foot. After the mission *Credit Check*. Some guides are not sure about this one." },
    { "ufo", "The Truth Is Out There", "bronze", "See the UFO near the Starlet Motel, alone and after 2 at night: walk the woman back to her car. It is not there every time." },
    -- people
    { "bret", "Fair Game", "bronze", "Hunt one of the unique animals for Bret." },
    { "andy", "Road to Rehabilitation", "bronze", "Finish Andy's missions, as Lucia." },
    { "billy", "The Lone Rider", "bronze", "Finish Billy's missions." },
    { "kenton", "This Was No Boat Accident", "bronze", "Finish Kenton's last mission, as Jason. A few of the treasures come first." },
    { "randy", "Supply & Demand", "bronze", "Finish Randy's missions: deliver the cars on the wish list." },
    { "tyrone", "Spin On This!", "bronze", "Destroy Kitty Litter labs until Tyrone's last mission opens, and finish it, as Jason.", cat = "kitty" },
    -- the story
    { "s01", "Just Like Paradise", "bronze", "Comes with the first mission." },
    { "s02", "Paradise Lost", "bronze", "Finish chapter 1 of the story." },
    { "s03", "T**s Ass Drug Money", "bronze", "Finish chapter 2 of the story." },
    { "s04", "Vice City, Baby!", "bronze", "Finish chapter 3 of the story." },
    { "s05", "Top Of The World, Ma", "bronze", "Finish chapter 4 of the story." },
    { "s06", "Trust", "bronze", "Comes with the story, in chapter 2. You cannot miss it." },
    { "s07", "Break the Bank", "bronze", "Comes with the story, in chapter 3. You cannot miss it." },
    { "s08", "Family Matters", "bronze", "Comes with the story, in chapter 4. You cannot miss it." },
    { "s09", "DWNFALL", "bronze", "Comes with the story, in chapter 4. You cannot miss it." },
    { "s10", "Hi-Jacked", "bronze", "Comes with the story, in chapter 4. You cannot miss it." },
    { "s11", "Snow Storm", "bronze", "Comes with the story, in chapter 5. You cannot miss it." },
    { "s12", "You Gotta Know When to Get Off", "gold", "Finish the story." },
}

-- The goal of each, in the game's own set. ?: known only by its place in the game's list, as no condition is stored with it that shows
-- which one it is. Those are marked too, but the menu says that it is not certain, and the player can take the mark back.
local SET, GOALS, LIKELY = 0x348d4be2, {}, {}
for id, unsure, goal in string.gmatch([[
    s01 ? af850e8d; s02 ? bd49aa16; s03 ? 21257204; s04 ? 13a0d6fb; s05 ? 45cb3b4f; s12 ? 36399c2c;
    s06 ? d88de0da; s07 ? cadb4575; s08 ? fd1ba9f1; s09 ? 3c690b8e; s10 ? 2241d73c; s11 ? cabd2838;
    hundred 8b8e2c87; stunts bf719465; activities 2778e472; ranges 15884091; drones 62ebdb5b; races f92507cb;
    cal ? 44ae9ee1; arcade 71df7942; andy ? d6a01a0d; kenton ? 0918fefe; billy ? ea51c170; strangers 69dc408b;
    randy ? 9c9825fe; tyrone ? 8dff08cc; meditate 8450c383; bret cbe6d2ae; cards 6a1d0f1c; waink ad7995d4;
    challenges dda87631; stars ? dcaa0171; shops 4be1dfe3; vehicles 39c83bb0; focus b56d32f8; airliner ? a3730f04;
    tank 12ea6df1; jewelry ? 008ac932; vaults 5c818122; truck ? ca205c52; map 713a950b; gangs aa5d8750;
    martini ? b8672363; showroom ? d5005c95; bowling e2c2f81a; strength ? d51b5cc7; profile e37df98c; payday ? f13a1508;
    ufo ? 01f9b687; kicks ? 37bca20c; bills bf0895b1; shopping 04a5a0ce; garages 72cdfd39; scooter 25e86353;
]], "(%w+) (%??) ?(%x+);") do
    GOALS[id], LIKELY[id] = tonumber(goal, 16), unsure == "?" or nil
end
local NOT = "trophy:not-" -- before the id, among the marks of a save: the player took back what the mod marked
local NOTE = { { "!", "Marked as done, but not certain", "The mod marked this trophy as done from the game's records. If that is wrong, mark it as not done. The mod won't mark it again. Please also send a report (*Settings, Report a Problem*)." } }

trophies.tints = { platinum = { 158, 204, 255, 1 }, gold = { 255, 206, 84, 1 }, silver = { 190, 194, 208, 1 }, bronze = { 214, 140, 86, 1 } } :: { [string]: { number } }
-- The colour of a grade; darker on a light background.
function trophies.tint(grade: string, light: boolean): { number }
    local c = trophies.tints[grade]
    return if light then { c[1] * 0.68, c[2] * 0.68, c[3] * 0.68, 1 } else c
end
trophies.page = { name = "Trophies", lines = {} :: { any } }
trophies.done = 0
for i, t in ipairs(ALL) do
    trophies.page.lines[i] = { trophy = "trophy:" .. t[1], name = t[2], grade = t[3], hint = t[4], of = t.of, count = t.count, stat = t.stat,
        share = t.pct, money = t.money, cat = t.cat, value = "", done = false }
    ALL[i] = false
end

-- The menu's side (set by trophies.use): stat (a count of the game's), overall (the game's percentage), found (what is ticked), cards,
-- goal(set, goal): is it done? true, false, or nil when the game can't be asked. log.
local host: any = nil
function trophies.use(menu: any)
    host = menu
end

-- Another save: everything is asked again.
function trophies.reset()
    for _, l in ipairs(trophies.page.lines) do
        l.said = nil
    end
end
-- Marked as done or not done by the player. ticked: what is saved.
function trophies.by_hand(l: any, on: boolean, ticked: any)
    local id = string.sub(l.trophy, 8)
    ticked[l.trophy] = if on then true else nil
    host.found[l.trophy] = ticked[l.trophy]
    if LIKELY[id] then
        ticked[NOT .. id] = if not on and l.said then true else nil
        host.found[NOT .. id] = ticked[NOT .. id]
    end
end

-- Sets with every card found.
local set_of = {}
local function sets(): number
    local all: { [string]: boolean } = {}
    for _, s in ipairs(host.cards) do
        local name = set_of[s] or string.match(s.note or "", "^Set: ([^.]+)")
        set_of[s] = name
        if name ~= nil then
            all[name] = all[name] ~= false and host.found[s[1] or s.id] == true
        end
    end
    local n = 0
    for _, full in pairs(all) do
        n += if full then 1 else 0
    end
    return n
end

-- Reads the whole page. l.auto: the game itself says it is done, so there is nothing to tick.
local NEUTRAL = {
    strangers = "Finish the missions of 8 different strangers. Not every stranger counts, and some of them run out.",
    payday = "As Lucia and alone, rob the Payday Loans in Little Cuba again and get away on foot. Some guides are not sure about this one.",
    meditate = "Meditate at every location, as Jason and as Lucia.",
    showroom = "Drive the blue Banshee out through the showroom window in the south of Vice City. You need the *Key Cloner*, which comes later in the story.",
}
local function dress(l: any)
    local id = string.sub(l.trophy, 8)
    l.real = l.real or { l.name, l.hint }
    local off = host.hidden() and not l.done
    if string.find(id, "^s%d%d$") ~= nil then
        l.name, l.hint = if off then "Story trophy" else l.real[1], if off then "Comes with the story." else l.real[2]
    elseif NEUTRAL[id] ~= nil then
        l.hint = if off then NEUTRAL[id] else l.real[2]
    end
end

local told = -1
function trophies.read()
    local lines = trophies.page.lines
    local yes: { string } = {}
    trophies.done = 0
    for i = #lines, 1, -1 do -- the first one counts the others
        local l = lines[i]
        local n: number? = nil
        if l.count == "others" then
            n = trophies.done
        elseif l.count == "overall" then
            n = host.overall()
        elseif l.count == "sets" then
            n = sets()
        elseif l.share ~= nil then
            local pct = host.stat("totalprogressmade", l.share)
            n = if pct ~= nil then math.floor(pct * l.of / 100 + 0.5) else nil -- as on its own page
        elseif l.stat ~= nil then
            n = host.stat(l.stat[1], l.stat[2], l.stat[3])
        end
        local id = string.sub(l.trophy, 8)
        if GOALS[id] ~= nil then
            l.said = l.said or host.goal(SET, GOALS[id]) == true
            if l.said then
                table.insert(yes, id)
            end
        end
        l.auto = n ~= nil and n >= l.of - 0.0001 or l.said == true and not LIKELY[id]
        local maybe = l.said == true and not l.auto and host.found[NOT .. id] ~= true
        l.done = l.auto or maybe or host.found[l.trophy] == true
        l.notes = if maybe and host.found[l.trophy] ~= true then NOTE else nil
        dress(l)
        if l.of ~= nil then
            local got = if l.done then l.of else math.floor(n or 0)
            l.part = math.clamp(got / l.of, 0, 1)
            l.value = if l.money then string.format("$%dk / $%dk", got // 1000, l.of // 1000) elseif l.count == "overall" then string.format("%d%%", got)
                else string.format("%d/%d", got, l.of)
        end
        trophies.done += if l.done then 1 else 0
    end
    if #yes ~= told then
        told = #yes
        host.log(string.format("trophies: the game says done: %d of 54: %s", told, table.concat(yes, " ")))
    end
end

return trophies
