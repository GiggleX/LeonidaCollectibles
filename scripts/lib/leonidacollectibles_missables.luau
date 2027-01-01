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
        "Make a manual save, then start *Twin Flames* as Jason.",
        "Once you have the truck, drive it to a store with a dressing room, before you do anything else.",
        "Put on any glasses and take them off again.",
        "Change your shoes.",
        "Go to the T-shirts and turn on \"show jacket\": the jacket is the vest. Then pick a T-shirt.",
        "Save the outfit.",
        "Finish the mission.",
    },
    ["x-gloves"] = {
        "Make a manual save, then play *Fresh Evidence* as Jason, up to the escape in the speedboat.",
        "Don't lose the police too early: that starts a cutscene, and the glitch no longer works.",
        "Go to the Eris store and buy any hat. Put it on and take it off again.",
        "Go back to Dre'Quan and wait for the cutscene.",
        "You still wear the outfit. Go straight to a clothing store and save it.",
    },
    ["x-hivis"] = {
        "Before the mission: buy the 7th Avenue Garage in Salton and park one of Lucia's cars in it.",
        "Save a few outfits to the trunk of that car.",
        "Make a manual save, then start *Power Play*.",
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
    ["x-hellspawn"] = { "Go to the garage in north Port Gellhorn alone, after midnight, from chapter 2 on.", "Win the fight.", "When you wake up, take the shotgun by the throne before you leave the camp." },
    ["x-lccap"] = { "Take the job Collect Chemicals for Kyle.", "Pay the whole $5,000. Don't bargain." },
    ["x-aimtru"] = { "Fish from a boat near Key Lento until Larry Fry shows up.", "Test the Finbuster, but don't throw it onto his boat: if the boat blows up, the hat is gone.", "Climb onto his boat and take the hat before he leaves." },
    ["x-diablo"] = { "Look for a woman who shouts at a Pollo Diablo or Taco Bomb drive-thru.", "Knock her out.", "Go inside: the manager gives you the cap of that restaurant." },
    ["x-gator"] = { "A van brakes right in front of you: hit it from behind, so that its doors open.", "Kill the alligator.", "Save the driver." },
    ["x-luchador"] = { "Go to the wrestling ring in Hamlet and knock on the trailer twice.", "Beat the Gentrifier.", "Take the mask from the table in his trailer before you leave." },
    ["x-dumpster"] = { "Look out for a lawyer who jumps out of a dumpster in Vice City, often while the police are after you.", "Give him pills the first time.", "Later, carry drugs or jewelry in a stash bag and share when he asks.", "Take the gun, usually at the third meeting." },
    ["x-laird"] = { "Look for two hunters who argue on the dirt roads southwest of Hamlet. Not there? Come back later.", "Get their truck and drive the wounded one to hospital.", "He gives you the rifle. You can also shoot both and take it." },
    ["x-dogwatch"] = { "Walk along the beach alone in the morning, until you hear a dog bark.", "Follow it to what it has hidden.", "Take the watch." },
    ["x-bell"] = { "Cal texts you on the way to *Swamped*.", "Go to the Rusty Anchor before you meet Brian.", "Drive Cal home.", "Get the Rusty Anchor shirt and cap at the bar." },
    ["x-donnieshades"] = { "Take the glasses from the shelf by the bathroom in his trailer.", "Keep them on.", "Go to a wardrobe and save them." },
    ["x-alvan"] = { "Go back to the trophy room with both, as Jason. Alone, it ends another way.", "Take the glasses from Alvan's body and keep them on.", "Go straight to a wardrobe and save them." },
    ["x-sal"] = { "When you hear shots in Port Gellhorn, look for an old man who was hit.", "Help him, and keep him alive in the fight at Kingpin Bowling.", "Drive him home.", "Register the car or park it in a garage." },
    ["x-vrwatch"] = { "Go to the house near Manatee's Rest as Lucia, alone.", "If somebody plays a VR game inside, sneak past.", "Take the watch from the safe in the hallway before you leave." },
    ["x-tigershirt"] = { "Do the event at the Sunlite Motel, see *Little Friend W-10*.", "Find the red Cereza Manana at the docks behind The Savannah, in the south of Waxman Island.", "Open the trunk from behind, before you get in, and take the shirt." },
    ["x-cereza"] = { "Do the event at the Sunlite Motel, see *Little Friend W-10*. The car drives off.", "Find it at the docks behind The Savannah, in the south of Waxman Island.", "Scan it, and take the shirt from the trunk.", "To keep the car, register it or park it in a garage. That works from chapter 2 on." },
    ["x-skullsdom"] = { "Drive around the Rialto Islands at night until you find a police stop where the driver makes funny noises.", "Wait until the driver steals the police car.", "Take the Dominator and register it or park it in a garage." },
    ["x-sandking"] = { "Finish *Quit Your Job, Sell Your House*.", "Don't sell the truck.", "Register it or park it in a garage." },
    ["x-childgloves"] = {
        "Make a manual save, then start *Child's Play*.",
        "At the start, drive Lucia to the Vice City Firearms store nearby.",
        "Buy glasses and take them off again. If you can't buy any, retry the checkpoint and drive there again.",
        "Buy any T-shirt and put it on.",
        "Finish the mission. It doesn't matter if she wears something else in between.",
        "Switch to Lucia and save the outfit at the wardrobe. You can change the rest later, the gloves stay.",
    },
    ["x-chino"] = { "Photograph the emails at Poppers in Watson Bay.", "Photograph the emails in BURG, under water west of Mile Zero Air Station.", "Enter 7304 upstairs in the Evergreen Cabin at Lake Tallaloko.", "The car is outside when you leave. Scan it at once, then register it or park it in a garage." },
    ["x-1010"] = { "After *Dealer's Choice*, check *Snapmatic* often and scroll far down.", "Open the @1010 post as soon as you see it. Photos from before don't count.", "Photograph all five murals right away.", "Open the garage at Southside Storage with 1010." },
    ["x-yagorace"] = { "Early in chapter 3, do *Join a Street Race*.", "Do *Bumper to Bumper* as Jason.", "Some days later Yago texts. Go as soon as the hourglass is on the map." },
    ["x-chase"] = { "Go around Miramar Drive between 9 pm and 4 am.", "Quickly offer the one in the fox costume a ride.", "Choose the gun, not the cash." },
    ["x-dubsta"] = { "In the mission, take the wide black car right after the bikes jump the canal.", "Check the name at the bottom: Dre'Quan's Dubsta.", "Lose the police.", "Park it in your own garage.", "Finish the mission, then register the car." },
    ["x-growler"] = { "On the laptop in Bayside, enter Muffins, Queen and 15.", "Read the message from Unknown.", "Go to the garage in La Perle and enter 92665.", "Register the car at once." },
    ["x-gene"] = { "Pick up the naked man in Ocean Beach, in the evening or at night.", "Drive him home.", "When his wife asks, choose Cover for Gene.", "Take the watch." },
    ["x-felipe"] = { "Wait for Andrea's text after *Party Hard*.", "Find Felipe in the bar in Millport and catch him.", "Decide: $20,000 if he dies, his car if he lives." },
    ["x-furia"] = { "Sleep at the Y Hotel.", "Leave by the front door in the morning.", "No car there? Do it again the next day.", "Got it: register it or park it in a garage." },
    ["x-ff50"] = { "Go to Hyde Island alone and survive the hunt.", "Take the rifle from the hunter's body.", "Only then leave the island." },
    ["x-hobo"] = { "Look for a hostage situation behind the pawn shop in Hamlet.", "Deal with it while it runs.", "Take the shotgun before you leave." },
    ["x-drug"] = { "Go to the radar base at Mill Station, north of Watson Bay.", "Take the drug with the character who should get the health." },
    ["x-mushroom"] = { "Find the orange container at Lake Tallaloko.", "Eat the mushroom.", "Walk the maze to its end: starting it is not enough." },
    ["x-flush"] = { "Scan a No Flushers poster in a public toilet and answer the text.", "Meet Dr. Merle at Frank's Waffles, Tequesta.", "Go into the chamber." },
    ["x-cpd"] = { "Let the police on Capri arrest you, best after *Coffee Break*.", "Break out of the cage.", "Take the shotgun from the open trunk of the police car before you leave." },
    ["x-strawberry"] = { "Take the job *Collect Chemicals for Kyle*.", "Bring him the van.", "Eat the strawberry he offers, with the character who should get the stamina." },
    ["x-groceries"] = { "Open the map after *Feng Shui*.", "Buy the groceries and bring them home." },
    ["x-lucia"] = { "After *Feng Shui*, go to Andy.", "Take Lucia's clothes home." },
    ["x-necklace"] = { "Go to The Siren's Chest in south Key Lento, next to the barber.", "Buy the necklace for $475, engraving included." },
    ["x-shades"] = { "On the yacht, stop on the middle deck.", "Talk to the couple by the railing near the stairs.", "Take the sunglasses before you look for Mattia." },
    ["x-clockout"] = { "Wait for Lucia's call, usually the day after *Day Release*, and say yes.", "Drive to the Key Lento community center by car.", "Be there before 4 pm." },
    ["x-donniegun"] = { "At Donnie's trailer, open the trunk of the car.", "Take the revolver.", "Only then load the bag and get rid of the car." },
    ["x-rum"] = { "Talk to Shirley, near Jason's house.", "Buy the Salty Squid at Three Sheets Liquor.", "Bring it to Shirley." },
    ["x-scooter"] = { "Do *Get Shirley's Rum* first.", "Wait a day or more, until Shirley asks again.", "Peggy lives behind Shirley, across the water. Take the scooter from the driveway.", "Drive it through the porch into Shirley's house." },
    ["x-balcony"] = { "In the morning after *Down to Earth*, talk to Lucia in the kitchen.", "Follow her to the balcony.", "Accept when she asks you to join." },
    ["x-lostdrugs"] = { "Search the four areas on the map: Recreation Area, Burned Houses, Pelican Valley and Thorpe Adventures.", "Don't lose the bag.", "Sell it to Donnie, or to Brian later." },
    ["x-donniedrugs"] = { "Take a boat to the search area off the north coast of Key Lento, after *Swamped*.", "Dive to the boat in its southeast part and open the compartment at the back.", "Sell the bag at Brian's Lockup for $1,200." },
    ["x-savings"] = { "Open BuckMe on the phone.", "Move money to Family Savings until it holds $5,000.", "Spend the rest on weapons: they stay." },
    ["x-andy"] = { "When Lucia has to flee, call Andy at once.", "Go to Andy's car on foot, without being seen.", "Leave with Andy." },
    ["x-keylento"] = { "Go east of Jason's house and look for a yellow yard sale arrow: a pink house with a blue canopy.", "Buy the T-shirt ($12), the sneakers ($7) and the glasses ($2) right away: the sale does not come back." },
    ["x-trailercash"] = { "Search the trailer at Donnie's camp for cash.", "Only then take the seaplane." },
    ["x-cigars"] = { "Fix the sink.", "Outside, pick up the box Mandy throws into the street." },
    ["x-lyle"] = { "Go to the shed in Bonanza, north of the MacAlister Gold Mine.", "Open the trunk of Martha's Vamos and take the revolver.", "Only then take the car." },
    ["x-merman"] = { "Take a boat to the island in the Shoeless Keys, to its southeast tip.", "Go between 6 am and 8 pm. Nobody there? Come back another time.", "Put your weapon away and talk to him.", "Say yes, and use the spray bottle on his tail." },
    ["x-iguana"] = { "Follow the shots in the forest east of Port Gellhorn, near the road works, between 6 am and 7 pm. Four more locations are possible.", "Do the warm-up and take the rifle.", "Fill your Focus and save.", "Take the $100 bet and stay until the end." },
    ["x-kylejobs"] = { "Read the pilot flyer at the Starlet Motel and call Kyle.", "Save before you go to McKittrick Farm.", "Keep Kyle and the plane safe. If one is lost, load that save." },
    ["x-ambulance"] = { "Go to the barn east of the Starlet Motel.", "Get rid of the ambulance before you call Dunk." },
    ["x-vicki"] = { "When *Girls' Trip* is over, go straight back to Delights as Lucia.", "Watch the stage until Vicki's turn, in the afternoon." },
    ["x-officer"] = { "In the mission, say yes when Mario needs a dancer.", "Wait until Delights is open again, in chapter 3.", "Take the card from the bathroom there." },
    ["x-linda"] = { "Go to the reception of the Starlet Motel as Lucia.", "Pay the whole bill at once. It goes up when you wait.", "Linda gives the necklace back." },
    ["x-buggy"] = { "As Lucia, help Wyman with the car at the Starlet Motel.", "Do *Thrillbillies*.", "A day later, fetch the buggy in Watson Bay." },
    ["x-gutterball"] = { "When the mission starts, turn to the bed.", "Take the shotgun before you leave the room." },
    ["x-slamcash"] = { "After the fight at the airstrip, search Bill.", "Only then leave with the pills." },
    ["x-motelcards"] = { "Kitchen: Victor Maravilla, on the fridge.", "Laundry room: Bryson Powers, on a washer.", "Reception: Vicki, on the floor by the toilet." },
    ["x-bunny"] = { "Find Freddie's bunker and go in as Lucia, alone.", "Finish the test.", "Choose Stay when Freddie asks." },
    ["x-halifaxwatch"] = { "Take the statue to Halifax.", "Say yes the first time he asks for it.", "The watch is yours as a deposit." },
    ["x-halifax"] = { "Give Halifax the statue. If you refused, call him before *The Cartel Heist*.", "Do the next two jobs.", "The '32 Hustler is the reward." },
    ["x-yagocar"] = { "Do *Brother to Brother*, Yago's last job.", "The car is yours, whether you try to save Yago or not.", "Drive it to a garage or register it at once." },
    ["x-atmjobs"] = { "Bring a car with a winch: Yasmani's own Rancher behind the shop has one.", "Go to the Megamart, the casino and the Xero Gas station on the same day.", "Pull each ATM out and empty it." },
    ["x-gil"] = { "Do all three practice rounds, don't stop early.", "Open the safe.", "Take the pistol and the $1,500." },
    ["x-monty"] = { "Beat the first attacker.", "Go back into the photo room.", "Take the pistol before you go on." },
    ["x-redbag"] = { "In the first room, go to the end of the table.", "Take the red bag before you go on: you can't come back." },
    ["x-kyle"] = { "When it comes to the choice, don't shoot Kyle.", "Later, you can meet Kyle at the Farm Fix Meth Lab." },
    ["x-freecall"] = { "As Lucia, drive near Hamlet and take Shayna's call.", "Say yes and drive to the prison at once.", "Bring Shayna to Southside." },
    ["x-pete"] = { "Finish *Company Property* and don't leave Pete behind.", "Wait for Pete to call Jason, then start the mission.", "In Pete's hangar, go through the red door at the back.", "Take the rifle from the table.", "Open the safe with 3718.", "Only then take off." },
    ["x-pool"] = { "Wake up in the Y Hotel, go out to the balcony and talk to Lucia.", "Agree to go to the pool.", "At the bar, let Eddie finish." },
    ["x-impaler"] = { "Spare Felipe in *Bad Driver!*", "Wait for his text.", "Fetch the car by the chapel in Millport.", "Register it or park it in a garage." },
    ["x-kd"] = { "Finish *Photo/Shoot* and wait some days for Dre'Quan's text.", "Go behind the Pay 'n' Spray in La Perle.", "Take the bike and register it." },
    ["x-dwnply"] = { "After the fight with DWNPLY, choose to stay in the club.", "Go past the DJ booth to the storage room, left of the stairs.", "Take the pistol in the room behind it." },
    ["x-lmg"] = { "In the last fight, go to the crashed truck.", "Take the gun from the ground next to Francisco.", "Only then go to the van." },
    ["x-nate"] = { "While Lucia is undercover, answer Nate's calls and be nice.", "After *VCIA Takedown*, wait for his text.", "Look in Lucia's wardrobe." },
    ["x-mattia"] = { "When Mattia asks for help, say yes.", "Drive to the hospital at once: you have a few minutes." },
    ["x-doggiecash"] = { "Before you board the ship, look for the door marked Storage.", "Take the cash behind it." },
    ["x-skull"] = { "Before the mission, take all masks out of the trunk with both, so that it says 0/3.", "Finish the mission.", "Put on the mask from the item wheel.", "Go to a wardrobe and save the outfit before you change masks." },
}

local LIST = {
    -- Chapter 1, no closing point
    { "x-polar", 1, "Animal", "Polar Bear", "Free the Bear protest near Grayson: have the driver open the doors, or shoot the lock. Study it while you set it free.", item = "a-polarbear" },
    { "x-dodoscap", 1, "Clothing", "Dodos Rising Cap", "Free the Bear protest near Grayson: the bear attacks a protester, who drops it.", worn = true, wait = 2 },
    { "x-orca", 1, "Animal", "Orca", "Study it at the Oceanarium on Catalan Key, before the Dodos Rising missions set it free.", item = "a-orca" },
    { "x-clive", 1, "Clothing", "Clive's Bucket Hat", "On the dock beside the empty cage, at the end of the mission. The Dodos Rising protesters by the freeway south of VCIA give you the mission.", during = "Bring Out the Chimp", worn = true, wait = 2 },
    { "x-w10", 1, "Weapon", "Little Friend W-10", "Sunlite Motel, west of Muscle Sands, from 12 to 1 pm. Come alone; after the shooting it lies upstairs.", item = "k-555e2464" },
    { "x-hobo", 1, "Weapon", "Marabunta Grande Hobo", "Behind the pawn shop in Hamlet, only while the hostage event runs.", item = "k-d7979f08" },
    { "x-ff50", 1, "Weapon", "Island Poacher FF-50", "Hyde Island, alone. Search the hunter before you leave.", item = "k-811509a3" },
    { "x-dig", 1, "Clothing", "Dig The Truth + Hollow Earth T-shirts", "Andrew's stall west of Emerald Springs. Buy both on your first visit: later the stall falls into a sinkhole.", worn = true, wait = 2 },
    { "x-senator", 1, "Clothing", "Senator Mask", "Rococo Rich robbery in Ocean Beach: look in the trunk of the van.", worn = true, wait = 2 },
    { "x-mint", 1, "Clothing", "Mint 3 Hole Ski Mask", "Ayoka Jewelers, while the robbers in bikinis are there: in a glass cabinet.", worn = true, wait = 2 },
    { "x-drug", 1, "Stat", "Experimental Drug", "Health. Radar base at Mill Station. There is a single dose, so choose who takes it.", who = "Jason" },
    { "x-mushroom", 1, "Stat", "Magic Mushroom", "Stamina. Orange container at Lake Tallaloko; walk the maze to its end.", who = "Jason", unsure = true, doubt = "Who gets it: most guides say only the one who eats it, one says both." },
    { "x-flush", 1, "Stat", "The Final Flush", "Stamina. Scan a No Flushers poster and go into the chamber. It may work once with each of them.", who = "Jason", done = 0xd4f31cf4, plain = "Stamina Upgrade", unsure = true, doubt = "Whether both can get it: one guide says the other one can come back later." },
    { "x-hellspawn", 2, "Weapon", "Hellspawn Comshot 12", "Circles of Hell garage, north Port Gellhorn, alone at night. By the throne; take it before you go.", item = "k-ec552a26" },
    { "x-brainwasher", 1, "Weapon", "Brainwasher 1922", "Beside the TV at the end of Project Rumba.", item = "k-5a297b68" },
    { "x-lccap", 2, "Clothing", "LC Cycles Cap", "*Collect Chemicals for Kyle*: pay the whole $5,000." },
    { "x-strawberry", 2, "Stat", "Mutated Strawberry", "Stamina. Kyle offers it after the chemicals job: eat it then.", who = "Jason", eaten = { 0x24ef3d35, "charjason" }, unsure = true, doubt = "Whether it lasts: most guides say for good, one says only for a while." },
    { "x-aimtru", 1, "Clothing", "Aimtru Boonie Hat", "On Larry Fry's boat, in the Finbuster event: fish from a boat near Key Lento. Take the hat before he leaves.", worn = true, wait = 2 },
    { "x-diablo", 1, "Clothing", "Pollo Diablo Cap / Taco Bomb Cap", "Knock out the woman who shouts at the drive-thru, then talk to the manager.", unsure = true, doubt = "Whether you can get both caps in one game.", worn = true, wait = 2 },
    { "x-gator", 1, "Clothing", "Gator Skin Cowboy Hat", "The van that brakes in front of you: open its doors, kill the alligator and save the driver.", worn = true, wait = 2 },
    { "x-luchador", 1, "Clothing", "Luchador Mask", "Beat the Gentrifier at the wrestling ring in Hamlet. On the table in his trailer.", worn = true, wait = 2 },
    { "x-dumpster", 1, "Weapon", "Dumpster K17 MCD", "The lawyer in the dumpster, Vice City. Help with the pills; about three meetings on, take your share from the bag.", item = "k-9e7557a0", unsure = true, doubt = "How many meetings it takes, and whether he comes back if you refuse him." },
    { "x-laird", 1, "Weapon", "Hunter's Laird 350", "Two hunters southwest of Hamlet. Drive the wounded one to hospital.", item = "k-50b817d4", unsure = true, doubt = "Whether they come back if you refuse to help." },
    { "x-dogwatch", 1, "Clothing", "Beach Dog's Watch", "In the morning, alone, along the beach: Dalton Island or Ocean Beach. Follow the barking dog.", unsure = true, doubt = "Whether it can be missed at all." },
    { "x-cpd", 1, "Weapon", "CPD Moreland 850", "Get arrested by the police on Capri, then break out. In the open trunk of a police car, with your own gear.", item = "k-a9d4522f", unsure = true, doubt = "When it starts: guides say after *Coffee Break*. Whether you get a second chance is not known." },
    -- Chapter 1, before Coming Home
    { "x-groceries", 1, "Mission", "Pick Up Groceries", "Shop for the day Lucia comes home.", before = "Coming Home", task = 0x30d513e9, opens = "Feng Shui" },
    { "x-flowers", 1, "Mission", "Flowers for a Lady", "Get flowers for Lucia.", before = "Coming Home", task = 0xf51ef13e, opens = "Feng Shui" },
    { "x-chop", 1, "Mission", "Get the Chop", "The haircut before you pick Lucia up.", before = "Coming Home", task = 0x55224cae, opens = "Feng Shui" },
    { "x-lucia", 1, "Mission", "Lucia's Clothes", "Pick them up from Andy.", before = "Coming Home", task = 0xe77dd015, opens = "Feng Shui" },
    { "x-repairs", 1, "Other", "Repairs on Jason's House", "Fix the steps, the roof, the railing and the wall.", before = "Coming Home" },
    -- Chapter 1, before Swamped
    { "x-shades", 1, "Clothing", "Lucia's Sunglasses", "Middle deck of the yacht: talk to the couple by the railing, before you go on.", during = "Day Release", wait = 2 },
    { "x-clockin", 1, "Mission", "Clock In", "Offer Lucia the ride as *Building a Life* ends.", before = "Swamped", opens = "Building a Life", clock = "At the house, between 7 and 10 am.", unsure = true, doubt = "Whether she can be asked again on a later morning: the game files suggest it." },
    { "x-clockout", 1, "Mission", "Clock Out", "After *Day Release*, pick Lucia up from work by car, before 4 pm.", before = "Swamped", opens = "Day Release", clock = "Usually the day after: Lucia calls. Be at the Key Lento community center by car, from 1 pm and before 4 pm.", unsure = true, doubt = "Whether she calls at all: not every game has it, and we don't know why." },
    { "x-bell", 1, "Mission", "Ring the Bell!", "Answer Cal's text and drive him home. Buy the Rusty Anchor shirt and cap there. Some still got it a little later.", before = "Swamped", opens = "Day Release", clock = "Cal texts on the way to *Swamped*.", unsure = true, doubt = "Whether it still works after *Swamped*: some players say so.", worn = true },
    -- Chapter 1, before Tourist Trap
    { "x-donniegun", 1, "Weapon", "Donnie's H&L .38", "In the trunk of Donnie's car. Take it before you destroy the car.", during = "Don Gone", item = "k-d6587a06" },
    { "x-donnieshades", 1, "Clothing", "Donnie's Aviators", "On a shelf by the bathroom. Save them at a wardrobe, to be safe.", during = "Don Gone", unsure = true, doubt = "Whether you have to save them at a wardrobe to keep them.", worn = true, wait = 2 },
    { "x-necklace", 1, "Mission", "Lucia's Necklace", "$475 at The Siren's Chest, after *Feng Shui*.", before = "Coming Home", task = 0x64957eea, opens = "Feng Shui", unsure = true, doubt = "When it ends: most guides say before *Coming Home*, one says that you can still buy it until *Tourist Trap*." },
    { "x-keylento", 1, "Clothing", "Key Lento Yard Sale", "T-shirt, sneakers and glasses. The sale comes only once: buy all of it on your first visit.", before = "Tourist Trap", unsure = true, doubt = "If you never saw it in chapter 1, it may still come from chapter 3 on.", worn = true, wait = 2 },
    { "x-rum", 1, "Mission", "Get Shirley's Rum", "A bottle of Salty Squid from Three Sheets Liquor. Raises Focus for good.", before = "Tourist Trap", opens = "Unwanted Attention" },
    { "x-scooter", 1, "Mission", "Steal the Scooter", "A day or more after Shirley's rum. Opens up her Penumbra.", before = "Tourist Trap", opens = "Get Shirley's Rum", clock = "Shirley asks a day or more after the rum." },
    { "x-balcony", 1, "Other", "Meditate on the Balcony", "The morning after *Down to Earth*: talk to Lucia in the kitchen and follow her out. If you miss it, *Learn to Meditate* opens in chapter 2 and counts the same.", before = "Tourist Trap", opens = "Down to Earth", clock = "Usually the next morning.", unsure = true, doubt = "How long she asks: it does not always come the next morning." },
    { "x-lostdrugs", 1, "Mission", "Find the Lost Drugs", "Four search areas in the swamp, after *Down to Earth*. Donnie pays $3,400 for all of it, Brian $2,720.", before = "Tourist Trap", task = 0x79e44764, opens = "Down to Earth", unsure = true, doubt = "How long Donnie buys: until *Clear Skies* or until *Swamped*. Brian buys later too." },
    { "x-donniedrugs", 1, "Mission", "Donnie's Lost Drugs", "After *Swamped*: the sunken boat north of Key Lento.", before = "Tourist Trap", task = 0xb2ad7e36, opens = "Swamped" },
    { "x-savings", 1, "Other", "Family Savings", "Put $5,000 in. It is the only money sure to stay: checking and the stash in the house are lost.", before = "Tourist Trap", door = "Recalibration", unsure = true, doubt = "Whether cash in the wallet stays: most guides say no, one saw it stay in two recordings." },
    -- Chapter 1, before chapter 2
    { "x-andy", 1, "Clothing", "Andy's Jacket", "Right after *Tourist Trap*: call Andy, and get to her car unseen. A boat or another car loses it.", during = "Home Sweet Home", opens = "Tourist Trap", unsure = true, doubt = "Whether you can still get it without calling her: one guide says so.", wait = 2 },
    { "x-enduro", 1, "Vehicle", "Enduro and Kayak", "*Ultimate Edition*: use them now, they are only around in chapter 1.", before = "What's in the Bag?", till = "chapter 2", door = "Tourist Trap" },

    -- Chapter 2, no closing point
    { "x-alvan", 2, "Clothing", "Alvan's Glasses", "Missing Person: go back to the trophy room with both, take them as Jason, save them at a wardrobe.", who = "Jason" },
    { "x-stanley", 2, "Clothing", "Stanley Engines Cap", "Alone: Caleb on a green tractor, between the Starlet Motel and Frogswater. Spray his old boss's house." },
    { "x-bunny", 2, "Clothing", "Bunny Pajamas", "*Retest Freddie's Defenses*, alone: choose Stay in the bunker. His gold Dubsta is yours either way.", who = "Lucia" },
    { "x-briefs", 2, "Clothing", "Jackson's Briefs", "Win all three golds in one Griffin challenge, then shoot Jackson only where it hurts most. De'Luge Swimwear sells them afterwards." },
    { "x-ufo", 2, "Stat", "UFO Abduction", "Raises Health, Stamina and Focus. Go alone to the empty car near the Starlet Motel, about 2 am. Follow the leads and free the alien.", who = "Lucia", unsure = true, doubt = "Who gets it: only the one who does it, or both. And when and where: guides say about 2 am at this car, the game files show eight cars, from 8 pm to 5 am." },
    { "x-hazmat", 2, "Clothing", "Hazmat Mask, Boots and Gloves", "Leave the mission in the suit. One of the two can have it.", during = "Buddy...?", glitch = true, link = "https://www.reddit.com/r/GTA6/comments/1yjlyh0/i_believe_i_have_found_a_way_to_keep_the_hazmat/" },
    { "x-sal", 2, "Vehicle", "Sal's Chino", "Kingpin Bowling, Port Gellhorn: keep Sal alive and drive him home.", item = "s-sals-chino" },
    { "x-pgyard", 2, "Clothing", "Port Gellhorn Yard Sale", "Orchard Avenue, with the Genuine Cowboy Hat. The sale comes only once: buy all of it on your first visit." },
    { "x-vrwatch", 2, "Clothing", "VR Gamer's Watch", "House near Manatee's Rest, Key Lento, alone: the safe in the hallway.", who = "Lucia", unsure = true, doubt = "Whether it still happens here once you met a gamer in another house: the game data suggests not." },
    { "x-highway", 2, "Vehicle", "Highwayman Sanchez", "Comes with *Twist Wrist, Smash, Grab*. You can hardly miss it.", item = "s-highwayman-sanchez" },
    -- Chapter 2, before Slam Dunk
    { "x-ambulance", 2, "Mission", "Ambulance Chaser", "The barn east of the Starlet Motel.", before = "Slam Dunk", done = 0x43449fd5, opens = "What's in the Bag?" },
    { "x-vicki", 2, "Other", "Vicki's Dance", "Go to Delights straight after *Girls' Trip*, before any other mission.", before = "Slam Dunk", opens = "Girls' Trip", clock = "The same day. Don't sleep, skip time or start a mission.", unsure = true, doubt = "At what hour she dances: guides name times from 3 to 6:30 pm." },
    { "x-moses", 2, "Vehicle", "Moses' Free Registration", "The first one is free, and a glitch lets you use it on a vehicle Moses normally refuses.", before = "Slam Dunk", glitch = true, opens = "Girls' Trip", unsure = true, doubt = "How long it works: only during the mission *Moses*, or until *Slam Dunk*.", link = "https://www.reddit.com/r/gtaglitches/comments/1ytkpn8/gta_6_how_to_register_normally_unobtainable/" },
    -- Chapter 2, before Checking Out
    { "x-buggy", 2, "Vehicle", "Wyman's Dominator Buggy", "*Ultimate Edition*. As Lucia, help Wyman with his car at the Starlet Motel, then do *Thrillbillies*.", before = "Checking Out", item = "k-fbc312fd", unsure = true, doubt = "Whether you have to help him at the motel first. Do it to be safe." },
    { "x-stripper", 2, "Clothing", "Jason's Stripper Outfit", "Agree to dance for Mario, and keep it on after the mission.", during = "Afternoon Delight", who = "Jason", glitch = true, link = "https://www.reddit.com/r/GTA6unmoderated/s/hHJHcMo6zE" },
    { "x-linda", 2, "Other", "Pay Linda", "Only if Linda has Lucia's necklace: pay the bill at the reception to get it back. $900 at first, more if you wait.", before = "Checking Out", opens = "Overnight Charges" },
    { "x-gutterball", 2, "Weapon", "Gutterball Moreland 850", "On the motel bed. Missed it? Kingpin Bowling should have it too.", during = "Checking Out", item = "k-a0bb0fa6", unsure = true, doubt = "Whether Kingpin Bowling has a second one: two guides say so." },

    -- Chapter 3, no closing point
    { "x-chino", 2, "Vehicle", "Beast Chino", "Emails at Poppers in Watson Bay and at BURG give the code, 7304: Evergreen Cabin, Lake Tallaloko. Scan it at once.", item = "s-beast-chino", unsure = true, doubt = "From when: one guide says chapter 2, another sends you to Poppers in chapter 3." },
    { "x-chase", 3, "Mission", "No Paws Clause", "Miramar Drive, Crosstown, 9 pm to 4 am. Keep Chase alive, and take the Furry DW-9, not the cash.", item = "k-879291fc" },
    { "x-sahara", 3, "Clothing", "Sahara Mirage Cap", "Find the crashed Sahara truck and deliver all three parcels for the driver. The cap comes later." },
    { "x-billy", 3, "Clothing", "Billy's Outfit and Black Gloves", "Keep them on after the mission.", during = "Mall Rats", who = "both", glitch = true, link = "https://www.reddit.com/r/GTA6/comments/1ys645f/how_to_save_the_mall_rats_gloves_jumpsuit_and_the/" },
    { "x-dubsta", 3, "Vehicle", "Dre'Quan's Dubsta", "The wide black one, after the jump over the canal. Park it, finish the mission, then register it.", during = "Mall Rats" },
    { "x-freecall", 3, "Mission", "This Is a Free Call From...", "Pick Shayna up as soon as she calls. It only stays for a short time.", who = "Lucia", opens = "South Leonida Real Estate", clock = "Shayna can call Lucia from now on, but for most players it is in chapter 4. No call? Drive near Hamlet as Lucia. Once she calls, say yes: it does not come back.", unsure = true, doubt = "When she calls: most players get the call in chapter 4, some in chapter 3. We don't know how long it stays." },
    { "x-pete", 3, "Weapon", "Pete's KZ-59", "Behind the red door in Pete's hangar, before you take off; safe code 3718. Don't leave Pete behind in *Company Property*: it can lock you out.", during = "Passing the Torch", item = "k-2c65966e", who = "Jason", opens = "Company Property", unsure = true, doubt = "When he calls: most guides say chapter 4, one says chapter 3." },
    { "x-gene", 3, "Clothing", "Gene's Watch", "The naked man in Ocean Beach, evening or night. Choose Cover for Gene.", unsure = true, doubt = "Whether you can still find it on his back balcony if you tell on him." },
    { "x-1010", 3, "Vehicle", "1010 Murals and Cheetah", "Wait for the @1010 post, after *Dealer's Choice*, and open it first. Photograph all five in one go; garage code 1010.", before = "Sinfrontera National Bank", item = "s-cheetah-1010", opens = "Dealer's Choice", clock = "After *Dealer's Choice*: check *Snapmatic* often, and scroll far down.", unsure = true, doubt = "When the post comes and when it goes. Some lost it before *Hidden Charges*, a few saw it in chapter 4." },
    -- Chapter 3, before The Cartel Heist
    { "x-yagorace", 3, "Mission", "Race Against Yago", "Go as soon as the hourglass is on the map: some lost it well before the heist.", before = "The Cartel Heist", opens = "Bumper to Bumper", clock = "Yago texts some days later. Go as soon as the hourglass is there.", unsure = true, doubt = "How long it stays: we haven't measured it. The race alone can be missed, Yago's last job seems to come anyway." },
    { "x-yagocar", 3, "Vehicle", "Yago's Elegy", "After *Brother to Brother*. Drive it to a garage or register it right away, or it is gone.", item = "s-yagos-elegy", opens = "Brother to Brother", unsure = true, doubt = "Whether *Brother to Brother* comes if you miss the race: three players say it still did, in chapter 4." },
    { "x-growler", 3, "Vehicle", "Vanessa's Growler", "Bayside, laptop: Muffins, Queen, 15. Read the message from Unknown. Then the garage in La Perle, code 92665. Register the car at once.", before = "The Cartel Heist", door = "The Cartel Heist", item = "s-vanessas-growler", opens = "Welcome to Vice City", unsure = true, doubt = "Whether you keep it: a bug takes the keypad or the car away in some games." },
    { "x-halifax", 3, "Mission", "Dubious Provenance 2 and 3", "Give Halifax the statue. Refused? You can still call him until the chapter ends. The reward is a '32 Hustler.", before = "The Cartel Heist", all = { 0x5c00d590, 0xae78970f, 0xf17f1279 }, opens = "Dubious Provenance" },
    { "x-gil", 3, "Weapon", "Gil's Kalinga .50", "In the safe you practise on.", during = "Safe Word", item = "k-64572c77" },
    { "x-monty", 3, "Weapon", "Monty's 1922", "On the floor of the photo room, before you leave the warehouse. A later chance is not reliable.", during = "The Missing Link", item = "k-95587c52", unsure = true, doubt = "Whether there is a second chance at the alligator pool." },
    -- Chapter 3, before chapter 4
    { "x-skull", 3, "Clothing", "Skull Mask", "Before the mission, take all masks out of the trunk with both, so that it says 0/3.", during = "The Cartel Heist", who = "both", glitch = true, link = "https://www.reddit.com/r/GTA6/comments/1ys645f/how_to_save_the_mall_rats_gloves_jumpsuit_and_the/" },
    { "x-selina", 3, "Other", "Pay Selina", "Mansion robbery event in Ocean Beach. Pay her BuckMe request now: a bug can block it later.", before = "Another Life", till = "chapter 4", door = "Ocean Beach", unsure = true, doubt = "Whether you can still pay in chapter 4: with BuckMe Premium a bug can block it." },

    -- Chapter 4, no closing point
    { "x-injection", 4, "Stat", "The Injection", "Strength. It is offered once, in its mission: say yes. It changes how Lucia looks.", who = "Lucia", opens = "Heavy Lifting", during = "Making Gainz", unsure = true, doubt = "Whether it is offered again if you refuse." },
    -- Chapter 4, before Power Play
    { "x-pool", 4, "Mission", "Pool Day", "Talk to Lucia on the balcony of the Y Hotel before any other story mission. Hear Eddie out at the bar.", before = "Lawyer Up", opens = "Another Life", clock = "Do it at once. If you do another story mission first, it is gone." },
    { "x-eddie", 4, "Mission", "Attend Eddie Acosta's Party", "Only if you heard Eddie out on *Pool Day*. He texts some days later. Go alone; you can refuse to pay him.", before = "Power Play", opens = "Another Life", unsure = true, doubt = "When it closes: no guide names a mission. Before *Power Play* is our guess." },
    { "x-felipe", 4, "Mission", "Bad Driver!", "Andrea texts after *Party Hard*, but not after a Perfect Heist. Felipe is in a bar in Millport.", before = "Power Play", task = 0x0aabbf63, opens = "Party Hard", clock = "Go soon: he won't stay in Millport for long." },
    { "x-gloves", 4, "Clothing", "Blue Surgical Gloves", "In the speedboat, don't lose the police yet. At Eris, buy a hat, put it on and off. Go to Dre'Quan, then save the outfit in a clothing store.", during = "Fresh Evidence", who = "Jason", glitch = true, unsure = true, doubt = "When you may lose the police: the list only says not too early.", link = "https://www.reddit.com/r/grandtheftauto/comments/1ytprkb/gta_6_all_missables_guide/", post = true },
    { "x-company", 4, "Vehicle", "Company Car", "Jason and Lucia each pick one free car. The free pick comes once; the same models are found elsewhere.", during = "Company Cars" },
    { "x-nola", 4, "Clothing", "Nola's Outfit", "Relaxed or Refined: you keep only one. If you wait too long, Dre'Quan picks for you.", during = "Watch It", who = "Jason" },
    -- Chapter 4, before Sunset
    { "x-furia", 4, "Vehicle", "Dragon Gate Furia", "Sleep at the Y Hotel and leave by the front door, every morning until it stands there.", before = "Sunset", item = "s-dragon-gate-furia", unsure = true, doubt = "On which morning it comes: it is random, more likely late in the chapter." },
    { "x-dwnply", 4, "Weapon", "DWNPLY's K17", "At the end choose Stay, then go back into the room.", during = "Headliners", item = "k-520e3438" },
    { "x-kd", 4, "Vehicle", "KD's SFB 1000", "Dre'Quan texts some days after *Photo/Shoot*. Behind the Pay 'n' Spray in La Perle; register it or it is gone.", before = "Sunset", item = "s-kds-sfb-1000", opens = "Photo/Shoot", unsure = true, doubt = "Whether it goes away with the chapter." },
    { "x-lmg", 4, "Weapon", "Francisco's LMG 6", "On the ground by the crashed truck, before you get to the van.", during = "VCIA Takedown", item = "k-9c1bf672" },
    { "x-nate", 4, "Clothing", "Nate's Slogan T-shirt", "Be friendly whenever Nate calls. After the mission he texts Lucia, and it is in her wardrobe.", before = "VCIA Takedown", opens = "Making Gainz", who = "Lucia", unsure = true, doubt = "How friendly you have to be. No guide says which answers count." },

    -- Chapter 5
    { "x-mattia", 5, "Mission", "Help Mattia", "Say yes and drive to the hospital. If you refuse twice, the chance is gone.", during = "VC Baby" },
    { "x-couple", 5, "Other", "Relationship", "The relationship and both criminal profiles count for the ending. Get the relationship to Hot Together and both profiles to Professional now.", before = "Protective Custody", unsure = true, doubt = "Whether the profiles count: other guides say so, one only names the relationship." },
    -- Added later, all chapters
    { "x-trashvest", 1, "Clothing", "Trash Man Vest", "Drive the truck to a shop with a dressing room first. Glasses on and off, change shoes, T-shirts with the jacket shown: save the outfit.", during = "Twin Flames", who = "Jason", glitch = true, worn = true, wait = 2, link = "https://www.reddit.com/r/grandtheftauto/comments/1ytprkb/gta_6_all_missables_guide/", post = true },
    { "x-collar", 1, "Clothing", "Explosive Collar", "Hyde Island, alone: a glitch lets you keep it.", glitch = true, worn = true, wait = 2, link = "https://www.reddit.com/r/gtaglitches/comments/1ylkd5w/gta_6_keep_the_hyde_island_explosive_collar/" },
    { "x-hivis", 4, "Clothing", "Hi-Vis Vest and Black Gloves", "First: the garage on 7th Avenue in Salton, her car in it, outfits in its trunk. In the mission jump off the highway, go there and change.", during = "Power Play", who = "Lucia", glitch = true, link = "https://www.reddit.com/r/grandtheftauto/comments/1ytprkb/gta_6_all_missables_guide/", post = true },
    { "x-trailercash", 1, "Other", "Cash in the Camper Trailer", "Search the trailer at Donnie's camp before you take the seaplane.", during = "Gone Fishing" },
    { "x-cigars", 1, "Other", "Macizo Cigars", "Mandy throws the box out. Pick it up in the street as you leave.", during = "Pipework" },
    { "x-arnold", 1, "Other", "Arnold's Thanks", "Let him live. $10,000 arrive in chapter 4.", during = "Hey Arnold!" },
    { "x-donniefence", 1, "Other", "Sell to Donnie", "He pays more than Brian for drugs. Brian buys until the end of the chapter.", before = "Clear Skies", unsure = true, doubt = "When he stops: most guides and the game files point to *Swamped*, three guides to *Clear Skies*. The earlier one is safe." },
    { "x-housebooks", 1, "Other", "Magazines in Jason's House", "Five: by the bed, two in the living room, in the shed and on the back deck. Other copies exist later on.", before = "Tourist Trap", spot = "book--2351--5518" },
    { "x-retrobuild", 1, "Vehicle", "Ganado Retro Build", "*Ultimate Edition*: free at Coastal Auto Care, after *Just a Scratch*. Only in chapter 1.", before = "Tourist Trap", till = "chapter 2" },
    { "x-slamcash", 2, "Other", "Bill's Cash", "On him, at the airstrip.", during = "Slam Dunk", unsure = true, doubt = "How much it is: one guide says about $1,000." },
    { "x-motelerrands", 2, "Mission", "Lucia's Motel Errands", "*Pick Up a Gun*, *New Look* and *How Do I Look?*", before = "Checking Out" },
    { "x-motelbooks", 2, "Other", "Magazines at the Starlet Motel", "Help Me Help You Help Me at the reception, Children of Wizard Wang in the cafeteria. Other copies exist.", before = "Checking Out", spot = "book--5329-3445" },
    { "x-motelcards", 2, "Other", "Trading Cards at the Starlet Motel", "Victor Maravilla on the kitchen fridge, Bryson Powers on a washer, Vicki by the toilet at the reception. Copies exist elsewhere.", before = "Checking Out" },
    { "x-halifaxwatch", 3, "Clothing", "Halifax's Watch", "He offers it only the first time he asks for the statue. Say yes then.", during = "Dubious Provenance", part = 0x5c00d590 },
    { "x-atmjobs", 3, "Mission", "Yasmani's ATM Jobs", "The three ATMs he names are full for one day only. His later jobs are not affected.", opens = "Meet the Heders", clock = "One day in the game, from the moment he tells you." },
    { "x-checkmasks", 3, "Clothing", "Masks from Andrea's Table", "Two pairs, and you can only take one.", during = "Credit Check" },
    { "x-redbag", 3, "Other", "Boobie's Red Bag", "On the table in the first room. Take it before you leave the room: $3,500.", during = "Bricked Up" },
    { "x-perfect", 3, "Other", "Perfect Heist", "Question Monty to the end, keep all three explosives, blow all three towers and bag the ten big stacks.", during = "The Cartel Heist", unsure = true, doubt = "What exactly it takes. It also rules out *Bad Driver!* and Felipe's car." },
    { "x-hotelcars", 3, "Vehicle", "Cars in Front of the Y Hotel", "Expensive cars, some for Randy's list. Once you live at the hotel, you can't take them.", before = "Ocean Beach", unsure = true, doubt = "Which cars stand there. The same models are found elsewhere too." },
    { "x-bathbook", 3, "Other", "Passion B.C. in the Apartment", "The magazine by the bathtub in the Bayside apartment. Another copy exists.", before = "Ocean Beach" },
    { "x-together", 4, "Other", "Things to Do Together", "From *Making Gainz* until after *VCIA Takedown* the two only meet in their hotel room. Do *It's a Date!* first.", before = "Making Gainz" },
    { "x-squalo", 4, "Vehicle", "Squalo at Washington Beach", "*Ultimate Edition*: the boat at the dock.", before = "Sunset", unsure = true, doubt = "Whether it goes away: some guides say it is still there after the story." },
    { "x-doggiecash", 5, "Other", "Cash in the Storage Room", "Look behind the Storage door before you board the ship.", during = "Doggie Bag", unsure = true, doubt = "Whether it is there every time: one source only." },
    { "x-millions", 5, "Other", "Two Million in Family Savings", "One of the endings needs it. Money in there can't be taken out again. The ending can be played again after the credits.", before = "Protective Custody" },
    -- Added 31 December 2026
    { "x-lyle", 1, "Weapon", "Lyle's H&L .38", "In the trunk of Martha's Vamos, in the shed in Bonanza. Open it before you sell or register the car.", item = "k-b45b016e", spot = "s-marthas-vamos", unsure = true, doubt = "Whether it is lost with the car: one source only." },
    { "x-merman", 1, "Stat", "The Merman", "Focus. An island in the Shoeless Keys, west of Key Lento: spray his tail when he asks. 6 am to 8 pm.", unsure = true, doubt = "Whether he comes back if you refuse. Two guides call the boost permanent." },
    { "x-profile", 1, "Other", "Criminal Profile", "Don't let it fall to Irredeemable: that can't be undone in this save.", who = "both" },
    { "x-iguana", 2, "Stat", "Iguana Contest", "Focus. In the forest east of Port Gellhorn, 6 am to 7 pm. Take the bet, not only the warm-up.", unsure = true, doubt = "Whether it comes back: one guide says not after chapter 2. One says a lost bet counts too." },
    { "x-kylejobs", 2, "Mission", "Kyle's Jobs", "At McKittrick Farm, keep Kyle alive and the plane in one piece, or his next text may never come.", done = 0xd1d619dd, opens = "What's in the Bag?", unsure = true, doubt = "Whether it can go on after that. Some took the repaired plane a day later." },
    { "x-gellhornjobs", 2, "Mission", "Port Gellhorn Jobs", "*Hit Avery Pawn*, *Hit Kingpin Bowling* and *Impounded Vehicle*.", before = "Checking Out", opens = "Coffee Break", unsure = true, doubt = "Whether all three end with the motel: one guide says some jobs stay." },
    { "x-officer", 2, "Other", "Officer XXX Trading Card", "Say yes when Mario needs a dancer. The card is in the bathroom at Delights from chapter 3 on.", during = "Afternoon Delight", who = "Jason", item = "c--6379-3586", unsure = true, doubt = "Whether it is lost if you refuse: two guides say so, the others don't mention it." },
    { "x-kyle", 2, "Other", "Spare Kyle", "Let him live, and you can meet him again. Killing him pays $5,000 and ends his story.", during = "Buddy...?", unsure = true, doubt = "When Kyle texts: guides say chapter 2 or chapter 3, after a long wait." },
    { "x-impaler", 4, "Vehicle", "Felipe's '80 Impaler", "Spare Felipe in *Bad Driver!* He texts later: fetch the car in Millport and register it.", before = "Power Play", task = 0x4d41c9ff, opens = "Party Hard" },
    { "x-sunsetcash", 4, "Other", "Cash for Chapter 5", "Checking is frozen from *Sunset* until late in chapter 5. Withdraw some first.", before = "Sunset", opens = "VCIA Takedown" },

    -- Added 1 January 2027, from the website of the list on Reddit: https://gta6missablesguide.riftmaker.workers.dev/
    { "x-tigershirt", 1, "Clothing", "Red Tiger Print Hawaiian Shirt", "In the trunk of the Cereza Manana, behind The Savannah on Waxman Island, after the event at the Sunlite Motel. No store sells it.", worn = true, wait = 2, spot = "s-cereza-manana", unsure = true, doubt = "Whether it can be missed at all: one guide says that the event also came after the credits." },
    { "x-cereza", 1, "Vehicle", "Cereza Manana", "The car from the event at the Sunlite Motel. Later it is at the docks behind The Savannah on Waxman Island.", item = "s-cereza-manana", unsure = true, doubt = "Whether it can be missed at all: one guide says that the event also came after the credits." },
    { "x-skullsdom", 2, "Vehicle", "Skulls Dominator", "Police stop on the Rialto Islands, at night: the driver steals the police car and leaves this one. Not a standout vehicle, only a rare livery.", unsure = true, doubt = "Only one guide names this car, and we haven't checked it. It can show up in chapter 1, but you can't keep cars before chapter 2." },
    { "x-sandking", 3, "Vehicle", "AudaCity Sandking", "From *Quit Your Job, Sell Your House*. You can hardly miss it, but don't sell it if you want to keep it.", item = "s-audacity-sandking" },
    { "x-childgloves", 4, "Clothing", "Fingerless Black Gloves", "At the start, go to Vice City Firearms: glasses on and off, then a T-shirt. Save the outfit after the mission.", during = "Child's Play", who = "Lucia", glitch = true, unsure = true, doubt = "Whether it works: only one guide describes this glitch, and we haven't tried it.", link = "https://gta6missablesguide.riftmaker.workers.dev/" },
}

-- The picture of an entry that has no item of its own: the id it is known by.
local SHOWN = {
    ["x-bunny"] = "k-ddac988", ["x-halifax"] = "m-hustler", ["x-felipe"] = "m-impaler6", ["x-motelcards"] = "c--1840--2041", ["x-impaler"] = "m-impaler6",
}

return { side = SIDE, list = LIST, worn = WORN, steps = STEPS, shown = SHOWN }
