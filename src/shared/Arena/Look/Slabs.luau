--!strict
-- A floor of irregular slabs with cracks between them, for the maps on ice and on rock: a quarter of the circle that fits to itself,
-- so that four of them make the floor. The slabs are flat on top, y = 0: a mech walks over the cracks.

local Kit = require(script.Parent.Kit)
local Shape = require(script.Parent.Parent.Parent.Mech.Shape)
local Plan = require(script.Parent.Parent.Plan)

local v2, v3 = Vector2.new, Vector3.new
local UP = Vector3.yAxis

local QUARTER = 90
-- How deep a crack is, and where the light in it lies.
local DEEP, LIGHT = -0.3, -0.2
-- A corner at least every so many degrees.
local FINE = 5
-- The limit of the field is a crack too, a round one.
local LIMIT = Plan.RADIUS + 1.5

export type Design = {
	seed: number,
	-- Where the slabs begin; inside of it is something else.
	from: number,
	tones: { Color3 },
	edge: Color3,
	-- What one sees in the cracks.
	under: Color3,
	-- Half of a crack, the slanted edge beside it, and how crooked everything is (studs).
	gap: number,
	bevel: number,
	rough: number,
	-- The share of the cracks that glow.
	hot: number,
}

local Slabs = {}

-- The circles between the slabs, and how many slabs there are in a quarter between this one and the next.
local function circles(from: number): ({ number }, { number })
	return { from, 45, 70, 96, LIMIT, Plan.WALL + 4 }, { 3, 4, 5, 6, 6 }
end

type Row = { Vector2 }

-- Moves every corner of a ring inwards.
local function shrunk(ring: Row, amount: number): Row
	local area = 0
	for i, p in ring do
		local q = ring[i % #ring + 1]
		area += p.X * q.Y - q.X * p.Y
	end
	local turn = if area > 0 then 1 else -1
	local result = {}
	for i, p in ring do
		local before = (p - ring[(i - 2) % #ring + 1]).Unit
		local after = (ring[i % #ring + 1] - p).Unit
		local a, b = v2(-before.Y, before.X) * turn, v2(-after.Y, after.X) * turn
		result[i] = p + (a + b) * (amount / math.max(1 + a:Dot(b), 0.5))
	end
	return result
end

function Slabs.draw(design: Design): (paint: Shape.Shape, glow: boolean) -> ()
	return function(shape, glow)
		local random = Random.new(design.seed)
		local radii, counts = circles(design.from)
		-- Every circle is a little wavy, but closes after a quarter.
		local waves = {}
		for i, radius in radii do
			local still = i == 1 or radius >= LIMIT
			waves[i] = { size = if still then 0 else design.rough, turn = random:NextNumber(0, 6.28) }
		end
		local function on(i: number, angle: number): Vector2
			local a = math.rad(angle)
			local wave = waves[i]
			local r = radii[i]
				+ wave.size * (0.6 * math.sin(8 * a + wave.turn) + 0.4 * math.sin(20 * a + 2 * wave.turn))
			return v2(math.sin(a), math.cos(a)) * r
		end
		local function high(p: Vector2, y: number): Vector3
			return v3(p.X, y, p.Y)
		end

		if not glow then
			local outer, inner = {}, {}
			for angle = 0, QUARTER, FINE do
				local a = math.rad(angle)
				local way = v3(math.sin(a), 0, math.cos(a))
				table.insert(outer, way * (Plan.WALL + 4) + UP * DEEP)
				table.insert(inner, way * (design.from - 2) + UP * DEEP)
			end
			Kit.ribbon(shape, outer, inner, UP, design.under)
		end

		for band, count in counts do
			-- The sides of the slabs are slanted: another angle on the inner circle than on the outer one.
			local inside, outside = {}, {}
			for k = 0, count do
				local loose = if k == 0 or k == count then 0 else design.rough / radii[band + 1] * 57
				local angle = QUARTER * k / count
				inside[k] = angle + loose * random:NextNumber(-1.4, 1.4)
				outside[k] = angle + loose * random:NextNumber(-1.4, 1.4)
			end
			for k = 1, count do
				local tone = design.tones[random:NextInteger(1, #design.tones)]
				local steps = math.max(math.ceil((outside[k] - outside[k - 1]) / FINE), 2)
				-- Around the slab: first the outer circle, then back on the inner one.
				local ring: Row = {}
				for s = 0, steps do
					table.insert(ring, on(band + 1, outside[k - 1] + (outside[k] - outside[k - 1]) * s / steps))
				end
				for s = steps, 0, -1 do
					table.insert(ring, on(band, inside[k - 1] + (inside[k] - inside[k - 1]) * s / steps))
				end
				local heat = random:NextNumber()
				if glow then
					if heat < design.hot then
						-- Under the slab and a little further than it: only its cracks are bright.
						local wide = shrunk(ring, -design.gap * 0.55)
						for s = 1, steps do
							local a, b = wide[s], wide[s + 1]
							local c, d = wide[#wide - s], wide[#wide + 1 - s]
							Kit.face(
								shape,
								{ high(a, LIGHT), high(b, LIGHT), high(c, LIGHT), high(d, LIGHT) },
								UP,
								nil,
								true
							)
						end
					end
					continue
				end
				local top, foot = shrunk(ring, design.gap + design.bevel), shrunk(ring, design.gap)
				for s = 1, steps do
					Kit.face(
						shape,
						{ high(top[s], 0), high(top[s + 1], 0), high(top[#top - s], 0), high(top[#top + 1 - s], 0) },
						UP,
						tone
					)
				end
				for i, p in top do
					local j = i % #top + 1
					Kit.face(
						shape,
						{ high(p, 0), high(top[j], 0), high(foot[j], DEEP), high(foot[i], DEEP) },
						UP,
						design.edge
					)
				end
			end
		end
		if glow then
			-- As far as a robot can go.
			local outer, inner = {}, {}
			for angle = 0, QUARTER, FINE do
				local a = math.rad(angle)
				local way = v3(math.sin(a), 0, math.cos(a))
				table.insert(outer, way * (LIMIT + design.gap * 0.7) + UP * (LIGHT + 0.03))
				table.insert(inner, way * (LIMIT - design.gap * 0.7) + UP * (LIGHT + 0.03))
			end
			Kit.ribbon(shape, outer, inner, UP, nil, true)
		end
	end
end

-- A flat round piece in the middle: rings of a radius and a colour, from the outside in. Each lies a little higher.
function Slabs.disc(shape: Shape.Shape, count: number, rings: { { radius: number, color: Color3 } }, low: number)
	local function ring(radius: number, y: number): { Vector3 }
		local points = {}
		for i = 0, count do
			local a = 2 * math.pi * (i + 0.5) / count
			points[i + 1] = v3(math.sin(a) * radius, y, math.cos(a) * radius)
		end
		return points
	end
	for i, entry in rings do
		local inner = if rings[i + 1] then rings[i + 1].radius else 0.01
		Kit.ribbon(shape, ring(entry.radius, low), ring(inner, low), UP, entry.color)
	end
end

return Slabs
