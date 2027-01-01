# Performance and map system

This page explains how the mod puts its markers on the map, what that costs, and how version 1.5.0 compares with 1.4.0. It is background reading. For the settings, see [Many subcategories on the map](user-guide.md#many-subcategories-on-the-map).

- [Summary](#summary)
- [How the map works](#how-the-map-works)
- [Comparison with 1.4.0](#comparison-with-140)
- [Frame times in the game](#frame-times-in-the-game)
- [The spike every 2 seconds](#the-spike-every-2-seconds)
- [Marker limits of the game](#marker-limits-of-the-game)
- [Is the higher limit still needed?](#is-the-higher-limit-still-needed)
- [Memory](#memory)
- [What was not measured](#what-was-not-measured)

Some words used here:

- A **tick** is one run of the mod's script. In the game, there is one per frame.
- A **marker** belongs to the game's own map system. The game draws it on the map and the minimap.
- An **entry** is one single thing to find or do. A combined marker stands for several entries. An animal has one entry with several locations, and counts here with the location closest to you.

## Summary

- **Nothing is left out.** In the same test with nearly all subcategories on, 1.4.0 left about 2,210 of 4,451 entries without a marker. In 1.5.0, every one of 5,212 entries has a marker or is part of one. The same is true in a calculation with all 8,486 entries that have a location.
- **Changes are quick.** A subcategory you turn on or off is ready after 0.1 seconds instead of 1.5.
- **Starting and loading take about a third of the time.**
- **The mod's work per tick stayed about the same,** although there are more entries: about 0.2 ms in this test.
- **The regular spike is gone.** 1.4.0 had one of up to 3 ms every 2 seconds.

## How the map works

While the map is open, the game holds all scripts. A script can still draw then, but it can't add, remove or move markers. Two things follow from that:

- Drawing our own markers over the map is possible, but in every test they lagged behind when the map moved. That is why the mod uses the game's own markers.
- Something else has to move the markers while the map is open. That is the job of the mod's [add-on](mouse-add-on.md).

### The supply of markers

Up to version 1.4.0, every marker belonged to one location, and the script had to place all of them before you opened the map. Turning on a subcategory meant removing and placing hundreds of markers.

Since 1.5.0, no marker belongs to an entry. The script keeps a **supply** of markers, parked far outside the map. The add-on knows all entries, and gives the markers to the entries you are looking at. So when you turn on a subcategory, drive a long way or collect something, no marker has to be made or removed once the supply is there. Only the change goes to the add-on.

### While the map is closed

1. The script sends the add-on the entries of all subcategories that are on. When you collect something, it only sends that one change.
2. The add-on works out which entries share a marker, on 58 levels. On the first level, only entries at the very same position do. On each further level, markers are kept about 19% further apart, from 1.5 m up to 24 km. Each level is built on the one before. So zooming in only takes combined markers apart, zooming out only combines them, and moving the map at the same zoom changes nothing.
3. For each level, it works out how wide the view may be so that there are enough markers wherever you look.
4. The script fills up the supply, with at most 48 markers per tick. After the first four, it stops once 1.5 ms are used up. A slower PC places fewer per tick instead of stuttering.
5. Entries within 120 m of you, at most 60, get a marker of their own, because the minimap needs one.

Steps 2 and 3 run in a thread of the add-on, not in the game's. With all 8,486 entries, they take about 0.1 to 0.3 seconds on the test PC.

### While the map is open

1. About 30 times a second, the add-on looks at the position and the zoom of the map. If nothing has changed, it does nothing.
2. It picks the level for the zoom, and the entries in view with a small edge around them.
3. Markers that are already right stay. Others are moved to where they are needed. If that takes more than 1,000 moves, the rest follows at the next look.
4. A marker can take on the look of any subcategory, and one that stands for several entries gets an icon with a plus. So all subcategories share one supply.
5. The marker under the cursor and the one with your waypoint are treated separately, so that the map doesn't jump and the waypoint keeps its place.
6. The add-on writes down which entries each marker stands for. The script reads that to draw the marker card.

When the map closes, every marker gets its old look back and is parked again.

### How close is too close?

With **Combine Distance** set to **Automatic**, markers of the same kind combine when they are closer than 1% of the width of the view, a little less than the width of a marker. If the markers would run out, the distance grows. If it would grow beyond 3.5% of the width, related subcategories combine as well, even if you keep them apart in **Combined Subcategories**. The marker card then says so.

How the add-on reads the map's camera is based on [Leonida-Map-Tracker](https://github.com/dimouch-design/Leonida-Map-Tracker) (MIT). The messages between the script and the add-on are described in [PROTOCOL.md](../addon/PROTOCOL.md).

### The way here

| Version | What was on the map |
|---|---|
| 1.2 | Up to 900 markers of the mod |
| 1.3.0 | Up to 2,000 markers of the mod. More entries than that were missing |
| 1.4.0 | Up to 2,350 markers in total. Entries of the same subcategory shared one, at most 100 m apart, and the farthest entries were missing when that was not enough. Combined markers never came apart |
| 1.5.0 | Up to 2,350 markers in total. Everything in view has a marker or is part of one |

"In total" includes the markers of the game and of other mods. The experimental setting **Split Markers** of 1.4.0 was the first step to the new map system. It moved markers while the map was open, but each subcategory had its own reserve, and a reserve one subcategory didn't need could not help another.

## Comparison with 1.4.0

Both versions ran the same test in VISE's test runner, outside the game: 50 ticks a second, 350 markers of the game and other mods, and a save with open entries everywhere. All subcategories were on, except those with very many entries, such as loot boxes and shops. Each version ran three times. The loading times were the same every time, because they are counted in ticks.

| | 1.4.0 | 1.5.0 |
| :--- | ---: | ---: |
| Entries in this test | 4,451 | 5,212 |
| Entries left out | 2,204 to 2,214 | 0 |
| Markers in use by the mod | 1,960 | 1,860 |
| Everything on the map after the mod starts | 19.5 s | 6.4 s |
| Another save loaded | 6.7 s | 2.4 s |
| One subcategory turned off | 1.5 s | 0.1 s |
| One subcategory turned on | 1.5 s | 0.1 s |
| Map up to date after a 3 km drive | 4.0 to 4.3 s | 1.4 to 1.6 s |
| The mod's work per tick, standing or driving | about 0.2 ms | about 0.2 ms |

- The start includes the time the test takes to load a save, which is the same for both.
- After a drive, the old markers stay on the map until the new ones are ready. In 1.5.0, something is missing for 0.04 seconds at most.
- The test for 1.5.0 was repeated with the build of 1 January 2027, with the same results except for 0.1 seconds at the start.

**Where the time went in 1.4.0.** Most of it was the mod being careful, not the game being slow: a pause of 0.1 seconds between two subcategories while it read what is collected, one subcategory per tick while it handed them over, and 16 markers per tick while it placed them. Now subcategories are read one per tick without the pause, and markers are placed as fast as the time limit allows.

## Frame times in the game

**Why we tested it.** A player reported lag spikes. The simulations showed that the scripts need little time, but they can't show what the game itself needs for more than 2,000 extra markers.

**Setup.** A separate copy of the game with Darner and VISE, a new save, and a development build of 1.5.0 from 31 December 2026, before the supply of markers. Ryzen 7 9800X3D, RTX 4090, lowest graphics settings, no frame limit, no VSync. The player stood still, and the minimap was visible. All subcategories were on for 30 seconds, then off, and so on, in seven parts of about 3,000 frames each.

| Part | Subcategories | Markers in the game | Average frame | Slowest 1% from | The mod's own work |
| ---: | :--- | ---: | ---: | ---: | ---: |
| 1 | on | 2,316 | 10.21 ms | 14.95 ms | 0.46 ms |
| 2 | off | 50 | 10.16 ms | 14.75 ms | 0.22 ms |
| 3 | on | 2,316 | 9.98 ms | 14.02 ms | 0.43 ms |
| 4 | off | 50 | 9.98 ms | 13.70 ms | 0.20 ms |
| 5 | on | 2,316 | 9.99 ms | 13.92 ms | 0.43 ms |
| 6 | off | 50 | 9.99 ms | 13.94 ms | 0.20 ms |
| 7 | on | 2,316 | 10.06 ms | 13.94 ms | 0.43 ms |

Comparing each part with the ones before and after it gives differences between -0.09 and +0.04 ms. That is within the noise, so the markers cost nothing we could measure.

**What this does not show.** The graphics card was at 97 to 99% in all parts, so it set the frame rate. A small extra load on the processor could be hidden behind it. Slower processors, driving and the raised limit were not part of this test.

## The spike every 2 seconds

In the same test, we timed the parts of the script one by one. Every 2 seconds, one tick took about 3 ms, even with all subcategories off:

| Part of the script | Longest time | Ticks over 1.5 ms, in 210 s |
| :--- | ---: | ---: |
| Check for opened containers | 2.95 ms | 103 |
| Looking after the markers | 1.86 ms | 8 |
| All other parts that were timed | 1.55 ms | 1 |

The game keeps one list of everything that was opened. To find SCOOP containers, 1.4.0 read all of it every 2 seconds, wherever you were. On the test PC, those frames did not take noticeably longer. On a slower processor, this was the most likely small, regular stutter from the mod. We can't say whether it is what the player had reported.

Now the mod compares your position with the known SCOOP containers twice a second, which costs very little. It reads the game's list only while you are within 25 m of one, every 5 seconds, and once more after you leave. After loading a save, it reads the list a few times wherever you are, to find containers you opened earlier.

## Marker limits of the game

There are several limits, one behind the other. All numbers were measured or read in game version 1.0.2.1.

| Limit | Size | What happens there |
| :--- | ---: | :--- |
| List of everything scripts have asked for, markers among it | 2,478 slots | The game refuses new markers at about 2,450 in use |
| The game's store of markers | 3,300 | Not reached with the limits the mod uses |
| Fixed tables in the game's drawing code | 3,328 | The game crashed soon after a marker was placed behind this position |

- **2,350** is the normal limit of the mod. It leaves the game about 100 markers below the first limit, because missions use the same list.
- **3,100** is the limit with **Higher Map Marker Limit**. While the game starts, the add-on changes one instruction, so that the game makes the first list with 1,500 more slots. Two sessions of 7 and 9 minutes with 3,100 markers were stable. Going closer to 3,328 is not safe, because the game adds markers of its own while the map is open.

Even the higher limit is not enough for all entries at once, so some form of combining is always needed.

## Is the higher limit still needed?

Not to see everything: no entry is missing with the normal limit either. It decides how early markers combine. This was calculated with the code of the add-on, for all 8,486 entries with the whole map in view and **Combine Distance** on **Automatic**:

| | Markers on the map | Of these, single entries |
| :--- | ---: | ---: |
| Normal limit, few other markers | 2,144 | 898 |
| Normal limit, about 1,100 markers of other mods | 1,084 | 305 |
| Higher limit, few other markers | 2,850 | 1,429 |

With fewer subcategories, the limit hardly matters. In the same calculation with **Only when needed**, 1,103 entries of 12 subcategories all kept a marker of their own.

So the setting stays experimental and off by default. Try it if your markers combine more than you like.

## Memory

VISE allows each script 16 MB (16,384 KB) and stops one that needs more. In the harshest test outside the game, with the raised limit, 3,100 markers and everything on, 1.4.0 needed up to 13,152 KB, and a development build of 1.5.0 up to 13,143 KB, although it has thousands more entries. The entries are also kept in the add-on, whose memory does not count toward that limit.

The mod places no more markers when its memory gets short. Nothing is left out because of that either: the add-on combines more.

## What was not measured

- How long the add-on takes to move the markers in the game while the map is open. An early prototype needed at most 1.4 ms, in its own thread. The present version handles more entries.
- Loading and frame times in the game with the released version. The frame times above come from the development build named there.
- PCs on which the processor sets the frame rate.
- The marker limits with other launchers than Darner.

If the mod makes your game stutter, please [report it](troubleshooting.md#reporting-a-problem) with your processor, graphics card and launcher.
