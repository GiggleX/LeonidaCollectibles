--!nonstrict
-- Where, when and how each story mission and optional task starts. Data only; every text in our own words.
-- By the name in leonidacollectibles_story.luau and leonidacollectibles_tasks.luau. Show nothing of it while the name is hidden (missions.open is false).
--   who    who plays   by  who it is for   place  where it starts   at  { x, y, z, ... } of the game's own marker, three numbers each
--   after  these must be done first   how  what makes it appear   time  time of day   tip  what you can miss or should know
--   auto   it starts by itself after the one before: no free roam in between   unsure  sources disagree, or only one says so
-- Places (at): VISE (MIT), from shyncf-source/gta6-runtime-hashes, read from the game. Everything else: public guides, facts only. See README.md.
-- One line each: name|field=value|field=value. Kept as one text and read when asked for: as tables it would take ten times the memory.
local STORY = [[

Prologue|who=Lucia|place=Prison, then the robbery that led there|at=-1782.7 -1913 5.5|how=The game starts with it.
Gone Fishing|who=Jason|by=Cal|place=On the water near Gambit Bay|at=-1739.3 -4256.4 2.5|after=Prologue|how=Follows the prologue.|tip=Search the camper trailer for cash before you take the seaplane.|auto=yes
Gear Up|who=Jason|place=Ammu-Nation in Key Lento, close to Jason's house|at=-2145.4 -5531 4.9|after=Gone Fishing|how=On the map from then on.
Just a Scratch|who=Jason|by=Joey|place=Coastal Auto Care, south side of Key Lento|at=-3089.7 -6606.5 2.4|after=Gone Fishing|how=Joey texts soon after you first drive the truck.
Lab Fees|who=Jason|by=Brian|place=Moonstone Boutique, behind Wonder Whale in Key Lento|at=-2950 -6374.4 3.6|after=Gone Fishing|how=The morning after.
Unwanted Attention|who=Jason|by=Cal|place=Beach at the north end of Key Lento|at=-1486.6 -4755.7 3.6|after=Gone Fishing|how=On the map from then on.
Pipework|who=Jason|by=Brian|place=Mandy's light blue house, down the street from Jason's|at=-2214.2 -5453.8 4|after=Gear Up; Just a Scratch; Lab Fees; Unwanted Attention|how=Brian calls. For some players he already calls after *Lab Fees*.|tip=Pick up the Macizo cigars Mandy throws into the street.|unsure=yes
Hey Arnold!|who=Jason|by=Brian|place=Crastenburg Hotel, tiki bar on the terrace, Key Lento|at=-2741.2 -6418.5 5.3|after=Pipework|how=Brian calls a few minutes later.|tip=What you do with Arnold is final, and matters again in chapter 4.
Island Dreams|who=Jason|by=Kenton|place=Island Dreams Boat Charters, northeast Key Lento|at=-2012.2 -5711.2 2.7|after=Hey Arnold!|how=On the map from then on.|tip=A trading card lies on the pier. Take it before you go into the shop.
Feng Shui|who=Jason|by=Cal|place=Jason's house|at=-2351.5 -5526.7 7.6|after=Island Dreams|how=Cal texts soon after.|time=Evening until the next morning.
Coming Home|who=Jason|by=Lucia|place=Hamlet prison|at=-2692.4 -2952 12.4|after=Feng Shui|how=Lucia calls the next morning, and again when she can be picked up. No call: sleep, then drive around.|time=Until about 2 pm. After that she takes the bus, which costs you relationship.|tip=Do the five errands for her first.
Donnie's Drop|who=Jason|by=Donnie|place=Swamp southwest of Hamlet|after=Coming Home|how=Donnie calls the next morning.|tip=The shack holds a sniper rifle and grenades.
Buck Me|who=Jason|by=Lucia|place=Fleeca bank in Key Lento|at=-2689.2 -6149.8 4.8|after=Coming Home|how=Lucia calls about half a day later.|time=Bank hours. If you come after closing, the game moves on to 9:15 am.|tip=Money put into Family Savings can't be taken out again.
Down to Earth|who=Jason|by=Brian|place=Brian's office at the marina, Key Lento|at=-2547.6 -5863.2 5.7|after=Donnie's Drop; Buck Me|how=On the map after the second of the two.|time=Runs through the evening into the next morning.|tip=Next morning, say yes when Lucia wants to meditate on the balcony.
Clear Skies|who=Jason|by=Brian, then Donnie|place=Sherwin Boatworks, Southwind|at=-6346.6 -6678.3 3.5|after=Down to Earth|how=A phone call.|time=Afternoon. At another time you can wait there.|tip=Sell what you have for Donnie before this one, to be safe.
Building a Life|who=Jason|by=Lucia|place=Jason's house|at=-2350.1 -5535.9 6|after=Clear Skies|how=Starts by itself.|tip=Offer Lucia the ride to work at its end.|auto=yes
Day Release|who=Jason and Lucia|by=Mattia|place=The Rusty Anchor, Key Lento|at=-2246.8 -5273.6 4|after=Down to Earth|how=A call. Opens together with *Clear Skies*.|time=Goes on until sunrise.|tip=Two guests on the middle deck of the yacht: Lucia's sunglasses. Once you find Mattia, you can't go back.
Swamped|who=Jason|by=Brian|place=Brian's marina, Key Lento|at=-2542.4 -5829.3 5.4|after=Clear Skies; Building a Life; Day Release|how=Brian calls.|tip=Answer Cal's text on the way there, or Ring the Bell! is gone. Nothing can be sold to Donnie afterwards.
Don Gone|who=Jason|by=Brian|place=Donnie's trailer, Key Lento|at=-2683.7 -6050.1 4.4|after=Swamped|how=Brian texts.|tip=Sunglasses in the bathroom, revolver in the trunk of the car. Look there before you destroy it.
Recalibration|who=Jason|by=Lucia|place=Jason's house|at=-2351.9 -5529.4 7.9|after=Don Gone|how=Lucia calls; it starts when you come home.|tip=Finish everything in Key Lento first: some players could no longer roam once this began.|unsure=yes
Tourist Trap|who=Jason and Lucia|by=Lucia|place=South end of Key Lento by day, or Jason's house at night|at=-3405.6 -6843.2 3.9 -2352.3 -5528.4 7.4|after=Recalibration|how=Lucia calls at the end of *Recalibration*.|time=Day or night, at different places.|tip=Ends free roam in chapter 1. The house, your cash, stash and bank account are lost; Family Savings stay.
Home Sweet Home|who=Lucia|by=Lucia|place=Jason's house|at=-2351.3 -5523.4 6|after=Tourist Trap|how=Starts by itself.|time=Night.|tip=Reach Andy's car unseen for her jacket.|auto=yes
Discharge Time|who=Jason and Lucia|by=Lucia|place=Vice City hospital|at=-1098.4 938 6.5|after=Home Sweet Home|how=Starts by itself.|auto=yes
What's in the Bag?|who=Lucia|by=Lucia|place=Starlet Motel, Port Gellhorn|at=-5368.3 3482 66.7|after=Discharge Time|how=Starts by itself.|auto=yes
Overnight Charges|who=Lucia|by=Linda|place=Starlet Motel, office|at=-5339.9 3508.6 67.4|after=What's in the Bag?|how=On the map from then on.|tip=Leave Linda waiting and the rent goes up by a fifth. A trading card is in here too.
Just Moved In|who=Lucia|by=Lucia|place=Starlet Motel|at=-5282.4 3589.2 65|after=What's in the Bag?|how=On the map from then on.|tip=See Linda first: it saves $180.
Ambulance Chaser|who=Lucia|by=Lucia|place=Barn just east of the Starlet Motel|at=-5058.8 3654.2 36|after=What's in the Bag?|how=On the map when you first leave the motel room.|tip=Can be missed: gone once *Slam Dunk* starts.
Girls' Trip|who=Lucia|by=Vicki|place=Starlet Motel|at=-5350.2 3460.2 67.2|after=Overnight Charges; Just Moved In|how=On the map from then on.|tip=Go to Delights straight afterwards for Vicki's dance.
Moses|who=Lucia|by=Moses|place=Watkins Auto Parts, Port Gellhorn|at=-6438.4 3280.1 4.6|after=Girls' Trip|how=On the map at once.|time=Open day and night.
Play Nurse|who=Lucia|by=Jason|place=Starlet Motel, room 6|at=-5362.9 3483.1 67.2|after=Girls' Trip|how=The first time you come back to the motel.|tip=It may only count as done after *Breakfast Run*.
Daily Driver|who=Lucia|by=Moses|place=Port Gellhorn, the car icon|at=-6340 4491 12.4|after=Moses; Play Nurse|how=A message, soon after you sold Moses a car.|tip=Gives you a free garage in Port Gellhorn.
Slam Dunk|who=Lucia|by=Dunk|place=Dunk's trailer, Port Gellhorn|at=-6438.4 3691.7 8.8|after=Play Nurse; Moses|how=Dunk calls after some time. You can call him too.|time=The meeting is around 6 pm.|tip=Get rid of the ambulance first.
Behind on Payments|who=Lucia|by=Linda|place=Starlet Motel, office|at=-5339.9 3508.6 67.4|after=Overnight Charges|how=Open since *Overnight Charges*: pay the rent, $900 at first.|tip=Paying before *Slam Dunk* is cheaper. Lucia gets her necklace back.
Breakfast Run|who=Jason and Lucia|by=Jason|place=Starlet Motel, room 6|at=-5366.9 3480.4 66.8|after=Slam Dunk|how=Jason calls about half a day later.|tip=In the thrift store, rob the customer before the till: afterwards you can't go back.
Coffee Break|who=Jason and Lucia|by=Jason|place=Starlet Motel|at=-5366.1 3489.6 67|after=Breakfast Run|how=Starts by itself.|tip=A trading card hangs on the fridge in the motel kitchen.|auto=yes
Thrillbillies|who=Jason or Lucia|by=Wyman, for Billy|place=Thrillbilly Mud Club, Frogswater|after=Coffee Break|how=One of the jobs you can pick at the end of *Coffee Break*.
Afternoon Delight|who=Jason and Lucia|by=Vicki|place=Delights Cabaret, Port Gellhorn|at=-6361.1 3588.8 7.7|after=Coffee Break|how=Vicki calls a few hours later.|time=Starts by day, goes on into the night.
Checking Out|who=Jason and Lucia|place=Starlet Motel, the bathroom door in room 6|at=-5369.5 3481.8 66.8|after=Afternoon Delight|how=With $15,000 saved and all main missions of the chapter done, a few hours later.|tip=Ends chapter 2. The motel, with its cards and magazines, is gone.
Welcome to Vice City|who=Jason|place=On the way into Vice City|at=-1324.7 -1300.1 15.1|after=Checking Out|how=Starts by itself.|auto=yes
Dealer's Choice|who=Jason|by=Dre'Quan|place=Jack of Hearts, the studio upstairs, Crosstown|at=-689.9 1205.9 7|after=Welcome to Vice City|how=On the map from then on.
Dubious Provenance|who=Jason or Lucia|place=Apartment in Bayside. Later parts: Capri|at=-625.4 732.3 27.5 -470.7 1234.3 7.7 -6845.9 175.9 19|after=Dealer's Choice|how=Look in the apartment. The next parts come after some time, and only if Halifax gets the statue.|tip=Halifax must have the statue before *The Cartel Heist*, or parts 2 and 3 are gone.
Mami Knows Best|who=Lucia|by=Mia|place=Los Bollos cafe, Peacock Bay|at=-1219.4 -1813 4.3|after=Dealer's Choice|how=On the map from then on.
Tyrone|who=Jason|by=Tyrone|place=Imperial Plaza, second floor, La Perle|at=-813 1420.5 7.2|after=Dubious Provenance|how=A group message.
Here, Kitty Kitty|who=Jason|by=Tyrone|place=Outside Tyrone's door, La Perle|after=Tyrone|how=Starts by itself, seconds later.|auto=yes
Boobie Time|who=Jason|by=Boobie|place=Jack of Hearts, Crosstown|at=-679.3 1225.5 4.2|after=Dubious Provenance|how=Dre'Quan calls.
Meet the Heders|who=Jason and Lucia|by=Brian|place=Apartment in Bayside: the bag of clothes in the bedroom|at=-475.1 1236.5 7.4|after=Dealer's Choice|how=Cal visits after about a day; Brian calls a day or two later.
Car Service|who=Lucia|by=Raul|place=Marked area in Salton|after=Meet the Heders|how=Raul sends a message about a day later.
First Impressions|who=Jason and Lucia|by=Raul|place=Garage at the Savannah, Waxman Island|at=435.6 204.2 3|after=Car Service|how=A text from an unknown number.
Top Billing|who=Jason and Lucia|by=Dre'Quan|place=Jack of Hearts, Crosstown|at=-679.5 1241.8 2.7|after=Car Service|how=On the map from then on.
Crosstown Traffic|who=Jason and Lucia|by=Raul|place=Lucia: Courtyard Bar, Stockyard. Jason: boatyard in La Perle|at=-1042.2 1633.3 5|after=Car Service|how=On the map from then on.
Credit Check|who=Jason and Lucia|by=Raul|place=Near Vice Vinyl, Crosstown|at=-359.3 1693.6 3.3|after=Crosstown Traffic|how=Raul texts.
Caught Slipping|who=Jason and Lucia|place=Apartment in Bayside|at=-475.7 1231.3 8|after=Boobie Time; First Impressions|how=When you come back to the apartment. It may take a few more missions.|tip=Not everyone gets it: one guide says it never comes if Halifax has the statue.|unsure=yes
Ride or Die|who=Jason|by=Dre'Quan|place=Jack of Hearts, Crosstown|at=-686.3 1237.9 3.7|after=Credit Check|how=Dre'Quan texts about a day later.
Sinfrontera National Bank|who=Lucia|by=Raul|place=The bank in Tequesta|at=-939.2 -1250.3 4.9|after=Credit Check|how=Raul texts, about a day later.
Security Expert|who=Jason and Lucia|by=Raul|place=Waning Sands|at=-54.7 3620.9 3.3|after=Sinfrontera National Bank|how=Starts by itself.|tip=A luxury watch is in Nicole's bedroom.|auto=yes
Company Property|who=Jason and Lucia|by=Brian|place=Skeeter's bar, Hamlet|at=-2595.5 -3884.2 3.3|after=Security Expert|how=Brian asks you to come.|tip=Each crate you save is one more charge for the heist. Don't leave Pete behind: his jobs would be gone.
Safe Word|who=Jason and Lucia|by=Nicole|place=Raul's hideout, Stockyard|at=-350.9 1677 3.6|after=Company Property|how=On the map from then on.|tip=Open the safe in the practice afterwards: it holds a unique pistol and $1,500.
The Missing Link|who=Jason and Lucia|by=Andrea|place=Sloppy Molly's, Watson Bay|at=-5282 -2947.3 3.5|after=Company Property|how=On the map from then on. Come as Lucia.|tip=A unique pistol is on the floor of the photo room.
Cooties|who=Jason and Lucia|by=Dre'Quan|place=Parking lot by the metro station, Crosstown|at=-625.3 954.7 3|after=Ride or Die|how=Dre'Quan texts a couple of days later.
Hidden Charges|who=Jason and Lucia|by=Karim|place=Planning room, Raul's hideout, Stockyard|at=-341.1 1674.9 6.2|after=Company Property; Cooties|how=Karim gets in touch.|tip=If whoever carries a charge dies or is arrested, that charge is lost.
Bricked Up|who=Jason or Lucia|by=Boobie|place=Bayside|at=-473 1237.2 7.1|after=Hidden Charges|how=After every other main mission of the chapter except the heist.|tip=Take the red bag in the first room before you leave it: $3,500.|unsure=yes
South Leonida Real Estate|who=Lucia|by=Mia|place=Mia's office, Hamlet|at=-2592.1 -3177.1 9.6|after=Mami Knows Best|how=Mia gets in touch. This can take many days.
The Cartel Heist|who=Jason and Lucia|by=Raul|place=Planning room, Raul's hideout, Stockyard|at=-330.1 1669.7 3.2|after=Hidden Charges; Safe Word; The Missing Link; Bricked Up; South Leonida Real Estate|how=After every other main mission of the chapter.|tip=Closes much of chapter 3. If you choose to hang out afterwards, you can still roam until you go back to the apartment.
Ocean Beach|who=Jason or Lucia|place=Apartment in Bayside|at=-472.6 1238.4 8.1|after=The Cartel Heist|how=At once if you choose Go Now after the heist, otherwise when you next come home.|tip=You move out of the apartment for good: use Boobie's laptop there first.
Another Life|who=Lucia|place=Washington Beach, years ago|after=Ocean Beach|how=Starts by itself.|auto=yes
Company Cars|who=Jason or Lucia|by=Santino|place=Lobby of the Y Hotel, Washington Beach|at=1953.4 1573.6 4.5|after=Another Life; Lawyer Up|how=A group text the day after you move in.|tip=Everyone keeps the one car they pick.|unsure=yes
Lawyer Up|who=Jason or Lucia|by=Valentina|place=Abe's office, Downtown|at=-549.4 189 2.8|after=Another Life|how=Valentina calls or texts once you live at the Y Hotel.
Heavy Lifting|who=Jason and Lucia|by=Raul|place=Big House Storage, Crosstown|at=-610.6 739.5 3.8|after=Lawyer Up|how=Raul gets in touch.|time=Starts by day, goes on into the night.
Party Hard|who=Jason and Lucia|by=Valentina|place=Private terminal at the airport|at=-2697.9 -79 5.2|after=Lawyer Up|how=Valentina calls shortly after.
Photo/Shoot|who=Jason and Lucia|by=Dre'Quan|place=Condo tower in Tequesta, roof|at=-850 -1538.2 8.4|after=Party Hard|how=On the map from then on.|time=Around dusk.
Making Gainz|who=Jason and Lucia|by=Raul|place=Planning room, Raul's hideout, Stockyard|at=-331.2 1668.1 3.7|after=Heavy Lifting|how=Raul calls Lucia a couple of days later.|tip=From here until *VCIA Takedown* the two can only be together in their hotel room: do things for two first.
Blood Sweat and Gear|who=Lucia|by=Nate|place=Ajax Gym, Washington Beach|at=1408.3 1764.9 7.2|after=Making Gainz|how=On the map from then on.
Watch It|who=Jason|by=Dre'Quan|place=Caliber Watches, office upstairs, Washington Beach|at=1538.4 2087.5 6.6|after=Making Gainz; Photo/Shoot|how=Dre'Quan gets in touch.
Too Much Baggage|who=Jason|by=Andrea|place=North gate of the airport|at=-1900.8 -551.9 2.8|after=Making Gainz|how=Andrea calls.
Adventures in Babysitting|who=Jason|by=Andres|place=Mansion on Starfish Island, the gate|at=658.5 359.7 4.7|after=Making Gainz|how=Andres calls.|time=Evening and night.
Amateur Hour|who=Lucia|by=Francisco|place=Ajax Gym, Washington Beach|at=1407.9 1776.2 7.4|after=Blood Sweat and Gear|how=On the map from then on.
Cash Injections|who=Lucia|by=Nate|place=Outdoor gym on Ocean Beach|at=2020 394.6 3.3|after=Amateur Hour|how=Nate texts; after about a day he calls.
Fresh Evidence|who=Jason|by=Dre'Quan|place=Jack of Hearts, office upstairs, Crosstown|at=-693.7 1223.6 6.4|after=Watch It; Adventures in Babysitting|how=On the map from then on.|time=Night: Jason waits for it at the mansion.
Child's Play|who=Jason or Lucia|by=Andres|place=Megamundo, Downtown|at=-476.2 -294.4 4|after=Fresh Evidence; Adventures in Babysitting|how=Abe calls.
Dirty Work|who=Jason or Lucia|by=Andrea|place=Planning room, Raul's hideout, Stockyard|at=-336.4 1680.6 6.1|after=Too Much Baggage; Cash Injections|how=Andrea texts.|tip=A trading card lies by a red chair on the way out of the motel room.
Power Play|who=Jason and Lucia|by=Kordell|place=Water and sewage building, Salton|at=-1264.1 -425.9 3.5|after=Child's Play; Dirty Work|how=Nate calls Lucia.|tip=Closes Bad Driver!: find Felipe first.
Close Surveillance|who=Jason|by=Karim|place=Top of the parking garage south of the Y Hotel|at=1853.4 772.8 26.2|after=Power Play|how=On the map from then on.
Delivery Method|who=Jason|by=Andrea|place=Planning room, Raul's hideout, Stockyard|at=-351 1677.1 3.3|after=Power Play|how=On the map from then on.
Team Building|who=Lucia|by=Kordell|place=Ajax Gym, Washington Beach|at=1435.3 1740 6|after=Power Play|how=On the map from then on.
Fully Catered|who=Jason or Lucia|by=Raul|place=Northwest side of the airport|at=-3289.9 53.8 14.6|after=Power Play|how=Raul texts, a little later than the two jobs that open with it.
Headliners|who=Jason and Lucia|by=Dre'Quan|place=The Doigt d'Or, Ocean Beach|at=1965.1 1165.9 6.3|after=Close Surveillance; Delivery Method; Team Building; Fully Catered|how=After the other main missions of the chapter.|time=Night.|tip=At the end choose to stay, then go back in for a unique pistol.
VCIA Takedown|who=Jason and Lucia|by=Raul|place=Planning room, Raul's hideout, Stockyard|at=-351 1677 3.3|after=Headliners|how=After *Headliners* and everything prepared for the airport.|tip=Take the machine gun by the crashed truck before you get to the van.
Sunset|who=Jason and Lucia|place=Y Hotel, front desk|at=1959.5 1587.9 4.5|after=VCIA Takedown|how=The hotel sends a message after some time. It starts when you ask for it at the front desk.|tip=Ends free roam until late in chapter 5. Do everything else first.
Starting From Zero|who=Jason and Lucia|by=Andrea|place=Aqua Stadium, Southside|at=-2173.7 -1875.1 0.8|after=Sunset|how=Follows *Sunset* directly.|auto=yes
Bird in the Hand|who=Jason and Lucia|by=Giorgio|place=Penthouse in Tequesta|at=4.3 -949.5 188.3|after=Starting From Zero|how=Starts by itself.|time=Partly at night.|auto=yes
Taking Liberties|who=Jason or Lucia|by=Giorgio|place=Penthouse in Tequesta|at=-7.6 -918.3 183.4|after=Bird in the Hand|how=Starts by itself, back in the penthouse.|auto=yes
VC Baby|who=Jason or Lucia|by=Mattia|place=Penthouse in Tequesta, the couch by the TV|at=-14.8 -929.2 184.8|after=Taking Liberties|how=Talk to Kat and Mattia.|tip=Say yes, or it is over at once. The clock on the drive changes nothing.
Doggie Bag|who=Lucia|by=Vinny|place=Penthouse in Tequesta, by the pool|after=Taking Liberties|how=On the map from then on.|tip=A trading card, a luxury watch and a rifle lie inside.
Operation Savage Glory|who=Jason and Lucia|by=Vinny|place=Penthouse in Tequesta|at=-9.6 -940.9 193.4 1160.4 69.2 19.1|after=VC Baby; Doggie Bag|how=Starts by itself after the two.|time=Ends at dawn.|tip=You can roam freely again afterwards.|auto=yes
Honest Abe|who=Jason or Lucia|by=Abe|place=Penthouse in Tequesta|at=-549.4 188.9 2.6|after=Operation Savage Glory|how=Starts by itself when you first leave the penthouse.|auto=yes
Protective Custody|who=Jason and Lucia|by=Abe|place=Abe's office, Downtown|at=-549.4 188.9 2.6|after=Honest Abe|how=Pay Abe $150,000, then wait until he gets in touch.|tip=The last way back is Postpone at his door. Savings, relationship and both profiles are fixed from here and decide the ending.
The End of the Road|who=Jason and Lucia|after=Protective Custody|how=Follows by itself.|tip=Free roam goes on after the story.|auto=yes
]]
local TASKS = [[

Find the Lost Drugs|kind=Favour|who=Jason|by=Cal|place=Four marked areas in the swamp north of Key Lento|after=Down to Earth|how=A call or text around *Buck Me* and *Down to Earth*.|tip=Donnie pays more than Brian ($3,400 against $2,720) but is gone after *Swamped*, perhaps already after *Clear Skies*.|unsure=yes
Flowers For a Lady|kind=Favour|who=Jason|place=Shop at the west end of Key Lento|at=-2928.8 -6367.1 3.7|after=Feng Shui|how=On the map from then on.|tip=Before you pick Lucia up in *Coming Home*.
Get the Chop|kind=Favour|who=Jason|place=Barnacle Beauties, Key Lento|at=-3205.1 -6681.6 3.1|after=Feng Shui|how=On the map from then on.|tip=Before *Coming Home*. May count already if Jason's hair was changed earlier.
Go Home and Sleep|kind=Favour|who=Jason|place=Jason's house|unsure=yes
If the Clothes Fit|kind=Favour|who=Jason|by=Andy|place=Manatee's Rest bar, Key Lento|after=Feng Shui|how=Andy calls.|tip=Before *Coming Home*, with the clothes in the car.
Keepsake|kind=Favour|who=Jason|place=The Siren's Chest, Key Lento|after=Feng Shui|how=On the map from then on. $475.|tip=Before *Coming Home* to be safe. Some guides say it stays until *Tourist Trap*.|unsure=yes
Pick Up Groceries|kind=Favour|who=Jason|place=Mini mart in Key Lento|after=Feng Shui|how=On the map from then on.|tip=Before *Coming Home*.
Recover Stashed Cocaine|kind=Favour|who=Jason|by=Brian|place=The sunken boat near Corsair Key|at=-2348.7 -5519.4 2.9|after=Swamped|how=Brian mentions the boat.|tip=Before *Tourist Trap*.|unsure=yes
Treasure Hunter - Rivals|kind=Stranger|who=Jason|by=Kenton|place=Island Dreams Boat Charters, Key Lento|at=-2012.2 -5711.2 2.7|after=Island Dreams|how=Part of Kenton's dives: do the wrecks he marks, then see him.|unsure=yes
Aerial Application (1)|kind=Stranger|who=Jason or Lucia|by=Kyle|place=McKittrick Farm, east of the Starlet Motel|at=-4041.6 4083.5 36.9|after=What's in the Bag?|how=Read Kyle's pilot flyer at the Starlet Motel and call him.
Buddy...?|kind=Stranger|who=Jason or Lucia|by=Kyle|place=McKittrick Farm|at=-3988.5 4038 43.4|after=Hazardous Materials|how=Kyle texts, in chapter 2 or 3.
Bumper to Bumper|kind=Stranger|who=Jason|by=Yago|place=Yago's restaurant, Little Cuba|at=-1178.4 13.9 2|after=Join a Street Race|how=Yago texts, after Yasmani's jewelry jobs.|tip=Race Against Yago follows some days later, and only for a short time.
Collect your '55 Vapid Stanier|kind=Pick up a vehicle|who=Jason or Lucia|unsure=yes
Collect your Venturas BLVD Elegy|kind=Pick up a vehicle|who=Jason or Lucia|after=Brother to Brother|unsure=yes
Explore Capri Together|kind=Together|who=Jason and Lucia|place=Capri|how=Come with your partner.|unsure=yes
Hazardous Materials|kind=Stranger|who=Jason or Lucia|by=Kyle|place=A warehouse Kyle names|at=-1283.3 3703.5 34.8|after=Aerial Application (1); Slam Dunk|how=Kyle texts.|tip=Pay the full $5,000 for the cap, and eat what Kyle offers.
Help Lucia at the Old Hotel|kind=Together|who=Jason|by=Lucia|unsure=yes
Join a Street Race|kind=Stranger|who=Jason|by=Yago|place=Salton|after=Dealer's Choice|how=A text from Yago.
Join Lucia at the Gym|kind=Together|who=Jason|by=Lucia|unsure=yes
Mall Rats|kind=Stranger|who=Jason or Lucia|by=Billy|place=Behind the Malibu, Ocean Beach|at=1829.3 -94.2 4.2|after=Twist Wrist, Smash, Grab; The Missing Link|how=Billy sends a message. Come alone.
Non-Disclosure Agreement|kind=Hidden|who=Jason or Lucia|place=Dark road in Kelly County, near the Starlet Motel|at=-2653.3 -4165.7 -8|after=What's in the Bag?|how=An empty car with its doors open and lights blinking. Come alone and follow the clothes.|time=Night, about 2 am.
Save for the Future (1)|kind=Savings|who=Jason or Lucia|place=Fleeca, or the BuckMe app|after=Buck Me|how=Put money into Family Savings.|tip=It can't be taken out again.|unsure=yes
Save for the Future (2)|kind=Savings|who=Jason or Lucia|place=Fleeca, or the BuckMe app|after=Save for the Future (1)|how=The next goal in Family Savings.|unsure=yes
Save for the Future (3)|kind=Savings|who=Jason or Lucia|place=Fleeca, or the BuckMe app|after=Save for the Future (2)|how=The next goal in Family Savings.|unsure=yes
Save for the Future (4)|kind=Savings|who=Jason or Lucia|place=Fleeca, or the BuckMe app|after=Save for the Future (3)|how=The next goal in Family Savings.|unsure=yes
Spin on This|kind=Stranger|who=Jason|by=Tyrone|place=The big lab, north of the state|at=-5158.6 6904.2 39.5|after=Here, Kitty Kitty|how=After Tyrone's Kitty Litter labs.|unsure=yes
Twist Wrist, Smash, Grab|kind=Stranger|who=Jason or Lucia|by=Billy|place=Northwest of the Starlet Motel|at=-6402.2 3926 17.3|after=Thrillbillies|how=Billy sends a message.
Veteran Hunted|kind=Stranger|who=Jason|by=Bret|place=Killtelligence, near Mount Kalaga|at=-2787.9 7371.3 70.3|after=Coffee Break|how=While you save for Vice City. Only as Jason.
Brother to Brother|kind=Stranger|who=Jason|by=Yago|place=Yago's restaurant, Little Cuba|at=-1153.6 16 1.8|after=Mall Rats; Bumper to Bumper|how=The last of Yago's jobs.|tip=Yago's car is there afterwards: park or register it at once.|unsure=yes
Collect Felipe's Gift|kind=Pick up a vehicle|who=Jason or Lucia|by=Felipe|place=By a chapel in Millport|after=Party Hard|how=Only if you spared Felipe in Bad Driver!|tip=Register the car.
¡Dale Mamba!|kind=Stranger|who=Jason or Lucia|by=Randy|place=Mansion at Leaf Links|at=537.3 2290.9 5|after=Party Hard|how=Randy calls in chapter 4, partway through his wish list.|unsure=yes
Dre'Quan's Gift|kind=Pick up a vehicle|who=Jason or Lucia|by=Dre'Quan|place=Behind the Pay 'n' Spray in La Perle|after=Photo/Shoot|how=A message, a few days later.|tip=KD's motorbike.
Hometown Heroes|kind=Stranger|who=Jason or Lucia|by=Billy|place=Ambrosia Speedway|at=-3779.1 4916.4 18.4|after=The Impaler|how=Reply to Billy's message.
It's a Date!|kind=Together|who=Jason and Lucia|place=Courtyard Bar, Stockyard|at=-360.9 1729.2 3|after=Heavy Lifting|how=Buy a drink, then leave.|tip=Before *Making Gainz*: until *VCIA Takedown* the two are not seen together in public.|unsure=yes
PEACH!|kind=Stranger|who=Lucia|by=Andy|place=Cellerica campus, Belville|at=-1187.5 2706.8 10.4|after=Mami Knows Best; Car Service|how=Sell Andy's products in three rounds, then pay the $5,000 fee.
Read the Label|kind=Stranger|who=Lucia|by=Cecilia|place=Cellerica warehouse|at=-486.3 2294.4 5|after=PEACH!|how=Some time after *PEACH!*
Puff Puff Pass|kind=Stranger|who=Lucia|by=Cecilia|place=Paper Boys warehouse|at=-1005.1 2921.4 13.3|after=Read the Label|how=Some time after *Read the Label*.
The Impaler|kind=Stranger|who=Jason or Lucia|by=Billy and Wyman|place=Police impound in Ambrosia|at=-2874 4255 25|after=Mall Rats|how=Billy calls; answer Wyman's message.
The Last Mile: Passing the Torch|kind=Stranger|who=Jason|by=Pete|place=Sundown Private Airfield, Waning Sands|at=-780 4373.6 20.4|after=Company Property|how=Opens in chapter 3 or 4. The guides don't agree when.|tip=A unique pistol lies in the back room of the hangar. Take it before you fly.|unsure=yes
The Last Mile: Hostile Takeover|kind=Stranger|who=Jason|by=Pete|place=Southpoint Airfield|after=The Last Mile: Passing the Torch|how=Pete's message, after his job at Wild Hog Airfield.
The Last Mile: Stormy Weather|kind=Stranger|who=Jason|by=Pete|place=Avery Allen & Co., Kelly County|after=The Last Mile: Passing the Torch|how=Pete's message, after his job at Wild Hog Airfield.
The Last Mile: Over and Out|kind=Stranger|who=Jason|by=Pete|place=Sundown Private Airfield, Waning Sands|at=-785.5 4368.7 22|after=The Last Mile: Hostile Takeover; The Last Mile: Stormy Weather|how=Pete's message.|time=Deliver by 8 am.
AudaCity Stunts: Downtown|kind=Stranger|who=Jason or Lucia|by=Papa AudaCity|place=Downtown Vice City|at=-510 -458.5 4.5|after=Quit Your Job, Sell Your House|how=One of the marked jumps.|unsure=yes
AudaCity Stunts: VCIA|kind=Stranger|who=Jason or Lucia|by=Papa AudaCity|place=West of the airport|at=-3764.1 -421.5 9.3|after=Quit Your Job, Sell Your House|how=One of the marked jumps.|unsure=yes
Quit Your Job, Sell Your House|kind=Stranger|who=Jason and Lucia|by=Papa AudaCity|place=Peacock Bay Condominiums, the roof|at=-1127.1 -2036.2 7.2|after=Welcome to Vice City|how=After *The Unknown Stuntman* (Ocean Beach) and *Trial by Tire* (La Perle).
Catching a Whale|kind=Stranger|who=Jason or Lucia|by=Papa AudaCity|place=Sundown airfield, Waning Sands|at=-878.1 4477.3 25|after=Quit Your Job, Sell Your House|how=After the AudaCity stunts.
The AudaCity|kind=Stranger|who=Jason or Lucia|by=Papa AudaCity|place=Neo Paloma Apartments, Tequesta|at=-858 -799.8 4.8|after=Catching a Whale|how=The last of Papa AudaCity's jobs.
Collect your Dominator Buggy|kind=Pick up a vehicle|who=Jason or Lucia|after=Checking Out|unsure=yes
Delivery Day|kind=Stranger|who=Jason or Lucia|by=Randy|place=Randy's showroom|at=-2641.6 825.9 3.9|after=Mansion Thrax|how=After *Mansion Thrax*.
Mansion Thrax|kind=Stranger|who=Jason or Lucia|by=Randy|place=Dalton Island|at=1731.6 -1491.3 4.5|after=¡Dale Mamba!|how=Randy calls about a day after the rest of his wish list is delivered.
Maritime Disputes|kind=Stranger|who=Jason|by=Kenton|place=Island Dreams Boat Charters, Key Lento|at=-2012.2 -5711.2 2.7|after=Island Dreams|how=Kenton calls you back in chapter 3, after his dive sites.|unsure=yes
Risen From the Ashes|kind=Other|who=Jason or Lucia|unsure=yes
Sisters of the Sea|kind=Stranger|who=Jason or Lucia|by=Rosebud|place=Oceanarium, Catalan Key|at=16.9 -1840.9 4.6|how=Talk to the Dodos Rising protesters outside, then wait for Rosebud's message.|time=Night.|tip=Study the orca before you free it.
That's Where The Money Is...|kind=Stranger|who=Jason or Lucia|by=Yasmani|place=Cafe Orquidea, the table by the window|at=1707.3 1120.5 4.3|after=VCIA Takedown|how=Wait at the cafe.|time=Weekdays 12 to 10 pm, weekends 11 am to 11 pm.|unsure=yes
Advanced Skunk Apeonomics|kind=Stranger|who=Jason or Lucia|by=Kirk|place=Cottonmouth Lake|after=Skunk Apeology 101|how=Find Kirk's tree effigies in Pelican Valley, then wait for his message.|time=Night only.|tip=Some players could only start it as Lucia.
Aerial Application (3)|kind=Stranger|who=Jason or Lucia|by=Kyle|place=McKittrick Farm|at=-4059.4 4086.1 37.7|after=Aerial Application (1)|how=A later flight for Kyle.|unsure=yes
Aerial Application (2)|kind=Stranger|who=Jason or Lucia|by=Kyle|place=McKittrick Farm|after=Aerial Application (1)|how=A later flight for Kyle.|unsure=yes
Bring Out the Chimp|kind=Stranger|who=Jason or Lucia|by=Noah|place=By the river in Southside|at=-2170 -1969.1 1.5|how=Give your details to the Dodos Rising protesters. Come alone.|tip=A hat lies on the dock by the empty cage.
Twin Flames|kind=Stranger|who=Jason or Lucia|by=Tyler|place=Fracking site near Watson Bay|at=-4840.1 -3401.9 2.9|after=Bring Out the Chimp; Sisters of the Sea|how=After the first two Dodos Rising jobs. Come alone.|time=By day.
Dodo, Rise!|kind=Stranger|who=Jason or Lucia|place=Emerald Springs, Kelly County|at=-4085.6 2557 9.9|after=Twin Flames|how=After *Twin Flames*.|time=By day.
See You Again|kind=Stranger|who=Jason|by=Yago|unsure=yes
Skunk Apeology 101|kind=Stranger|who=Jason or Lucia|by=Kirk|place=Near the Pelican River|at=-3819.7 -3404.7 1.3|how=Read one of Kirk's flyers in a bar or gas station, for example in the Rusty Anchor, and call him.|time=Night only.
The Final Flush|kind=Stranger|who=Jason or Lucia|by=Dr. Merle|place=Frank's Waffles, Tequesta|at=-1206.6 -1214.2 3|how=Scan a No Flushers poster in a public toilet and answer the text.
]]
local details = {}
-- The fields of one mission as a new table, or nil. at: numbers, after: names, auto and unsure: true.
local function read(text, name)
    local _, from = string.find(text, "\n" .. name .. "|", 1, true)
    if from == nil then
        return nil
    end
    local out = {}
    for field in string.gmatch(string.sub(text, from + 1, string.find(text, "\n", from, true) - 1), "[^|]+") do
        local eq = string.find(field, "=", 1, true)
        local key, value = string.sub(field, 1, eq - 1), string.sub(field, eq + 1)
        if key == "at" or key == "after" then
            local all = {}
            for part in string.gmatch(value, key == "at" and "[^ ]+" or "[^;]+") do
                table.insert(all, key == "at" and tonumber(part) or (string.gsub(part, "^ ", "")))
            end
            out[key] = all
        else
            out[key] = value == "yes" and true or value
        end
    end
    return out
end
-- The menu asks for the same one again and again, so the last one is kept.
local function asker(text)
    local last, got = nil, nil
    return function(name)
        if name ~= last then
            last, got = name, read(text, name)
        end
        return got
    end
end
details.story, details.task = asker(STORY), asker(TASKS)
return details
