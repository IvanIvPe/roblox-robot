--!strict
-- The floor: dark steel panels with grooves, thin rings of light, the emblem in the middle and a start pad for each robot.
-- Calm on purpose: robots, shots and the danger rings on it must stand out.

local Kit = require(script.Parent.Kit)
local Shape = require(script.Parent.Parent.Parent.Mech.Shape)
local Plan = require(script.Parent.Parent.Plan)

local rgb, v3 = Color3.fromRGB, Vector3.new
local UP = Vector3.yAxis
-- A plate that lies on its back: its front looks up, its outline is x and z.
local FLAT = CFrame.Angles(math.rad(90), 0, 0)

-- Three tones that hardly differ, and the grooves.
local TONES = { rgb(57, 62, 80), rgb(63, 69, 88), rgb(51, 56, 73) }
local EDGE = rgb(80, 88, 112)
local GROOVE = -0.25
-- Half of a groove, and the width of the slanted edge of a panel.
local GAP, BEVEL = 0.32, 0.3
-- The strips of light lie a little lower than the panels.
local LIGHT = -0.08

local EMBLEM = 22
-- From the middle: the middles of the grooves with light. The outer one is as far as a robot can go.
local RINGS = { 71, Plan.RADIUS + 1.5 }
-- A corner every so many degrees on all circles, so that they stay parallel.
local FINE = 5
local WEDGE = 30

local function at(angle: number, radius: number, aside: number, y: number): Vector3
	local a = math.rad(angle)
	return v3(math.sin(a) * radius + math.cos(a) * aside, y, math.cos(a) * radius - math.sin(a) * aside)
end

-- One panel between two circles and two angles, with cut corners.
local function panel(
	shape: Shape.Shape,
	inner: number,
	outer: number,
	from: number,
	to: number,
	color: Color3,
	corner: number?
)
	local cut = corner or 1.6
	local function rows(gap: number, y: number): ({ Vector3 }, { Vector3 })
		local far, near = {}, {}
		local r1, r2 = inner + gap, outer - gap
		table.insert(far, at(from, r2 - cut, gap, y))
		table.insert(near, at(from, r1 + cut, gap, y))
		table.insert(far, at(from, r2, gap + cut, y))
		table.insert(near, at(from, r1, gap + cut, y))
		for angle = from + FINE, to - FINE, FINE do
			table.insert(far, at(angle, r2, 0, y))
			table.insert(near, at(angle, r1, 0, y))
		end
		table.insert(far, at(to, r2, -gap - cut, y))
		table.insert(near, at(to, r1, -gap - cut, y))
		table.insert(far, at(to, r2 - cut, -gap, y))
		table.insert(near, at(to, r1 + cut, -gap, y))
		return far, near
	end
	local far, near = rows(GAP + BEVEL, 0)
	local farFoot, nearFoot = rows(GAP, GROOVE)
	Kit.ribbon(shape, far, near, UP, color)
	Kit.ribbon(shape, far, farFoot, UP, EDGE)
	Kit.ribbon(shape, near, nearFoot, UP, EDGE)
	for _, k in { 1, #far } do
		Kit.face(shape, { far[k], near[k], nearFoot[k], farFoot[k] }, UP, EDGE)
	end
end

local function arc(radius: number, y: number): { Vector3 }
	local points = {}
	for angle = 0, WEDGE, FINE do
		table.insert(points, at(angle, radius, 0, y))
	end
	return points
end

local function wedge(shape: Shape.Shape)
	Kit.ribbon(shape, arc(Plan.WALL + 4, GROOVE), arc(EMBLEM - 2, GROOVE), UP, Kit.DEEP)
	-- Between which circles, and into how many panels.
	local bands = {
		{ EMBLEM + 0.6, 45, 2 },
		{ 45, RINGS[1] - 0.6, 3 },
		{ RINGS[1] + 0.6, 97, 3 },
		{ 97, RINGS[2] - 0.7, 6 },
		{ RINGS[2] + 0.7, Plan.WALL + 3, 2 },
	}
	for b, band in bands do
		local count = band[3]
		for i = 0, count - 1 do
			local tone = TONES[(b * 2 + i * (if b % 2 == 0 then 2 else 1)) % 3 + 1]
			panel(shape, band[1], band[2], i * WEDGE / count, (i + 1) * WEDGE / count, tone)
		end
	end
	-- They go under the panels, so that no gap is seen beside them.
	for i, radius in RINGS do
		local half = if i == 1 then 0.35 else 0.45
		Kit.ribbon(shape, arc(radius + half, LIGHT), arc(radius - half, LIGHT), UP, nil, true)
	end
end

-- Two halves that meet in a lightning bolt, as the two robots do. The same after half a turn.
local GAP_BOLT = 0.7
local BOLT = { Vector2.new(4.4, -30), Vector2.new(-4, 2), Vector2.new(4, -2), Vector2.new(-4.4, 30) }

local function emblem(shape: Shape.Shape)
	local edge = {}
	for angle = 0, 360, 15 do
		table.insert(edge, at(angle, EMBLEM + 1, 0, GROOVE))
	end
	Kit.face(shape, edge, UP, Kit.INK)
	-- The rim: twelve pieces, lighter than the floor.
	for i = 0, 11 do
		local tone = if i % 2 == 0 then Kit.PLATE else Kit.STEEL
		panel(shape, EMBLEM - 3.4, EMBLEM + 0.4, i * 30, (i + 1) * 30, tone, 0.6)
	end

	local radius = EMBLEM - 4.2
	for _, side in { 1, -1 } do
		-- One half: around on the circle, then back along the bolt, GAP_BOLT beside its middle.
		local outline = {}
		local from, to = math.rad(6), math.rad(181.3)
		for k = 0, 12 do
			local a = from + (to - from) * k / 12
			table.insert(outline, Vector2.new(math.sin(a), -math.cos(a)) * radius * side)
		end
		for _, corner in { BOLT[3], BOLT[2] } do
			table.insert(outline, (corner + Vector2.new(1.53, -1.88) * GAP_BOLT) * side)
		end
		shape:plate(FLAT * CFrame.new(0, 0, 0.14), outline, 0.28, {
			color = TONES[2],
			edge = Kit.PALE,
			bevel = 0.24,
			line = 0,
		})
	end
end

-- The bolt between the halves, a thin ring around them, and the line between the two halves of the floor.
local function boltLight(shape: Shape.Shape)
	local points = {}
	for i, p in BOLT do
		points[i] = v3(p.X, LIGHT - 0.06, p.Y)
	end
	points[1] = points[2]:Lerp(points[1], 0.52)
	points[4] = points[3]:Lerp(points[4], 0.52)
	for i = 1, 3 do
		Kit.line(shape, points[i], points[i + 1], 1.7, UP)
	end
	-- The corners of the bolt.
	for i, way in { [2] = -1, [3] = 1 } do
		local p = points[i]
		Kit.face(shape, {
			p + v3(way * 2.6, 0, -way * 0.4),
			p + v3(-way * 0.4, 0, -way * 1.4),
			p + v3(-way * 0.8, 0, way * 0.6),
		}, UP, nil, true)
	end
	local radius = EMBLEM - 3.8
	local outer, inner = {}, {}
	for angle = 0, 360, 15 do
		table.insert(outer, at(angle, radius + 0.5, 0, LIGHT))
		table.insert(inner, at(angle, radius - 0.5, 0, LIGHT))
	end
	Kit.ribbon(shape, outer, inner, UP, nil, true)
	for _, way in { -1, 1 } do
		Kit.line(shape, v3(0, LIGHT, way * (EMBLEM + 0.6)), v3(0, LIGHT, way * (RINGS[2] - 0.5)), 0.6, UP)
	end
end

-- Arrows on a half of the emblem that point to the middle.
local function arrows(shape: Shape.Shape)
	for i = 0, 1 do
		local z, wide = 7.4 + i * 3.4, 3 + i * 1.2
		for _, side in { -1, 1 } do
			Kit.face(shape, {
				v3(0, 0.05, z),
				v3(0, 0.05, z + 1.1),
				v3(side * wide, 0.05, z + 1.1 + wide * 0.8),
				v3(side * wide, 0.05, z + wide * 0.8),
			}, UP, nil, true)
		end
	end
end

local PAD = 15

local function hexagon(radius: number, y: number): { Vector3 }
	local points = {}
	for i = 0, 6 do
		table.insert(points, at(60 * i, radius, 0, y) + v3(0, 0, Plan.HALF))
	end
	return points
end

-- Where a robot starts, with the lane that leads to it from its gate.
local function pad(shape: Shape.Shape)
	Kit.ribbon(shape, hexagon(PAD + 0.5, -0.1), hexagon(PAD, 0.1), UP, EDGE)
	Kit.ribbon(shape, hexagon(PAD, 0.1), hexagon(PAD - 1.6, 0.1), UP, Kit.PLATE)
	Kit.ribbon(shape, hexagon(PAD - 2.1, 0.1), hexagon(6.5, 0.1), UP, TONES[3])
	Kit.ribbon(shape, hexagon(6.5, 0.1), hexagon(0.01, 0.1), UP, TONES[1])
	for _, side in { -1, 1 } do
		local x = side * 12
		Kit.line(shape, v3(x, 0.06, Plan.HALF + 17), v3(x, 0.06, Plan.WALL + 1), 2, UP, Kit.DEEP)
	end
end

local function padLight(shape: Shape.Shape)
	arrows(shape)
	Kit.ribbon(shape, hexagon(PAD - 1.6, 0.08), hexagon(PAD - 2.1, 0.08), UP, nil, true)
	for _, side in { -1, 1 } do
		local x = side * 12
		Kit.line(shape, v3(x, 0.1, Plan.HALF + 17.4), v3(x, 0.1, Plan.WALL + 1), 0.4, UP)
		for i = 0, 2 do
			local z = Plan.HALF + 27 + i * 14
			Kit.face(shape, {
				v3(0, 0.08, z),
				v3(0, 0.08, z + 1.3),
				v3(side * 4.5, 0.08, z + 4.3),
				v3(side * 4.5, 0.08, z + 3),
			}, UP, nil, true)
		end
	end
end

local wedges = {}
for i = 0, 360 / WEDGE - 1 do
	table.insert(wedges, i * WEDGE)
end

return {
	{ folder = "Floor", name = "Wedge", draw = wedge, angles = wedges, light = rgb(60, 86, 142) },
	{ folder = "Floor", name = "Emblem", draw = emblem, angles = { 90 } },
	{ folder = "Floor", name = "Bolt", draw = boltLight, angles = { 90 }, light = rgb(78, 108, 168) },
	{ folder = "Floor", name = "Pad", draw = pad, angles = Kit.GATES },
	{ folder = "Floor", name = "PadLight", draw = padLight, angles = Kit.GATES, team = true },
} :: { Kit.Item }
