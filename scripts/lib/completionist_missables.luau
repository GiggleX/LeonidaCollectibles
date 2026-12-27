--!nonstrict
-- The missables: what can be missed for good, and when it closes. This file is meant to be edited.
--
-- One line each:  { id, chapter, kind, name, what to do, ... }
--   id       any short text that no other line has. Ticks are saved under it, so leave it as it is once you use the mod.
--   chapter  the chapter whose list it is in; with no closing point it is under Any Chapter, and this is where it starts.
--            Later chapters stay hidden in the menu until you reach them.
--   kind     Mission, Stat, Weapon, Vehicle, Clothing, Animal or Other: the groups inside a list, in this order
-- and then, where it applies:
--   before   the story mission that closes it, by its name in completionist_story.luau
--   during   the mission it is in: once that one is done, it is gone. A story mission, or one of SIDE below
--   till     another word for `before` in the menu, such as "chapter 2"
--   who      "Jason", "Lucia" or "both"
--   glitch   true: only a glitch gets it
--   unsure   true: sources disagree, or nobody has checked
--   item     the id of a spot in another list of this mod: found there, ticked here
--   done     the code of a mission the game records: done there, ticked here
--   task     the code of a side job the game marks as done: done there, ticked here
--   all      { code, code }: a job in several parts, ticked once every one of these missions is done
--   plain    the name while story and tasks are hidden, where the usual one is a mission's
--   eaten    { code, "charjason" }: ticked once this character has had one
-- Neither before nor during: one chance, but no closing point.
--
-- Started from "GTA 6 all missables guide" (https://www.reddit.com/r/grandtheftauto/comments/1ytprkb/gta_6_all_missables_guide/),
-- checked against other guides, and written anew. Its route for the upgrades is credited there to Gatabud (YouTube).

local SIDE = {
    ["Bring Out the Chimp"] = 0xc14e510a,
    ["Buddy...?"] = 0xd1d619dd,
    ["Mall Rats"] = 0x845ad609,
    ["Passing the Torch"] = 0x4ac3eb03,
}

local LIST = {
    -- Chapter 1, no closing point
    { "x-polar", 1, "Animal", "Polar Bear", "Study it while you set it free at the protest near Grayson.", item = "a-polarbear" },
    { "x-dodoscap", 1, "Clothing", "Dodos Rising Cap", "Free the Bear protest near Grayson: the bear attacks a protester, who drops it." },
    { "x-orca", 1, "Animal", "Orca", "Study it at the Oceanarium on Catalan Key, before the Dodos Rising missions set it free.", item = "a-orca" },
    { "x-clive", 1, "Clothing", "Clive's Bucket Hat", "On the dock beside the empty cage, at the end of the mission.", during = "Bring Out the Chimp" },
    { "x-w10", 1, "Weapon", "Little Friend W-10", "Sunlite Motel, west of Muscle Sands, from 12 to 1 pm. Come alone; after the shooting it lies upstairs.", item = "k-555e2464" },
    { "x-hobo", 1, "Weapon", "Marabunta Grande Hobo", "Behind the pawn shop in Hamlet, only while the hostage event runs.", item = "k-d7979f08" },
    { "x-ff50", 1, "Weapon", "Island Poacher FF-50", "Hyde Island, alone. Search the hunter before you leave.", item = "k-811509a3" },
    { "x-dig", 1, "Clothing", "Dig The Truth + Hollow Earth T-shirts", "Andrew's stall west of Emerald Springs. Buy both on your first visit." },
    { "x-senator", 1, "Clothing", "Senator Mask", "Rococo Rich robbery in Ocean Beach: look in the trunk of the van." },
    { "x-mint", 1, "Clothing", "Mint 3 Hole Ski Mask", "Ayoka Jewelers, while the robbers in bikinis are there: in a glass cabinet." },
    { "x-drug", 1, "Stat", "Experimental Drug", "Health. Radar base at Mill Station. There is a single dose, so choose who takes it.", who = "Jason" },
    { "x-mushroom", 1, "Stat", "Magic Mushroom", "Stamina. Orange container at Lake Tallaloko; walk the maze to its end.", who = "Jason" },
    { "x-flush", 1, "Stat", "The Final Flush", "Stamina. Scan a No Flushers poster and go into the chamber. It may work once with each of them.", who = "Jason", done = 0xd4f31cf4, plain = "Stamina Upgrade" },
    { "x-hellspawn", 1, "Weapon", "Hellspawn Comshot 12", "Circles of Hell garage, north Port Gellhorn, alone at night. By the throne; take it before you go.", item = "k-ec552a26" },
    { "x-brainwasher", 1, "Weapon", "Brainwasher 1922", "Beside the TV at the end of Project Rumba.", item = "k-5a297b68" },
    { "x-lccap", 1, "Clothing", "LC Cycles Cap", "Collect Chemicals for Kyle: pay the whole $5,000." },
    { "x-strawberry", 1, "Stat", "Mutated Strawberry", "Stamina. Kyle offers it after the chemicals job: eat it then.", who = "Jason", eaten = { 0x24ef3d35, "charjason" } },
    { "x-aimtru", 1, "Clothing", "Aimtru Boonie Hat", "Finbuster's event: fish from a boat near Key Lento." },
    { "x-diablo", 1, "Clothing", "Pollo Diablo Cap / Taco Bomb Cap", "Knock out the woman who shouts at the drive-thru, then talk to the manager." },
    { "x-gator", 1, "Clothing", "Gator Skin Cowboy Hat", "The van that brakes in front of you: open its doors, kill the alligator and save the driver." },
    { "x-luchador", 1, "Clothing", "Luchador Mask", "Beat the Gentrifier at the wrestling ring in Hamlet. On the table in his trailer." },
    { "x-dumpster", 1, "Weapon", "Dumpster K17 MCD", "The lawyer in the dumpster, Vice City. Help with the pills; about three meetings on, take your share from the bag.", item = "k-9e7557a0", unsure = true },
    { "x-laird", 1, "Weapon", "Hunter's Laird 350", "Two hunters southwest of Hamlet. Drive the wounded one to hospital.", item = "k-50b817d4", unsure = true },
    { "x-dogwatch", 1, "Clothing", "Beach Dog's Watch", "Dalton Island beach in the morning, alone. Follow the dog.", unsure = true },
    { "x-cpd", 1, "Weapon", "CPD Moreland 850", "Get arrested by the police on Capri. As you break out, take it from the open trunk of a police car.", item = "k-a9d4522f", unsure = true },
    -- Chapter 1, before Coming Home
    { "x-groceries", 1, "Mission", "Pick Up Groceries", "Shop for the day Lucia comes home.", before = "Coming Home", task = 0x30d513e9 },
    { "x-flowers", 1, "Mission", "Flowers for a Lady", "Get flowers for Lucia.", before = "Coming Home", task = 0xf51ef13e },
    { "x-chop", 1, "Mission", "Get the Chop", "The haircut before you pick Lucia up.", before = "Coming Home", task = 0x55224cae },
    { "x-lucia", 1, "Mission", "Lucia's Clothes", "Pick them up from Andy.", before = "Coming Home", task = 0xe77dd015 },
    { "x-repairs", 1, "Other", "Repairs on Jason's House", "Fix the steps, the roof, the railing and the wall.", before = "Coming Home", unsure = true },
    -- Chapter 1, before Swamped
    { "x-shades", 1, "Clothing", "Lucia's Sunglasses", "On the middle deck of the yacht.", during = "Day Release", unsure = true },
    { "x-clockin", 1, "Mission", "Clock In", "Offer Lucia the ride as Building a Life ends.", before = "Swamped" },
    { "x-clockout", 1, "Mission", "Clock Out", "After Day Release, pick Lucia up from work by car, before 4 pm.", before = "Swamped" },
    { "x-bell", 1, "Mission", "Ring the Bell!", "Answer Cal's text and drive him home. Buy the Rusty Anchor shirt and cap there. Some still got it a little later.", before = "Swamped", unsure = true },
    -- Chapter 1, before Tourist Trap
    { "x-donniegun", 1, "Weapon", "Donnie's H&L .38", "In the trunk of Donnie's car. Take it before you destroy the car.", during = "Don Gone", item = "k-d6587a06" },
    { "x-donnieshades", 1, "Clothing", "Donnie's Aviators", "On a shelf by the bathroom. Save them at a wardrobe, to be safe.", during = "Don Gone" },
    { "x-necklace", 1, "Mission", "Lucia's Necklace", "$475 at The Siren's Chest, after Feng Shui. Early is safer.", before = "Tourist Trap", unsure = true, task = 0x64957eea },
    { "x-keylento", 1, "Clothing", "Key Lento Yard Sale", "T-shirt, sneakers and glasses. Buy all of it in one visit.", before = "Tourist Trap", unsure = true },
    { "x-rum", 1, "Mission", "Get Shirley's Rum", "From Three Sheets Liquor. Raises Focus.", before = "Tourist Trap" },
    { "x-scooter", 1, "Mission", "Steal the Scooter", "A day or more after Shirley's rum. Opens up her Penumbra.", before = "Tourist Trap" },
    { "x-balcony", 1, "Other", "Meditate on the Balcony", "The morning after Down to Earth: say yes to Lucia.", before = "Tourist Trap" },
    { "x-lostdrugs", 1, "Mission", "Find the Lost Drugs", "Four places in the swamp, after Down to Earth.", before = "Tourist Trap", unsure = true, task = 0x79e44764 },
    { "x-donniedrugs", 1, "Mission", "Donnie's Lost Drugs", "After Swamped: the sunken boat north of Key Lento.", before = "Tourist Trap", task = 0xb2ad7e36 },
    { "x-savings", 1, "Other", "Family Savings", "Put $5,000 in, and spend or bank the rest: what you carry and stash is lost.", before = "Tourist Trap", unsure = true },
    -- Chapter 1, before chapter 2
    { "x-andy", 1, "Clothing", "Andy's Jacket", "Right after Tourist Trap: call Andy, and get to her car unseen.", during = "Home Sweet Home", unsure = true },
    { "x-enduro", 1, "Vehicle", "Enduro and Kayak", "Ultimate Edition: use them now, they are only around in chapter 1.", before = "What's in the Bag?", till = "chapter 2", unsure = true },

    -- Chapter 2, no closing point
    { "x-alvan", 2, "Clothing", "Alvan's Glasses", "Missing Person: go back to the trophy room with both, take them as Jason, save them at a wardrobe.", who = "Jason" },
    { "x-stanley", 2, "Clothing", "Stanley Engines Cap", "Alone: Caleb on a green tractor, between the Starlet Motel and Frogswater. Spray his old boss's house." },
    { "x-bunny", 2, "Clothing", "Bunny Pajamas", "Retest Freddie's Defenses, alone. Stay in the bunker.", who = "Lucia" },
    { "x-briefs", 2, "Clothing", "Jackson's Briefs", "Win three golds in one Griffin challenge, then shoot Jackson only where it hurts most. You get one of three designs." },
    { "x-ufo", 2, "Stat", "UFO Abduction", "Health, Stamina and Focus. Alone, about 2 am, empty car near the Starlet Motel. Finish it and free the alien.", who = "Lucia" },
    { "x-hazmat", 2, "Clothing", "Hazmat Mask, Boots and Gloves", "Leave the mission in the suit. One of the two can have it.", during = "Buddy...?", glitch = true },
    { "x-sal", 2, "Vehicle", "Sal's Chino", "Kingpin Bowling, Port Gellhorn: keep Sal alive and drive him home.", item = "s-sals-chino" },
    { "x-pgyard", 2, "Clothing", "Port Gellhorn Yard Sale", "Orchard Avenue, with the Genuine Cowboy Hat. Buy all of it in one visit.", unsure = true },
    { "x-vrwatch", 2, "Clothing", "VR Gamer's Watch", "House near Manatee's Rest, Key Lento, alone: the safe in the hallway.", who = "Lucia" },
    { "x-highway", 2, "Vehicle", "Highwayman Sanchez", "Comes with Twist Wrist, Smash, Grab. You can hardly miss it.", item = "s-highwayman-sanchez" },
    -- Chapter 2, before Slam Dunk
    { "x-ambulance", 2, "Mission", "Ambulance Chaser", "The barn east of the Starlet Motel.", before = "Slam Dunk", done = 0x43449fd5 },
    { "x-vicki", 2, "Other", "Vicki's Dance", "Go to Delights straight after Girls' Trip, before any other mission.", before = "Slam Dunk" },
    { "x-moses", 2, "Vehicle", "Moses' Free Registration", "The first one can be free.", before = "Slam Dunk", glitch = true },
    -- Chapter 2, before Checking Out
    { "x-buggy", 2, "Vehicle", "Wyman's Dominator Buggy", "Ultimate Edition. Help Wyman at the Starlet Motel, do Thrillbillies; a day later it is at Watson Bay.", before = "Checking Out", item = "k-fbc312fd" },
    { "x-stripper", 2, "Clothing", "Jason's Stripper Outfit", "Keep it on after the mission.", during = "Afternoon Delight", who = "Jason", glitch = true },
    { "x-linda", 2, "Other", "Pay Linda", "Only if she has the necklace: pay her for it.", before = "Checking Out" },
    { "x-gutterball", 2, "Weapon", "Gutterball Moreland 850", "On the motel bed. Missed it? Kingpin Bowling should have it too.", during = "Checking Out", item = "k-a0bb0fa6", unsure = true },

    -- Chapter 3, no closing point
    { "x-chino", 3, "Vehicle", "Beast Chino", "Emails at Poppers in Watson Bay and at BURG give the code, 7304: Evergreen Cabin, Lake Tallaloko. Scan it at once.", item = "s-beast-chino" },
    { "x-chase", 3, "Mission", "No Paws Clause", "Miramar Drive, Crosstown, 9 pm to 4 am. Keep Chase alive, and take the Furry DW-9, not the cash.", item = "k-879291fc" },
    { "x-sahara", 3, "Clothing", "Sahara Mirage Cap", "Deliver all three parcels of the driver who crashed." },
    { "x-billy", 3, "Clothing", "Billy's Outfit and Black Gloves", "Keep them on after the mission.", during = "Mall Rats", who = "both", glitch = true },
    { "x-dubsta", 3, "Vehicle", "Dre'Quan's Dubsta", "The wide black one, after the jump over the canal. Park it, finish the mission, then register it.", during = "Mall Rats" },
    { "x-freecall", 3, "Mission", "This Is a Free Call From...", "Pick Shayna up. It shows for a short time, in chapter 3 or 4.", who = "Lucia", unsure = true },
    { "x-pete", 3, "Weapon", "Pete's KZ-59", "In Pete's hangar, before you take off. Opens after Company Property, in chapter 3 or 4.", during = "Passing the Torch", item = "k-2c65966e" },
    { "x-gene", 3, "Clothing", "Gene's Watch", "The naked man in Ocean Beach, evening or night. Choose Cover for Gene." },
    { "x-1010", 3, "Vehicle", "1010 Murals and Cheetah", "Wait for the @1010 post, after Dealer's Choice. Photograph all five in one go; garage code 1010.", before = "Sinfrontera National Bank", item = "s-cheetah-1010", unsure = true },
    -- Chapter 3, before The Cartel Heist
    { "x-yagorace", 3, "Mission", "Race Against Yago", "Go as soon as the hourglass is on the map: some lost it well before the heist.", before = "The Cartel Heist", unsure = true },
    { "x-yagocar", 3, "Vehicle", "Yago's Elegy", "After Brother to Brother. Park or register it right away.", before = "The Cartel Heist", item = "s-yagos-elegy" },
    { "x-growler", 3, "Vehicle", "Vanessa's Growler", "Bayside, laptop: Muffins, Queen, 15. Then the garage in La Perle, code 92665.", before = "The Cartel Heist", item = "s-vanessas-growler" },
    { "x-halifax", 3, "Mission", "Dubious Provenance 2 and 3", "Give Halifax the statue in part 1. The reward is a '32 Hustler, and a watch.", before = "The Cartel Heist", all = { 0x5c00d590, 0xae78970f, 0xf17f1279 } },
    { "x-gil", 3, "Weapon", "Gil's Kalinga .50", "In the safe you practise on.", during = "Safe Word", item = "k-64572c77" },
    { "x-monty", 3, "Weapon", "Monty's 1922", "On the floor of the photo room, before you leave the warehouse. A later chance is not reliable.", during = "The Missing Link", item = "k-95587c52" },
    -- Chapter 3, before chapter 4
    { "x-skull", 3, "Clothing", "Skull Mask", "Keep it after the heist.", during = "The Cartel Heist", who = "both", glitch = true },
    { "x-selina", 3, "Other", "Pay Selina", "Mansion robbery event in Ocean Beach. Pay her BuckMe request now: a bug can block it later.", before = "Another Life", till = "chapter 4" },

    -- Chapter 4, no closing point
    { "x-injection", 4, "Stat", "The Injection", "Strength. It is offered once, in its mission: say yes.", who = "Lucia", unsure = true },
    -- Chapter 4, before Power Play
    { "x-pool", 4, "Mission", "Pool Day", "Talk to Lucia on the balcony of the Y Hotel before any other story mission. Don't walk away from Eddie.", before = "Power Play" },
    { "x-eddie", 4, "Mission", "Attend Eddie Acosta's Party", "Eddie texts a few days after Pool Day.", before = "Power Play" },
    { "x-felipe", 4, "Mission", "Bad Driver!", "After Party Hard, not with a Perfect Heist. Spare Felipe: his Impaler comes later.", before = "Power Play", task = 0x0aabbf63 },
    { "x-gloves", 4, "Clothing", "Blue Surgical Gloves", "Keep them on after the mission.", during = "Fresh Evidence", who = "Jason", glitch = true },
    { "x-company", 4, "Vehicle", "Company Car", "You choose one of them, for good.", during = "Company Cars", unsure = true },
    { "x-nola", 4, "Clothing", "Nola's Outfit", "You choose one of two, for good.", during = "Watch It", unsure = true },
    -- Chapter 4, before Sunset
    { "x-furia", 4, "Vehicle", "Dragon Gate Furia", "Sleep at the Y Hotel and leave by the front door, every morning until it stands there.", before = "Sunset", item = "s-dragon-gate-furia" },
    { "x-dwnply", 4, "Weapon", "DWNPLY's K17", "At the end choose Stay, then go back into the room.", during = "Headliners", item = "k-520e3438" },
    { "x-kd", 4, "Vehicle", "KD's SFB 1000", "Dre'Quan's gift, after Photo/Shoot. Fetch it before the chapter ends, to be safe.", before = "Sunset", item = "s-kds-sfb-1000", unsure = true },
    { "x-lmg", 4, "Weapon", "Francisco's LMG 6", "On the ground by the crashed truck, before you get to the van.", during = "VCIA Takedown", item = "k-9c1bf672" },
    { "x-nate", 4, "Clothing", "Nate's Slogan T-shirt", "Look for it in the mission.", during = "VCIA Takedown", unsure = true },

    -- Chapter 5
    { "x-mattia", 5, "Mission", "Help Mattia", "Say yes and drive to the hospital.", during = "VC Baby" },
    { "x-couple", 5, "Other", "Relationship", "How the two stand is fixed from here on, and counts for the ending.", before = "Protective Custody" },
}

return { side = SIDE, list = LIST }
