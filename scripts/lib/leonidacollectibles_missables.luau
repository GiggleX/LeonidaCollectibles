--!nonstrict
-- The missables: what can be missed for good, and when it closes. This file is meant to be edited.
--
-- One line each:  { id, chapter, kind, name, what to do, ... }
--   id       any short text that no other line has. Ticks are saved under it, so leave it as it is once you use the mod.
--   chapter  the chapter whose list it is in; with no closing point it is under Any Chapter, and this is where it starts.
--            Later chapters stay hidden in the menu until you reach them.
--   kind     Mission, Stat, Weapon, Vehicle, Clothing, Animal or Other: the groups inside a list, in this order
-- and then, where it applies:
--   before   the story mission that closes it, by its name in leonidacollectibles_story.luau
--   during   the mission it is in: once that one is done, it is gone. A story mission, or one of SIDE below
--   till     another word for `before` in the menu, such as "chapter 2"
--   who      "Jason", "Lucia" or "both"
--   glitch   true: only a glitch gets it
--   unsure   true: sources disagree, or nobody has checked
--   doubt    what exactly is uncertain, shown as a warning; each unsure one has it
--   worn     true: the doubt about all clothes of chapter 1 (WORN below) goes for it too
--   wait     2: not ticked by itself before chapter 2, as clothes of chapter 1 may be gone after it
--   link     the guide for a glitch; post = true: the list on Reddit, which has the steps
--   part     the code of the one part of a mission in several parts that closes it
--   item     the id of a spot in another list of this mod: found there, ticked here
--   done     the code of a mission the game records: done there, ticked here
--   task     the code of a side job the game marks as done: done there, ticked here
--   all      { code, code }: a job in several parts, ticked once every one of these missions is done
--   plain    the name while story and tasks are hidden, where the usual one is a mission's
--   opens    the mission after which it can be done, or the name of another line: a message says so when that one is done
--   clock    a limit in game time, for that message and the menu
--   spot     the id of a place on another list, for the route
--   door     the last mission before which there is free roam, where that is not the closing one: warned before this one instead
--   eaten    { code, "charjason" }: ticked once this character has had one
-- Neither before nor during: one chance, but no closing point.
--
-- Started from "GTA 6 all missables guide" (https://www.reddit.com/r/grandtheftauto/comments/1ytprkb/gta_6_all_missables_guide/),
-- checked against other guides, and written anew. Its route for the upgrades is credited there to Gatabud (YouTube).

local SIDE = {
    ["Bring Out the Chimp"] = 0xc14e510a,
    ["Buddy...?"] = 0xd1d619dd,
    ["Twin Flames"] = 0x143ade4f,
    ["Mall Rats"] = 0x845ad609,
    ["Passing the Torch"] = 0x4ac3eb03,
}

-- One doubt that goes for the clothes of chapter 1.
local WORN = "Clothes from chapter 1 may be gone from the wardrobe in chapter 2: reports differ. Make a manual save first."

-- What to do, step by step, by id: a numbered list in the menu.
local STEPS = {
    -- Glitches without a guide of their own
    ["x-trashvest"] = {
        "Make a manual save, then start Twin Flames as Jason.",
        "Once you have the truck, drive it to a store with a dressing room, before you do anything else.",
        "Put on any glasses and take them off again.",
        "Change your shoes.",
        "Go to the T-shirts and turn on \"show jacket\": the jacket is the vest. Then pick a T-shirt.",
        "Save the outfit.",
        "Finish the mission.",
    },
    ["x-gloves"] = {
        "Make a manual save, then play Fresh Evidence as Jason, up to the escape in the speedboat.",
        "Don't lose the police too early: that starts a cutscene, and the glitch no longer works.",
        "Go to the Eris store and buy any hat. Put it on and take it off again.",
        "Go back to Dre'Quan and wait for the cutscene.",
        "You still wear the outfit. Go straight to a clothing store and save it.",
    },
    ["x-hivis"] = {
        "Before the mission: buy the 7th Avenue Garage in Salton and park one of Lucia's cars in it.",
        "Save a few outfits to the trunk of that car.",
        "Make a manual save, then start Power Play.",
        "When you are told to steal a vehicle, don't take one on the highway. Jump off the highway: now you have to lose the police.",
        "Go to your garage, open the trunk of your car and change into one of the saved outfits.",
        "Finish the mission.",
        "Switch back to Lucia, open the trunk again and put on the outfit that is not saved.",
        "Go to Suburban. Put any glasses on and off, then change shoes and pants.",
        "Save the outfit. The respirator is gone then, the vest and the gloves stay.",
    },
    -- Other entries with several steps
    ["x-polar"] = { "Go to the Free the Bear protest near Grayson.", "Have the driver open the doors, or shoot the lock.", "Study the bear while you set it free, so that it counts." },
    ["x-w10"] = { "Go to the Sunlite Motel alone, between 12 and 1 pm.", "Try the locked door upstairs.", "Walk through the alley at the back, around to the front.", "After the shooting, go up again and take the gun from the floor." },
    ["x-hellspawn"] = { "Go to the garage in north Port Gellhorn alone, after midnight.", "Win the fight.", "When you wake up, take the shotgun by the throne before you leave the camp." },
    ["x-lccap"] = { "Take the job Collect Chemicals for Kyle.", "Pay the whole $5,000. Don't bargain." },
    ["x-aimtru"] = { "Fish from a boat near Key Lento until Larry Fry shows up.", "Help him test the Finbuster." },
    ["x-diablo"] = { "Look for a woman who shouts at a Pollo Diablo or Taco Bomb drive-thru.", "Knock her out.", "Go inside: the manager gives you the cap of that restaurant." },
    ["x-gator"] = { "A van brakes right in front of you: hit it from behind, so that its doors open.", "Kill the alligator.", "Save the driver." },
    ["x-luchador"] = { "Go to the wrestling ring in Hamlet and knock on the trailer twice.", "Beat the Gentrifier.", "Take the mask from the table in his trailer before you leave." },
    ["x-dumpster"] = { "Look out for a lawyer who jumps out of a dumpster in Vice City, often while the police are after you.", "Give him pills the first time.", "Later, carry drugs or jewelry in a stash bag and share when he asks.", "Take the gun, usually at the third meeting." },
    ["x-laird"] = { "Look for two hunters who argue on the dirt roads southwest of Hamlet. Not there? Come back later.", "Get their truck and drive the wounded one to hospital.", "He gives you the rifle." },
    ["x-dogwatch"] = { "Walk along the beach alone in the morning, until you hear a dog bark.", "Follow it to what it has hidden.", "Take the watch." },
    ["x-bell"] = { "Cal texts you on the way to Swamped.", "Go to the Rusty Anchor before you meet Brian.", "Drive Cal home.", "Get the Rusty Anchor shirt and cap at the bar." },
    ["x-donnieshades"] = { "Take the glasses from the shelf by the bathroom in his trailer.", "Keep them on.", "Go to a wardrobe and save them." },
    ["x-alvan"] = { "Go back to the trophy room with both, as Jason. Alone, it ends another way.", "As Jason, take the glasses from Alvan's body and keep them on.", "Go straight to a wardrobe and save them." },
    ["x-sal"] = { "When you hear shots in Port Gellhorn, look for an old man who was hit.", "Help him, and keep him alive in the fight at Kingpin Bowling.", "Drive him home.", "Register the car or park it in a garage." },
    ["x-vrwatch"] = { "Go to the house near Manatee's Rest as Lucia, alone.", "If somebody plays a VR game inside, sneak past.", "Take the watch from the safe in the hallway before you leave." },
    ["x-chino"] = { "Photograph the emails at Poppers in Watson Bay.", "Photograph the emails in BURG, under water west of Mile Zero Air Station.", "Enter 7304 upstairs in the Evergreen Cabin at Lake Tallaloko.", "The car is outside when you leave. Scan it at once, then register it or park it in a garage." },
    ["x-1010"] = { "After Dealer's Choice, check Snapmatic often and scroll far down.", "Open the @1010 post as soon as you see it.", "Photograph all five murals right away.", "Open the garage with 1010." },
    ["x-yagorace"] = { "Early in chapter 3, do Join a Street Race.", "Do Bumper to Bumper as Jason.", "Some days later Yago texts. Go as soon as the hourglass is on the map." },
    ["x-chase"] = { "Go around Miramar Drive between 9 pm and 4 am.", "Quickly offer the one in the fox costume a ride.", "Choose the gun, not the cash." },
    ["x-dubsta"] = { "In the mission, take the car right after the bikes jump the canal.", "Lose the police.", "Park it in your own garage.", "Finish the mission, then register the car." },
    ["x-growler"] = { "On the laptop in Bayside, enter Muffins, Queen and 15.", "Read the message from Unknown.", "Go to the garage in La Perle and enter 92665.", "Register the car at once." },
    ["x-gene"] = { "Pick up the naked man in Ocean Beach, in the evening or at night.", "Drive him home.", "When his wife asks, choose Cover for Gene.", "Take the watch." },
    ["x-felipe"] = { "After Party Hard, start Bad Driver!", "Spare Felipe.", "Later, do Collect Felipe's Gift.", "Register the car or park it in a garage." },
    ["x-furia"] = { "Sleep at the Y Hotel.", "Leave by the front door in the morning.", "No car there? Do it again the next day.", "Got it: register it or park it in a garage." },
}

local LIST = {
    -- Chapter 1, no closing point
    { "x-polar", 1, "Animal", "Polar Bear", "Free the Bear protest near Grayson: have the driver open the doors, or shoot the lock. Study it while you set it free.", item = "a-polarbear" },
    { "x-dodoscap", 1, "Clothing", "Dodos Rising Cap", "Free the Bear protest near Grayson: the bear attacks a protester, who drops it.", worn = true, wait = 2 },
    { "x-orca", 1, "Animal", "Orca", "Study it at the Oceanarium on Catalan Key, before the Dodos Rising missions set it free.", item = "a-orca" },
    { "x-clive", 1, "Clothing", "Clive's Bucket Hat", "On the dock beside the empty cage, at the end of the mission.", during = "Bring Out the Chimp", worn = true, wait = 2 },
    { "x-w10", 1, "Weapon", "Little Friend W-10", "Sunlite Motel, west of Muscle Sands, from 12 to 1 pm. Come alone; after the shooting it lies upstairs.", item = "k-555e2464" },
    { "x-hobo", 1, "Weapon", "Marabunta Grande Hobo", "Behind the pawn shop in Hamlet, only while the hostage event runs.", item = "k-d7979f08" },
    { "x-ff50", 1, "Weapon", "Island Poacher FF-50", "Hyde Island, alone. Search the hunter before you leave.", item = "k-811509a3" },
    { "x-dig", 1, "Clothing", "Dig The Truth + Hollow Earth T-shirts", "Andrew's stall west of Emerald Springs. Buy both on your first visit.", worn = true, wait = 2 },
    { "x-senator", 1, "Clothing", "Senator Mask", "Rococo Rich robbery in Ocean Beach: look in the trunk of the van.", worn = true, wait = 2 },
    { "x-mint", 1, "Clothing", "Mint 3 Hole Ski Mask", "Ayoka Jewelers, while the robbers in bikinis are there: in a glass cabinet.", worn = true, wait = 2 },
    { "x-drug", 1, "Stat", "Experimental Drug", "Health. Radar base at Mill Station. There is a single dose, so choose who takes it.", who = "Jason" },
    { "x-mushroom", 1, "Stat", "Magic Mushroom", "Stamina. Orange container at Lake Tallaloko; walk the maze to its end.", who = "Jason", unsure = true, doubt = "Who gets it: most guides say only the one who eats it, one says both." },
    { "x-flush", 1, "Stat", "The Final Flush", "Stamina. Scan a No Flushers poster and go into the chamber. It may work once with each of them.", who = "Jason", done = 0xd4f31cf4, plain = "Stamina Upgrade", unsure = true, doubt = "Whether both can get it, one after the other." },
    { "x-hellspawn", 1, "Weapon", "Hellspawn Comshot 12", "Circles of Hell garage, north Port Gellhorn, alone at night. By the throne; take it before you go.", item = "k-ec552a26" },
    { "x-brainwasher", 1, "Weapon", "Brainwasher 1922", "Beside the TV at the end of Project Rumba.", item = "k-5a297b68" },
    { "x-lccap", 1, "Clothing", "LC Cycles Cap", "Collect Chemicals for Kyle: pay the whole $5,000.", worn = true, wait = 2 },
    { "x-strawberry", 1, "Stat", "Mutated Strawberry", "Stamina. Kyle offers it after the chemicals job: eat it then.", who = "Jason", eaten = { 0x24ef3d35, "charjason" }, unsure = true, doubt = "Whether it lasts: most guides say for good, one says only for a while." },
    { "x-aimtru", 1, "Clothing", "Aimtru Boonie Hat", "Finbuster's event: fish from a boat near Key Lento.", worn = true, wait = 2 },
    { "x-diablo", 1, "Clothing", "Pollo Diablo Cap / Taco Bomb Cap", "Knock out the woman who shouts at the drive-thru, then talk to the manager.", unsure = true, doubt = "Whether you can get both caps in one game.", worn = true, wait = 2 },
    { "x-gator", 1, "Clothing", "Gator Skin Cowboy Hat", "The van that brakes in front of you: open its doors, kill the alligator and save the driver.", worn = true, wait = 2 },
    { "x-luchador", 1, "Clothing", "Luchador Mask", "Beat the Gentrifier at the wrestling ring in Hamlet. On the table in his trailer.", worn = true, wait = 2 },
    { "x-dumpster", 1, "Weapon", "Dumpster K17 MCD", "The lawyer in the dumpster, Vice City. Help with the pills; about three meetings on, take your share from the bag.", item = "k-9e7557a0", unsure = true, doubt = "How many meetings it takes, and whether he comes back if you refuse him." },
    { "x-laird", 1, "Weapon", "Hunter's Laird 350", "Two hunters southwest of Hamlet. Drive the wounded one to hospital.", item = "k-50b817d4", unsure = true, doubt = "Whether they come back if you refuse to help." },
    { "x-dogwatch", 1, "Clothing", "Beach Dog's Watch", "In the morning, alone, along the beach: Dalton Island or Ocean Beach. Follow the barking dog.", unsure = true, doubt = "Whether it can be missed at all." },
    { "x-cpd", 1, "Weapon", "CPD Moreland 850", "Get arrested by the police on Capri. As you break out, take it from the open trunk of a police car.", item = "k-a9d4522f", unsure = true, doubt = "Whether you get a second chance. Few guides name it." },
    -- Chapter 1, before Coming Home
    { "x-groceries", 1, "Mission", "Pick Up Groceries", "Shop for the day Lucia comes home.", before = "Coming Home", task = 0x30d513e9, opens = "Feng Shui" },
    { "x-flowers", 1, "Mission", "Flowers for a Lady", "Get flowers for Lucia.", before = "Coming Home", task = 0xf51ef13e, opens = "Feng Shui" },
    { "x-chop", 1, "Mission", "Get the Chop", "The haircut before you pick Lucia up.", before = "Coming Home", task = 0x55224cae, opens = "Feng Shui" },
    { "x-lucia", 1, "Mission", "Lucia's Clothes", "Pick them up from Andy.", before = "Coming Home", task = 0xe77dd015, opens = "Feng Shui" },
    { "x-repairs", 1, "Other", "Repairs on Jason's House", "Fix the steps, the roof, the railing and the wall.", before = "Coming Home", unsure = true, doubt = "Whether they still count after Coming Home." },
    -- Chapter 1, before Swamped
    { "x-shades", 1, "Clothing", "Lucia's Sunglasses", "Middle deck of the yacht: talk to the couple by the railing, before you go on.", during = "Day Release", wait = 2 },
    { "x-clockin", 1, "Mission", "Clock In", "Offer Lucia the ride as Building a Life ends.", before = "Swamped", opens = "Building a Life", clock = "In the morning, at the house.", unsure = true, doubt = "When she can be asked: only as Building a Life ends, or on a later morning too." },
    { "x-clockout", 1, "Mission", "Clock Out", "After Day Release, pick Lucia up from work by car, before 4 pm.", before = "Swamped", opens = "Day Release", clock = "Usually the day after: Lucia calls. Be at the Key Lento community center by car before 4 pm.", unsure = true, doubt = "Whether she calls at all: not every game has it, and nobody knows why." },
    { "x-bell", 1, "Mission", "Ring the Bell!", "Answer Cal's text and drive him home. Buy the Rusty Anchor shirt and cap there. Some still got it a little later.", before = "Swamped", opens = "Day Release", clock = "Cal texts on the way to Swamped.", unsure = true, doubt = "Whether it still works after Swamped: some players say so.", worn = true },
    -- Chapter 1, before Tourist Trap
    { "x-donniegun", 1, "Weapon", "Donnie's H&L .38", "In the trunk of Donnie's car. Take it before you destroy the car.", during = "Don Gone", item = "k-d6587a06" },
    { "x-donnieshades", 1, "Clothing", "Donnie's Aviators", "On a shelf by the bathroom. Save them at a wardrobe, to be safe.", during = "Don Gone", unsure = true, doubt = "Whether you have to save them at a wardrobe to keep them.", worn = true, wait = 2 },
    { "x-necklace", 1, "Mission", "Lucia's Necklace", "$475 at The Siren's Chest, after Feng Shui. Early is safer.", before = "Tourist Trap", door = "Coming Home", task = 0x64957eea, opens = "Feng Shui", unsure = true, doubt = "When it ends: before Coming Home or before Tourist Trap. The earlier one is safe." },
    { "x-keylento", 1, "Clothing", "Key Lento Yard Sale", "T-shirt, sneakers and glasses. Buy all of it in one visit.", before = "Tourist Trap", unsure = true, doubt = "Whether the sale comes back, after you buy something or in a later chapter.", worn = true, wait = 2 },
    { "x-rum", 1, "Mission", "Get Shirley's Rum", "From Three Sheets Liquor. Raises Focus.", before = "Tourist Trap", opens = "Unwanted Attention" },
    { "x-scooter", 1, "Mission", "Steal the Scooter", "A day or more after Shirley's rum. Opens up her Penumbra.", before = "Tourist Trap", opens = "Get Shirley's Rum", clock = "Shirley asks a day or more after the rum." },
    { "x-balcony", 1, "Other", "Meditate on the Balcony", "The morning after Down to Earth: say yes to Lucia.", before = "Tourist Trap", opens = "Down to Earth", clock = "Usually the next morning.", unsure = true, doubt = "How long she asks: it does not always come the next morning." },
    { "x-lostdrugs", 1, "Mission", "Find the Lost Drugs", "Four places in the swamp, after Down to Earth.", before = "Tourist Trap", task = 0x79e44764, opens = "Down to Earth", unsure = true, doubt = "How long Donnie buys them: until Clear Skies or until Swamped." },
    { "x-donniedrugs", 1, "Mission", "Donnie's Lost Drugs", "After Swamped: the sunken boat north of Key Lento.", before = "Tourist Trap", task = 0xb2ad7e36, opens = "Swamped" },
    { "x-savings", 1, "Other", "Family Savings", "Put $5,000 in, and spend or bank the rest: what you carry and stash is lost.", before = "Tourist Trap", door = "Recalibration", unsure = true, doubt = "Whether money in BuckMe checking is lost too, and whether you can still roam after Recalibration." },
    -- Chapter 1, before chapter 2
    { "x-andy", 1, "Clothing", "Andy's Jacket", "Right after Tourist Trap: call Andy, and get to her car unseen.", during = "Home Sweet Home", opens = "Tourist Trap", unsure = true, doubt = "Whether you can still get it without calling her: one guide says so.", wait = 2 },
    { "x-enduro", 1, "Vehicle", "Enduro and Kayak", "Ultimate Edition: use them now, they are only around in chapter 1.", before = "What's in the Bag?", till = "chapter 2", door = "Tourist Trap" },

    -- Chapter 2, no closing point
    { "x-alvan", 2, "Clothing", "Alvan's Glasses", "Missing Person: go back to the trophy room with both, take them as Jason, save them at a wardrobe.", who = "Jason" },
    { "x-stanley", 2, "Clothing", "Stanley Engines Cap", "Alone: Caleb on a green tractor, between the Starlet Motel and Frogswater. Spray his old boss's house." },
    { "x-bunny", 2, "Clothing", "Bunny Pajamas", "Retest Freddie's Defenses, alone. Stay in the bunker.", who = "Lucia" },
    { "x-briefs", 2, "Clothing", "Jackson's Briefs", "Win all three golds in one Griffin challenge, then shoot Jackson only where it hurts most. De'Luge Swimwear sells them afterwards." },
    { "x-ufo", 2, "Stat", "UFO Abduction", "Health, Stamina and Focus. Alone, about 2 am, empty car near the Starlet Motel. Finish it and free the alien.", who = "Lucia", unsure = true, doubt = "Who gets it: only the one who does it, or both." },
    { "x-hazmat", 2, "Clothing", "Hazmat Mask, Boots and Gloves", "Leave the mission in the suit. One of the two can have it.", during = "Buddy...?", glitch = true, link = "https://www.reddit.com/r/GTA6/comments/1yjlyh0/i_believe_i_have_found_a_way_to_keep_the_hazmat/" },
    { "x-sal", 2, "Vehicle", "Sal's Chino", "Kingpin Bowling, Port Gellhorn: keep Sal alive and drive him home.", item = "s-sals-chino" },
    { "x-pgyard", 2, "Clothing", "Port Gellhorn Yard Sale", "Orchard Avenue, with the Genuine Cowboy Hat. Buy all of it in one visit.", unsure = true, doubt = "Whether the sale comes back, after you buy something or in a later chapter." },
    { "x-vrwatch", 2, "Clothing", "VR Gamer's Watch", "House near Manatee's Rest, Key Lento, alone: the safe in the hallway.", who = "Lucia" },
    { "x-highway", 2, "Vehicle", "Highwayman Sanchez", "Comes with Twist Wrist, Smash, Grab. You can hardly miss it.", item = "s-highwayman-sanchez" },
    -- Chapter 2, before Slam Dunk
    { "x-ambulance", 2, "Mission", "Ambulance Chaser", "The barn east of the Starlet Motel.", before = "Slam Dunk", done = 0x43449fd5, opens = "What's in the Bag?" },
    { "x-vicki", 2, "Other", "Vicki's Dance", "Go to Delights straight after Girls' Trip, before any other mission.", before = "Slam Dunk", opens = "Girls' Trip", clock = "The same day. Don't sleep, skip time or start a mission.", unsure = true, doubt = "At what hour she dances: guides name times from 3 to 6:30 pm." },
    { "x-moses", 2, "Vehicle", "Moses' Free Registration", "The first one is free, and a glitch lets you use it on a vehicle Moses normally refuses.", before = "Slam Dunk", glitch = true, opens = "Girls' Trip", unsure = true, doubt = "How long it works: only during the mission Moses, or until Slam Dunk.", link = "https://www.reddit.com/r/gtaglitches/comments/1ytkpn8/gta_6_how_to_register_normally_unobtainable/" },
    -- Chapter 2, before Checking Out
    { "x-buggy", 2, "Vehicle", "Wyman's Dominator Buggy", "Ultimate Edition. Help Wyman at the Starlet Motel, do Thrillbillies; a day later it is at Watson Bay.", before = "Checking Out", item = "k-fbc312fd", unsure = true, doubt = "Whether you have to help him at the motel first. Do it to be safe." },
    { "x-stripper", 2, "Clothing", "Jason's Stripper Outfit", "Agree to dance for Mario, and keep it on after the mission.", during = "Afternoon Delight", who = "Jason", glitch = true, link = "https://www.reddit.com/r/GTA6unmoderated/s/hHJHcMo6zE" },
    { "x-linda", 2, "Other", "Pay Linda", "Only if she has the necklace: pay her for it.", before = "Checking Out" },
    { "x-gutterball", 2, "Weapon", "Gutterball Moreland 850", "On the motel bed. Missed it? Kingpin Bowling should have it too.", during = "Checking Out", item = "k-a0bb0fa6", unsure = true, doubt = "Whether Kingpin Bowling has a second one." },

    -- Chapter 3, no closing point
    { "x-chino", 3, "Vehicle", "Beast Chino", "Emails at Poppers in Watson Bay and at BURG give the code, 7304: Evergreen Cabin, Lake Tallaloko. Scan it at once.", item = "s-beast-chino" },
    { "x-chase", 3, "Mission", "No Paws Clause", "Miramar Drive, Crosstown, 9 pm to 4 am. Keep Chase alive, and take the Furry DW-9, not the cash.", item = "k-879291fc" },
    { "x-sahara", 3, "Clothing", "Sahara Mirage Cap", "Deliver all three parcels of the driver who crashed." },
    { "x-billy", 3, "Clothing", "Billy's Outfit and Black Gloves", "Keep them on after the mission.", during = "Mall Rats", who = "both", glitch = true, link = "https://www.reddit.com/r/GTA6/comments/1ys645f/how_to_save_the_mall_rats_gloves_jumpsuit_and_the/" },
    { "x-dubsta", 3, "Vehicle", "Dre'Quan's Dubsta", "The wide black one, after the jump over the canal. Park it, finish the mission, then register it.", during = "Mall Rats" },
    { "x-freecall", 3, "Mission", "This Is a Free Call From...", "Pick Shayna up. It shows for a short time, in chapter 3 or 4.", who = "Lucia", opens = "Lawyer Up", clock = "Drive near Hamlet as Lucia. If you decline the call, it does not come back. Go at once.", unsure = true, doubt = "When it comes, chapter 3 or 4, and how long it stays." },
    { "x-pete", 3, "Weapon", "Pete's KZ-59", "In Pete's hangar, before you take off. Don't leave Pete behind in Company Property: it can lock you out.", during = "Passing the Torch", item = "k-2c65966e", unsure = true, doubt = "When he calls: late in chapter 3 or in chapter 4." },
    { "x-gene", 3, "Clothing", "Gene's Watch", "The naked man in Ocean Beach, evening or night. Choose Cover for Gene.", unsure = true, doubt = "Whether you can still find it on his back balcony if you tell on him." },
    { "x-1010", 3, "Vehicle", "1010 Murals and Cheetah", "Wait for the @1010 post, after Dealer's Choice. Photograph all five in one go; garage code 1010.", before = "Sinfrontera National Bank", item = "s-cheetah-1010", opens = "Dealer's Choice", clock = "After Dealer's Choice: check Snapmatic often, and scroll far down.", unsure = true, doubt = "When the post comes and when it goes. Some lost it before Hidden Charges, a few saw it in chapter 4." },
    -- Chapter 3, before The Cartel Heist
    { "x-yagorace", 3, "Mission", "Race Against Yago", "Go as soon as the hourglass is on the map: some lost it well before the heist.", before = "The Cartel Heist", opens = "Bumper to Bumper", clock = "Yago texts some days later. Go as soon as the hourglass is there.", unsure = true, doubt = "How long it stays: nobody has measured it." },
    { "x-yagocar", 3, "Vehicle", "Yago's Elegy", "After Brother to Brother. Park or register it right away.", before = "The Cartel Heist", item = "s-yagos-elegy", opens = "Brother to Brother", unsure = true, doubt = "Whether Brother to Brother still comes if you miss the race." },
    { "x-growler", 3, "Vehicle", "Vanessa's Growler", "Bayside, laptop: Muffins, Queen, 15. Read the message from Unknown. Then the garage in La Perle, code 92665. Register the car at once.", before = "The Cartel Heist", door = "The Cartel Heist", item = "s-vanessas-growler", opens = "Welcome to Vice City", unsure = true, doubt = "Whether you keep it: a bug takes the keypad or the car away in some games." },
    { "x-halifax", 3, "Mission", "Dubious Provenance 2 and 3", "Give Halifax the statue. Refused? You can still call him until the chapter ends. The reward is a '32 Hustler.", before = "The Cartel Heist", all = { 0x5c00d590, 0xae78970f, 0xf17f1279 }, opens = "Dubious Provenance" },
    { "x-gil", 3, "Weapon", "Gil's Kalinga .50", "In the safe you practise on.", during = "Safe Word", item = "k-64572c77" },
    { "x-monty", 3, "Weapon", "Monty's 1922", "On the floor of the photo room, before you leave the warehouse. A later chance is not reliable.", during = "The Missing Link", item = "k-95587c52", unsure = true, doubt = "Whether there is a second chance at the alligator pool." },
    -- Chapter 3, before chapter 4
    { "x-skull", 3, "Clothing", "Skull Mask", "Before the mission, take all masks out of the trunk with both, so that it says 0/3.", during = "The Cartel Heist", who = "both", glitch = true, link = "https://www.reddit.com/r/GTA6/comments/1ys645f/how_to_save_the_mall_rats_gloves_jumpsuit_and_the/" },
    { "x-selina", 3, "Other", "Pay Selina", "Mansion robbery event in Ocean Beach. Pay her BuckMe request now: a bug can block it later.", before = "Another Life", till = "chapter 4", door = "Ocean Beach", unsure = true, doubt = "Whether you can still pay in chapter 4: with BuckMe Premium a bug can block it." },

    -- Chapter 4, no closing point
    { "x-injection", 4, "Stat", "The Injection", "Strength. It is offered once, in its mission: say yes.", who = "Lucia", opens = "Heavy Lifting", unsure = true, doubt = "Whether it is offered again if you refuse." },
    -- Chapter 4, before Power Play
    { "x-pool", 4, "Mission", "Pool Day", "Talk to Lucia on the balcony of the Y Hotel before any other story mission. Don't walk away from Eddie.", before = "Lawyer Up", opens = "Another Life", clock = "Do it at once. If you do another story mission first, it is gone." },
    { "x-eddie", 4, "Mission", "Attend Eddie Acosta's Party", "Eddie texts a few days after Pool Day.", before = "Power Play", opens = "Another Life", unsure = true, doubt = "When it closes: no guide names a mission. Before Power Play is our guess." },
    { "x-felipe", 4, "Mission", "Bad Driver!", "After Party Hard, not with a Perfect Heist. Spare Felipe: his Impaler comes later.", before = "Power Play", task = 0x0aabbf63, opens = "Party Hard" },
    { "x-gloves", 4, "Clothing", "Blue Surgical Gloves", "In the speedboat, don't lose the police yet. At Eris, buy a hat, put it on and off. Go to Dre'Quan, then save the outfit in a clothing store.", during = "Fresh Evidence", who = "Jason", glitch = true, unsure = true, doubt = "When you may lose the police: the list only says not too early.", link = "https://www.reddit.com/r/grandtheftauto/comments/1ytprkb/gta_6_all_missables_guide/", post = true },
    { "x-company", 4, "Vehicle", "Company Car", "You choose one of them, for good.", during = "Company Cars", unsure = true, doubt = "Whether the choice is really for good." },
    { "x-nola", 4, "Clothing", "Nola's Outfit", "You choose one of two, for good.", during = "Watch It", unsure = true, doubt = "Whether the choice is really for good." },
    -- Chapter 4, before Sunset
    { "x-furia", 4, "Vehicle", "Dragon Gate Furia", "Sleep at the Y Hotel and leave by the front door, every morning until it stands there.", before = "Sunset", item = "s-dragon-gate-furia", unsure = true, doubt = "On which morning it comes: it is random, more likely late in the chapter." },
    { "x-dwnply", 4, "Weapon", "DWNPLY's K17", "At the end choose Stay, then go back into the room.", during = "Headliners", item = "k-520e3438" },
    { "x-kd", 4, "Vehicle", "KD's SFB 1000", "Dre'Quan's gift, after Photo/Shoot. Fetch it before the chapter ends, to be safe.", before = "Sunset", item = "s-kds-sfb-1000", opens = "Photo/Shoot", unsure = true, doubt = "Whether it goes away with the chapter." },
    { "x-lmg", 4, "Weapon", "Francisco's LMG 6", "On the ground by the crashed truck, before you get to the van.", during = "VCIA Takedown", item = "k-9c1bf672" },
    { "x-nate", 4, "Clothing", "Nate's Slogan T-shirt", "Look for it in the mission.", during = "VCIA Takedown", unsure = true, doubt = "Where exactly it is, and whether you can get it later." },

    -- Chapter 5
    { "x-mattia", 5, "Mission", "Help Mattia", "Say yes and drive to the hospital. If you refuse twice, the chance is gone.", during = "VC Baby" },
    { "x-couple", 5, "Other", "Relationship", "How the two stand is fixed from here on, and counts for the ending.", before = "Protective Custody" },
    -- Added later, all chapters
    { "x-trashvest", 1, "Clothing", "Trash Man Vest", "Drive the truck to a shop with a dressing room first. Glasses on and off, change shoes, T-shirts with the jacket shown: save the outfit.", during = "Twin Flames", who = "Jason", glitch = true, worn = true, wait = 2, link = "https://www.reddit.com/r/grandtheftauto/comments/1ytprkb/gta_6_all_missables_guide/", post = true },
    { "x-collar", 1, "Clothing", "Explosive Collar", "Hyde Island, alone: a glitch lets you keep it.", glitch = true, worn = true, wait = 2, link = "https://www.reddit.com/r/gtaglitches/comments/1ylkd5w/gta_6_keep_the_hyde_island_explosive_collar/" },
    { "x-hivis", 4, "Clothing", "Hi-Vis Vest and Black Gloves", "First: the garage on 7th Avenue in Salton, her car in it, outfits in its trunk. In the mission jump off the highway, go there and change.", during = "Power Play", who = "Lucia", glitch = true, link = "https://www.reddit.com/r/grandtheftauto/comments/1ytprkb/gta_6_all_missables_guide/", post = true },
    { "x-trailercash", 1, "Other", "Cash in the Camper Trailer", "Search the trailer at Donnie's camp before you take the seaplane.", during = "Gone Fishing" },
    { "x-cigars", 1, "Other", "Macizo Cigars", "Mandy throws the box out. Pick it up in the street as you leave.", during = "Pipework" },
    { "x-arnold", 1, "Other", "Arnold's Thanks", "Let him live: $10,000 in chapter 4.", during = "Hey Arnold!" },
    { "x-donniefence", 1, "Other", "Sell to Donnie", "He pays more than Brian.", before = "Clear Skies", unsure = true, doubt = "When he stops buying: Clear Skies or Swamped. The earlier one is safe." },
    { "x-housebooks", 1, "Other", "Magazines in Jason's House", "Five: by the bed, two in the living room, in the shed and on the back deck. Other copies exist later on.", before = "Tourist Trap", spot = "book--2351--5518" },
    { "x-retrobuild", 1, "Vehicle", "Ganado Retro Build", "Ultimate Edition: free at Coastal Auto Care, after Just a Scratch. Only in chapter 1.", before = "Tourist Trap", till = "chapter 2" },
    { "x-slamcash", 2, "Other", "Bill's Cash", "On him, at the airstrip.", during = "Slam Dunk", unsure = true, doubt = "How much it is: one guide says about $1,000." },
    { "x-motelerrands", 2, "Mission", "Lucia's Motel Errands", "Pick Up a Gun, New Look and How Do I Look?", before = "Checking Out", unsure = true, doubt = "Whether they end with the motel: one source only." },
    { "x-motelbooks", 2, "Other", "Magazines at the Starlet Motel", "Help Me Help You Help Me at the reception, Children of Wizard Wang in the cafeteria. Other copies exist.", before = "Checking Out", spot = "book--5329-3445" },
    { "x-motelcards", 2, "Other", "Trading Cards at the Starlet Motel", "Kitchen fridge, washer in the laundry room, floor by the toilet at the reception.", before = "Checking Out", unsure = true, doubt = "Whether the card by the toilet can be found elsewhere. The other two can." },
    { "x-halifaxwatch", 3, "Clothing", "Halifax's Watch", "He offers it only the first time he asks for the statue. Say yes then.", during = "Dubious Provenance", part = 0x5c00d590 },
    { "x-atmjobs", 3, "Mission", "Yasmani's ATM Jobs", "Go when he tells you.", opens = "Meet the Heders", unsure = true, doubt = "How long they stay: said to be one day." },
    { "x-checkmasks", 3, "Clothing", "Masks from Andrea's Table", "Two pairs, and you can only take one.", during = "Credit Check" },
    { "x-redbag", 3, "Other", "Boobie's Red Bag", "On the table in the first room. Take it before you leave the room: $3,500.", during = "Bricked Up" },
    { "x-perfect", 3, "Other", "Perfect Heist", "Question Monty to the end, then bag all ten big stacks. It rules out Bad Driver! later.", during = "The Cartel Heist", unsure = true, doubt = "What exactly it takes: one source for the details." },
    { "x-hotelcars", 3, "Vehicle", "Cars in Front of the Y Hotel", "Expensive cars for Randy's list. Once you live there, you can't take them.", before = "Ocean Beach", unsure = true, doubt = "Which cars stand there. The same models are found elsewhere too." },
    { "x-bathbook", 3, "Other", "Passion B.C. in the Apartment", "The magazine by the bathtub in the Bayside apartment. Another copy exists.", before = "Ocean Beach" },
    { "x-together", 4, "Other", "Things to Do Together", "From Making Gainz until after VCIA Takedown, Jason and Lucia only meet in their hotel room.", before = "Making Gainz" },
    { "x-squalo", 4, "Vehicle", "Squalo at Washington Beach", "Ultimate Edition: the boat at the dock.", before = "Sunset", unsure = true, doubt = "Whether it goes away with the chapter." },
    { "x-doggiecash", 5, "Other", "Cash in the Storage Room", "Look behind the Storage door before you board the ship.", during = "Doggie Bag", unsure = true, doubt = "Whether it is there every time: one source only." },
    { "x-millions", 5, "Other", "Two Million in Family Savings", "One of the endings needs it. The amount is fixed once you go into Abe's office.", before = "Protective Custody" },
}

return { side = SIDE, list = LIST, worn = WORN, steps = STEPS }
