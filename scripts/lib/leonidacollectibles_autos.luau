--!nonstrict
-- What the game records about the missables, by the id of the entry in leonidacollectibles_missables.
-- The first ones were read correctly in real saves: they tick. likely: the name or the place fits, but nobody saw it work: they
-- tick too, but the menu says that it is not certain, and a tick the player takes back is not set again.
-- task, tasks: side jobs marked as done. done: a mission. item, items: entries of other lists. eaten_any: one of these is enough.
-- stat: a number of the game, from min on. wear: codes of the wardrobe; need any piece, or all of one character's.
-- Codes: Save Garage by NotHGM (GPL-3.0) and our own reading of saves.
return {
    ["x-rum"] = { task = 0x1a132d06 },
    ["x-scooter"] = { task = 0xd6b633ab },
    ["x-clockin"] = { task = 0xabd9a24f },
    ["x-clockout"] = { task = 0x5fba7155 },
    ["x-freecall"] = { task = 0x4a4d3b03 },
    ["x-eddie"] = { task = 0x83598d66 },
    ["x-yagorace"] = { task = 0x57b4d816 },
    ["x-atmjobs"] = { task = 0x583727df },
    ["x-company"] = { done = 0x641c4974 },
    ["x-donnieshades"] = { wear = { lucia = { 0xe9b982d4 }, jason = { 0x4acc38ee }, need = "any" } },
    ["x-keylento"] = { wear = { lucia = { 0x78eb0121, 0x509d9c53, 0x25777ec0 }, jason = { 0xf40fab04, 0x450d2a58, 0x5eef21e2 }, need = "all" } },
    ["x-andy"] = { wear = { lucia = { 0x315c9c28 }, need = "any" } },
    ["x-halifaxwatch"] = { wear = { jason = { 0x3ca00518 }, need = "any" } },
    ["x-strawberry"] = { eaten_any = { { 0x24ef3d35, "charjason" }, { 0x24ef3d35, "charlucia" } } },

    ["x-ufo"] = { task = 0xc9b60901, likely = true },
    ["x-nola"] = { done = 0xd39f75a7, likely = true },
    ["x-balcony"] = { stat = { base = 0xa74bee3d, qualifier = 0x8335543e, owner = 0x5b5eeffe, min = 1 }, likely = true },
    ["x-savings"] = { task = 0x01c5d832, likely = true },
    ["x-millions"] = { task = 0x9d73bcef, likely = true },
    ["x-dodoscap"] = { wear = { lucia = { 0x36bd56fe }, jason = { 0xaa0360d4 }, need = "any" }, likely = true },
    ["x-clive"] = { wear = { lucia = { 0x37af1225 }, jason = { 0xdd6fa972 }, need = "any" }, likely = true },
    ["x-dig"] = { wear = { lucia = { 0x93a2b68c, 0x815511f1 }, jason = { 0xccf7db8d, 0x2399079e }, need = "all" }, likely = true },
    ["x-senator"] = { wear = { jason = { 0x88da602e }, need = "any" }, likely = true },
    ["x-mint"] = { wear = { lucia = { 0x652172d2 }, jason = { 0x4615bc13 }, need = "any" }, likely = true },
    ["x-lccap"] = { wear = { lucia = { 0x4684c1cd }, jason = { 0xf2b5a15b }, need = "any" }, likely = true },
    ["x-aimtru"] = { wear = { lucia = { 0x09e213de }, jason = { 0xa71f3e5d }, need = "any" }, likely = true },
    ["x-diablo"] = { wear = { lucia = { 0x3b8a6098, 0x02329f04 }, jason = { 0x9bc0c44f, 0x03800c02 }, need = "any" }, likely = true },
    ["x-gator"] = { wear = { lucia = { 0x66a91a56 }, jason = { 0x1321eb02 }, need = "any" }, likely = true },
    ["x-luchador"] = { wear = { jason = { 0x58cce181 }, need = "any" }, likely = true },
    ["x-stanley"] = { wear = { lucia = { 0xd20b0d97 }, jason = { 0x83c4954b }, need = "any" }, likely = true },
    ["x-sahara"] = { wear = { lucia = { 0x7e9267c3 }, jason = { 0x6c4c6577 }, need = "any" }, likely = true },
    ["x-bunny"] = { wear = { lucia = { 0xeb09bc87, 0x0db60faf }, need = "all" }, likely = true },
    ["x-pgyard"] = { wear = { lucia = { 0xdab7309a, 0x19182e65, 0xf9c51622, 0x310c2f19 }, jason = { 0x4d54eb06, 0x536745a0, 0x9909f547, 0xb7d93472 }, need = "all" }, likely = true },
    ["x-gene"] = { item = "watch--1097--836", likely = true },
    ["x-vrwatch"] = { item = "watch--1937--5433", likely = true },
    ["x-dogwatch"] = { item = "watch-1911--1646", likely = true },
    ["x-housebooks"] = { items = { "book--2351--5518", "book--2349--5521", "book--2349--5526", "book--2347--5528", "book--2354--5533" }, likely = true },
    ["x-motelbooks"] = { items = { "book--5329-3445", "book--5342-3509" }, likely = true },
    ["x-bathbook"] = { item = "book--1126-240", likely = true },
    ["x-squalo"] = { item = "s-typhoon-squalo", likely = true },

    -- Added 31 December 2026
    ["x-bell"] = { task = 0x451ffbbf, likely = true },
    ["x-pool"] = { task = 0xb7c4c9dc, likely = true },
    ["x-motelcards"] = { items = { "c--1840--2041", "c--3361-4143", "c-2206-1222" }, likely = true },

    -- Added 1 January 2027
    ["x-tigershirt"] = { wear = { lucia = { 0x26c6dbd7 }, jason = { 0xcbad5ee9 }, need = "any" }, likely = true },
}
