-- The destination on places of the mod: it goes to the place the card shows. One that is set on the open map the game ties to the marker, so the
-- add-on moves that marker to the place at once (leonidacollectibles_split, "send"). When the map closes, the marker is parked again, and the
-- destination gets a point of its own on the place. When its place is collected, it goes away. Any other destination is the player's own.
local way: any = {}
local host: any = nil -- log, goal, set, clear, found, send
local picked: any = nil -- on the map: { id, spot, x, y, z, from, n, kept, on }. x, y, z: its place; from: where the destination may still be; on: not taken away again
local on: any = nil -- where it is: { spot, x, y, kept }. kept: it was collected already when it was picked, so it stays
local gone: any = nil -- where one of ours was, to be taken away: { x, y, n }
local looked = 0
local NEAR, WAIT, PARKED = 5, 90, 20000 -- metres, ticks until the markers are surely back, and x from where on no place of the game is

function way.use(h: any)
	host = h
end
local function is_found(s: any): boolean
	return host.found[s[1] or s.id] == true
end
local function near(d: any, x: number?, y: number?): boolean
	return x ~= nil and y ~= nil and math.abs(d.x - x) < NEAR and math.abs(d.y - y) < NEAR
end

-- The destination is on this place now.
function way.set(s: any, x: number, y: number)
	gone = nil -- a new one
	on, looked = { spot = s, x = x, y = y, kept = is_found(s) }, 0
end
-- Its place, when it is one of ours and at x, y.
function way.at(x: number, y: number): any
	return if on ~= nil and near(on, x, y) then on else nil
end

-- The player took the circle of this entry (by its key) away: a destination on it goes too, and its card with it.
function way.drop(key: string)
	local function away(x: number, y: number)
		gone = { x = x, y = y, n = 0 } -- the game can need a few ticks until it has one that was just set
	end
	if picked ~= nil and picked.spot.id == key then
		away(picked.x, picked.y)
		picked = nil
	end
	if on ~= nil and on.spot.id == key then
		away(on.x, on.y)
		on = nil
	end
end

local function choose(id: number, s: any, first: any, x: number, y: number, tell: boolean)
	local from = if picked ~= nil and picked.id == id then picked.from else {}
	table.insert(from, { x, y })
	local px, py, pz = x, y, first.z
	local p, ax, ay, az = (if tell then host.send else host.where)(id, s)
	if p ~= nil then
		px, py, pz = ax, ay, az
		table.insert(from, { ax, ay })
	end
	picked = { id = id, spot = s, x = px, y = py, z = pz, from = from, n = 0, kept = is_found(s), on = tell }
end
-- On the open map, without natives: the button for a destination was pressed on marker `id`, which stands on x, y and whose card shows `s`.
-- first: the place it stands on. The same button takes one away.
function way.pick(id: number, s: any, first: any, x: number, y: number)
	local there = if picked ~= nil then picked.id == id and picked.on else on ~= nil and near(on, x, y)
	choose(id, s, first, x, y, not there)
end
-- The card on marker `id` went on to `s`: a destination on it goes along. here: ours lies below the destination's own point, which only moves
-- once the map is closed.
function way.turn(id: number, s: any, first: any, x: number, y: number, here: boolean)
	if here then
		local _, ax, ay, az = host.where(id, s)
		if ax ~= nil then
			picked = { id = id, spot = s, x = ax, y = ay, z = az, from = { { x, y } }, n = 0, kept = is_found(s), on = false }
		end
	elseif picked ~= nil and picked.id == id then
		choose(id, s, first, x, y, picked.on)
	elseif picked == nil and on ~= nil and near(on, x, y) then -- the game still has it tied to this marker
		choose(id, s, first, x, y, true)
	end
end

local function settle()
	local p = picked
	p.n += 1
	local d = host.goal()
	if d == nil then
		if p.n >= WAIT then
			picked = nil
		end
		return
	end
	if not p.kept and is_found(p.spot) then -- collected in the meantime
		picked = nil
		host.clear()
		host.log("destination: collected, " .. tostring(p.spot.id))
		return
	end
	if near(d, p.x, p.y) then
		if p.n == 1 then
			way.set(p.spot, p.x, p.y)
		end
		if p.n >= WAIT then
			picked = nil
		end
		return
	end
	picked = nil
	local ours = d.x > PARKED -- the marker is back where the supply is parked
	for _, f in ipairs(p.from) do
		ours = ours or near(d, f[1], f[2])
	end
	if ours then
		host.set({ x = p.x, y = p.y, z = p.z })
		way.set(p.spot, p.x, p.y)
		host.log(string.format("destination from the map: %s (%.1f, %.1f)", tostring(p.spot.id), p.x, p.y))
	end
end

-- Every tick: the map is closed then.
function way.tick()
	if picked ~= nil then
		settle()
	end
	if gone ~= nil then
		gone.n += 1
		local d = host.goal()
		if d ~= nil and near(d, gone.x, gone.y) then
			host.clear()
			host.log("destination: taken away with its circle")
		end
		if gone.n >= WAIT then
			gone = nil
		end
	end
	if on ~= nil and not on.kept and is_found(on.spot) then
		local d = host.goal()
		if d ~= nil and near(d, on.x, on.y) then
			host.clear()
			host.log("destination: collected, " .. tostring(on.spot.id))
		end
		on = nil
	end
	looked += 1
	if looked >= WAIT and on ~= nil and picked == nil then -- taken away, or put somewhere else?
		looked = 0
		local d = host.goal()
		if d == nil or not near(d, on.x, on.y) then
			on = nil
		end
	elseif looked >= WAIT and picked == nil then
		looked = 0
		local d = host.goal()
		if d ~= nil and d.x > PARKED then -- on a marker of ours, and nobody saw for which entry
			host.clear()
			host.log("destination: on a parked marker, taken away")
		end
	end
end

return way
