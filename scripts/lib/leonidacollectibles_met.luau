--!nonstrict
-- Random events and secrets the game counts by family: how often one came close to the player, was joined and was used up.
-- It only reads, at an address of build 1.0.2.1: base is nil in any other build, and nothing is read then. The table was compared with a save in the
-- running game. That joining an event raises its count right away was not seen there, so a mark of these can always be taken back by the player.
-- In plain Lua, for tests/test_met.py. The families: tools/build_met.py.
local met = {}

-- entry, then its families. Joined once in one of them: collected. ?: the family probably belongs to the entry, and its page says so.
-- Without its line an entry is marked by hand.
local FAMILIES = [[
ev-broken-down-car 2106b619 cb3c169b b90c3361
ev-missing-wife f37467e0
ev-hunting-accident 8d822471
ev-sahara-delivery abe30df4 79996b4f
ev-van-stuck-in-the-mud 2ae53d60
ev-runaway-cow 4b957bc9
ev-car-theft-lesson 3d093ae9
ev-two-girls-one-ride 8588f643
ev-jet-ski-rescue ? e50f05da
ev-lifeguard-tower 7f62b89e
ev-man-tied-to-a-chair a84e304a
ev-man-tied-to-a-bed 8f5ef958
ev-banana-holdup f84d6f7b
ev-botched-robbery ca6d261c
ev-smash-and-grab 7a8ee38d
ev-bank-robbery-getaway 594a80e9 9e1a98aa
ev-armored-truck 6a20753b
ev-atm-theft 84386a09
ev-van-cargo-robbery 28645789 43a856ba 3919d0e6
ev-car-dealership-theft 21e8b892
ev-staged-robbery 279fbeb8
ev-cashier-wants-your-gun 112c35f8 c101e0d8
ev-cashier-has-a-panic-attack ceaccd56
ev-sleeping-cashier ? 1c4c4e4d
ev-nervous-clerk dea69078
ev-mugged-in-the-street 2a8a7df4
ev-mobility-scooter-robber e94f3148
ev-attempted-carjacking 8b1609a8
ev-fake-accident ba93c454
ev-couch-trap e5b42696
ev-sniper-s-victim ? a6f4f6fc
ev-final-chapter-beating ? 985e94e6
ev-m7-gang-initiation f0e8fc3e
ev-drive-by-shooting 2af71dd2 066b89a6 b80e64b1
ev-gang-fight 8101febf dc4ed606
ev-kingfisher-hit-squad 246557a2
ev-ptt-joyride-crash 1c1053aa
ev-late-night-unloading 2daa3de8
ev-seaplane-delivery 440d2da0
ev-smuggling-plane-crash 5bb05b4d 6b668875 db8086ee
ev-exploding-smuggler-boat d75ebaa9
ev-corrupt-police-shakedown 6bf9fb5b c4492550 e0fa7f78
ev-sobriety-test 5a4d41dc b4d0c0e0 ca62933d
ev-drunk-on-a-police-car 0611a2df
ev-escape-from-a-police-stop ab5ca883
ev-police-raid baad28db 80b1dd74
ev-police-pursuit-of-the-fox 8833c1bc
ev-bud-the-alien-hunter 2afd5028
ev-suspicious-abandoned-car 5dd52079
ev-haunted-road 17c58b1e 1a152111 2a17b397 7f6f5cf3 b72410b4
ev-haunted-warehouse 66f9b315
ev-swamp-witch 2892c754 e097e635 39a8bcad
ev-skunk-ape-traces ? 64636ecb
ev-naked-man-gene ? 9b138613
ev-gasoline-bath 4688e4a2
ev-vr-gamer 8cb946ac 536326ca
ev-dumpster-lawyer 3a4319f1
ev-aura-reader ? 3d41fb14
ev-former-ai-ceo 050b4a2f
ev-bad-advice-for-sale adee2bfc
ev-slap-man 3b12e3ce
ev-snake-in-the-trunk 41671dd4
ev-cool-dog-on-a-jet-ski 315c957c
ev-thieving-dog aa9685bb
ev-bear-encounter ? b0aa0dac
ev-panther-in-a-tree caf5431c
ev-polar-bear-protest de679878
ev-gator-van 44167144
ev-gator-in-the-store ea776004
ev-bucks-with-locked-antlers a1d640dd
ev-bird-attack-on-an-influencer 51656ea9
ev-bridge-jumpers a8e09873
ev-informal-target-practice 319a0c4a
ev-shooting-contest ffcea8b4
ev-mobility-scooter-race d232246d
ev-highway-race 589041dd 60bad94e 803ed23f 82da1785 a4fc950c
ev-choke-challenge b30f6257 e096bd65
ev-atv-jump-challenge 76ab07d4
ev-finbuster fa5c5ac6
ev-jackson-s-sales-pitch 328b6b47
ev-yard-sale bb9599e4 c052c159
ev-drive-thru-argument 12f536f7
ev-tow-truck-scuffle ? 0926e24f
ev-overpass-vandals d72b258a
ev-influencer-on-the-bridge 822fd795
ev-kitty-claps 7e32d3bd
ev-cigarette-trick eb012729 d96442c3
ev-living-statue ? 0417c7f5 fa795529
ev-mistaken-valet ab4596f9 fdde6605
ev-sal-s-wallet 2ad783bd
ev-caleb-drunk-on-a-tractor 448db034
ev-tourists-on-a-golf-cart 5ca2c6c5
ev-photo-on-the-wonder-whale d9d7f78e
ev-earnings-interview ? 08c22bde
ev-cyclist-s-complaint de580022
ev-car-bomb a175fe13
ev-atm-mugging 9055121a
ev-street-percussionist ? 5a02b3c4
ev-emergency-landing 6aa9bfb8
ev-highway-chase 2687e54e
egg-someone-close-to-russo 0f4c15b2
egg-someone-close-to-russo-2 0f4c15b2
egg-president-russo-memorial d3eff884
egg-president-russo-memorial-2 d3eff884
egg-voice-in-the-tall-grass 4b533079 3aa892cf
egg-voice-in-the-tall-grass-2 4b533079 3aa892cf
egg-voice-in-the-tall-grass-3 4b533079 3aa892cf
egg-scared-killer 6be2d722
egg-scared-killer-2 6be2d722
egg-behind-closed-doors 5897825a
egg-behind-closed-doors-2 5897825a
egg-behind-closed-doors-3 5897825a
egg-behind-closed-doors-4 5897825a
egg-lickable-toad 21e5699c
egg-lickable-toad-2 21e5699c
egg-game-kitty-litter-drug-ring 2a1eda34 38aff756 81a70947 db12bc1d eedae3ad
egg-game-talking-parrots 7eb572ee
egg-game-hidden-door-in-the-store b2a347d5
egg-game-sunbathers 8193cbb1
egg-game-drain-breakout fbc3b4c2
egg-game-drain-breakout-2 fbc3b4c2
egg-game-drain-breakout-3 fbc3b4c2
egg-game-drain-breakout-4 fbc3b4c2
egg-game-smokers 645a1b58
egg-game-killer-clown 45cffc98
egg-game-black-cat-places 912b566f
egg-game-black-cat-places-2 912b566f
egg-game-black-cat-places-3 912b566f
egg-game-black-cat-places-4 912b566f
egg-game-lady-on-the-beach 434cd7c5
]]

local HEAD = 0x0A922EE0 -- u32 groups, u32 entries, u64 where they are
local GROUP, SLOTS = 0x90, 16 -- a group: 16 control bytes, then 16 slots of 8 bytes: u32 family, u8 came close, u8 joined, u8 used up
local AT_ONCE = 28 -- groups: VISE reads at most 4096 bytes in one go
local MOST = 1024 -- groups
local of, wanted, weak = nil, nil, nil -- family -> its entries
local NOT = "met:not-" -- before the id, among the marks of a save: the player took back what the mod marked
met.NOTE = { { "!", "Marked as collected, but not certain", "The mod marked this entry as collected from the game's records. If that is wrong, remove the entry from *Collected*. The mod won't mark it again. Please also send a report (*Settings, Report a Problem*)." } }
local off = false

local function start()
    of, wanted, weak = {}, {}, {}
    for line in string.gmatch(FAMILIES, "[^\n]+") do
        local id = string.match(line, "^%S+")
        for code in string.gmatch(string.sub(line, #id + 1), "%x+") do
            local family = tonumber(code, 16)
            of[family] = of[family] or {}
            table.insert(of[family], id)
        end
        wanted[id] = true
        weak[id] = string.find(line, "?", 1, true) ~= nil
    end
end

-- Does the mod know a family of this entry?
function met.knows(id)
    if of == nil then
        start()
    end
    return wanted[id] == true
end
-- Marked by the mod, and its family only probably belongs to it?
function met.unsure(id, found, ticked)
    return met.knows(id) and weak[id] and found[id] == true and not ticked[id]
end
-- Marked or taken back by the player: what was taken back is not marked again.
function met.by_hand(id, on, found, ticked)
    if met.knows(id) then
        ticked[NOT .. id] = not on or nil
        found[NOT .. id] = ticked[NOT .. id]
    end
end
function met.stopped()
    return off
end

-- The families that were joined: family -> how often. nil: nothing can be said. The whole table has to make sense, or nothing of it is used.
-- read(address, bytes): a buffer or nil. base: the game's address, nil in another build. log(text)
function met.read(read, base, log)
    if off or base == nil then
        return nil
    end
    local function stop(why)
        off = true
        log("met: " .. why .. ": random events are marked by hand")
        return nil
    end
    local head = read(base + HEAD, 16)
    if head == nil then
        return nil
    end
    local groups, entries = buffer.readu32(head, 0), buffer.readu32(head, 4)
    local to = buffer.readu32(head, 8) + buffer.readu32(head, 12) * 4294967296
    if groups == 0 and entries == 0 then
        return {}
    elseif groups == 0 or groups > MOST or bit32.band(groups, groups - 1) ~= 0 or entries > groups * SLOTS or to < 65536 or to >= 140737488355328 then
        return stop("this does not look like the game's table")
    end
    local out, n = {}, 0
    for from = 0, groups - 1, AT_ONCE do
        local now = math.min(AT_ONCE, groups - from)
        local b = read(to + from * GROUP, now * GROUP)
        if b == nil then
            return nil
        end
        for g = 0, now - 1 do
            for i = 0, SLOTS - 1 do
                local control = buffer.readu8(b, g * GROUP + i)
                if control < 128 then
                    local at = g * GROUP + SLOTS + i * 8
                    local family = buffer.readu32(b, at)
                    if bit32.band(family, 127) ~= control then
                        return stop("a family is not where it should be")
                    end
                    n = n + 1
                    local joined = buffer.readu8(b, at + 5)
                    if joined > 0 then
                        out[family] = joined
                    end
                end
            end
        end
    end
    if n ~= entries then -- it changed while it was read, in two goes: the next look
        return nil
    end
    return out
end

-- Marks what the player took part in. cat: the subcategory; found. Returns how many are new, nil when nothing could be read.
function met.sync(cat, joined, found)
    if joined == nil then
        return nil
    end
    if of == nil then
        start()
    end
    local yes, new = {}, 0
    for family in pairs(joined) do
        for _, id in ipairs(of[family] or {}) do
            yes[id] = true
        end
    end
    for _, s in ipairs(cat.every or cat.spots) do
        if yes[s.id] and not found[s.id] and not found[NOT .. s.id] then
            found[s.id] = true
            new = new + 1
        end
    end
    return new
end

return met
