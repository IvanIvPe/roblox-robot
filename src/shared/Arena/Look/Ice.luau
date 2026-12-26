--!strict
-- The ice: a stadium cut into a frozen sea, crystals behind the last row, snowy mountains all around and northern lights above.

local Look = script.Parent
local Cover = require(Look.Cover)
local Kit = require(Look.Kit)
local Rail = require(Look.Rail)
local Sky = require(Look.Sky)
local Slabs = require(Look.Slabs)
local Shape = require(Look.Parent.Parent.Mech.Shape)
local Maps = require(Look.Parent.Maps)
local Plan = require(Look.Parent.Plan)

local rgb, v2, v3, P = Color3.fromRGB, Vector2.new, Vector3.new, Shape.P
local IN, UP = Vector3.new(0, 0, -1), Vector3.yAxis
local LINE = 0.14

local SNOW, PALE = rgb(214, 228, 240), rgb(168, 204, 226)
local ICE, BLUE, DEEP = rgb(124, 168, 200), rgb(82, 128, 170), rgb(44, 78, 122)
local CYAN = rgb(120, 226, 240)

-- The floor.

local EMBLEM = 22
local slabs = Slabs.draw({
	seed = 21,
	from = EMBLEM,
	tones = { rgb(94, 116, 138), rgb(102, 125, 147), rgb(86, 107, 129), rgb(96, 121, 140) },
	edge = rgb(168, 198, 220),
	under = rgb(34, 66, 106),
	gap = 0.34,
	bevel = 0.42,
	rough = 2.6,
	hot = 0.16,
})

local function emblem(shape: Shape.Shape)
	Slabs.disc(shape, 24, {
		{ radius = EMBLEM + 1, color = rgb(34, 66, 106) },
		{ radius = EMBLEM - 0.4, color = PALE },
		{ radius = EMBLEM - 1.6, color = rgb(74, 108, 146) },
	}, 0)
end

-- A snowflake around the cover in the middle.
local function flake(shape: Shape.Shape)
	for i = 0, 5 do
		local turn = CFrame.Angles(0, math.rad(60 * i), 0)
		local function line(x1: number, z1: number, x2: number, z2: number, wide: number)
			Kit.line(shape, turn * v3(x1, 0.08, z1), turn * v3(x2, 0.08, z2), wide, UP)
		end
		line(0, 10.6, 0, 19.4, 0.9)
		for _, way in { -1, 1 } do
			line(0, 13.2, way * 3.4, 16.4, 0.7)
			line(0, 16, way * 2, 17.9, 0.6)
		end
	end
end

-- The wall: blocks of ice between steel posts.

local function side(shape: Shape.Shape)
	local random = Random.new(4)
	local face, back = Plan.WALL, Plan.WALL + 7
	Kit.arc(shape, {
		{ y = 0, from = face + 3, to = back },
		{ y = 14.4, from = face + 3, to = back },
	}, { color = DEEP, line = 0 })
	Rail.coping(shape)
	Rail.post(shape)
	local edges = { -15.4, -9.2, -1.6, 5.4, 11, 15.4 }
	for i = 1, #edges - 1 do
		local a, b = edges[i] + 0.12, edges[i + 1] - 0.12
		local middle = a + (b - a) * random:NextNumber(0.35, 0.65)
		local high = random:NextNumber(9.4, 12.6)
		local out = random:NextNumber(0, 0.9)
		-- Two faces that meet in an edge, and a slanted top with snow on it.
		local foot =
			{ v2(a, face + 1.4), v2(middle, face + 0.1 + out), v2(b, face + 1.6), v2(b, face + 4), v2(a, face + 4) }
		Kit.prism(shape, CFrame.identity, foot, {
			{ y = 0, share = 1 },
			{ y = high * 0.45, share = 0.99, z = 0.25 },
			{ y = high, share = 0.95, z = 0.5 },
			{ y = high + 1.2, share = 0.72, z = 0.9 },
		}, {
			color = ICE,
			bands = {
				[1] = if i % 2 == 0 then BLUE else ICE,
				[2] = if i % 2 == 0 then ICE else PALE,
				[3] = SNOW,
				[4] = SNOW,
			},
			line = LINE,
		})
	end
	-- Snow blown against the foot of the wall.
	Kit.prism(shape, CFrame.identity, {
		v2(-12, face - 1),
		v2(-4, face - 2.2),
		v2(5, face - 1.6),
		v2(13, face - 0.8),
		v2(13, face + 2),
		v2(-12, face + 2),
	}, {
		{ y = -0.1, share = 1 },
		{ y = 0.8, share = 0.72, z = 0.7 },
	}, { color = SNOW, line = 0 })
end

-- What stands behind the last row.

local function spike(shape: Shape.Shape, random: Random, base: Vector3, way: Vector3, radius: number, long: number)
	local frame = Shape.along(base, way)
	Kit.prism(shape, frame, Kit.outline(random, 6, radius, 0.35), {
		{ y = 0, share = 0.86 },
		{ y = long * 0.3, share = 1 },
		{ y = long * 0.72, share = 0.8 },
		{ y = long, share = 0 },
	}, {
		color = ICE,
		sides = { [1] = PALE, [2] = ICE, [3] = BLUE, [4] = DEEP, [5] = BLUE, [6] = PALE },
		line = 0,
	})
end

local SPIKES = {
	{ x = 0, z = 226, way = v3(0.04, 1, -0.2), radius = 11, long = 112 },
	{ x = -17, z = 230, way = v3(-0.32, 1, -0.1), radius = 8, long = 74 },
	{ x = 18, z = 228, way = v3(0.36, 1, -0.14), radius = 8.5, long = 84 },
	{ x = 9, z = 219, way = v3(0.16, 1, -0.42), radius = 5, long = 46 },
	{ x = -10, z = 220, way = v3(-0.14, 1, -0.36), radius = 4.4, long = 40 },
}

local function crystals(shape: Shape.Shape)
	local random = Random.new(9)
	for _, s in SPIKES do
		spike(shape, random, v3(s.x, -2, s.z), s.way, s.radius, s.long)
	end
end

-- A light inside of the three big ones, seen along the front.
local function crystalLight(shape: Shape.Shape)
	for i = 1, 3 do
		local s = SPIKES[i]
		local way = s.way.Unit
		local front = v3(s.x, -2, s.z) + IN * (s.radius * 1.02)
		Kit.line(shape, front + way * s.long * 0.3, front + way * s.long * 0.64 - IN * (s.radius * 0.2), 0.9, IN)
	end
end

-- The land around: snow, mountains in two rows and a station with a dome.

local SECTOR = 45
local LEVEL, NEAR, FAR = 1.6, 185, 1010
local ROCK = { rgb(70, 94, 130), rgb(60, 84, 120), rgb(80, 104, 138) }

local function land(seed: number): (Shape.Shape) -> ()
	return function(shape)
		local random = Random.new(seed)
		local outer, inner = {}, {}
		for i = 0, 3 do
			local a = math.rad((i / 3 - 0.5) * SECTOR)
			table.insert(outer, v3(math.sin(a) * FAR, LEVEL, math.cos(a) * FAR))
			table.insert(inner, v3(math.sin(a) * NEAR, LEVEL, math.cos(a) * NEAR))
		end
		Kit.ribbon(shape, outer, inner, UP, rgb(150, 178, 204))
		for _, row in
			{
				{ radius = 400, count = 5, low = 50, high = 105, wide = 62 },
				{ radius = 560, count = 4, low = 110, high = 200, wide = 110 },
				{ radius = 760, count = 4, low = 190, high = 330, wide = 170 },
			}
		do
			for i = 1, row.count do
				local angle = ((i - 0.5) / row.count - 0.5) * SECTOR + random:NextNumber(-2, 2)
				local at = CFrame.Angles(0, math.rad(angle), 0)
					* CFrame.new(0, 0, row.radius + random:NextNumber(-30, 30))
				local high = random:NextNumber(row.low, row.high)
				local wide = row.wide * random:NextNumber(0.85, 1.2)
				local foot = Kit.outline(random, 7, wide, 0.5)
				-- Snow from the middle up, at another height on every mountain.
				local x, z = random:NextNumber(-0.2, 0.2) * wide, random:NextNumber(-0.2, 0.2) * wide
				Kit.prism(shape, at, foot, {
					{ y = 0, share = 1 },
					{ y = high * 0.42, share = random:NextNumber(0.5, 0.6), x = x * 0.3, z = z * 0.3 },
					{ y = high * 0.7, share = random:NextNumber(0.2, 0.3), x = x * 0.8, z = z * 0.8 },
					{ y = high, share = 0, x = x, z = z },
				}, {
					color = SNOW,
					bands = { [1] = ROCK[random:NextInteger(1, #ROCK)], [2] = rgb(150, 178, 204), [3] = SNOW },
					line = 0,
				})
			end
		end
		-- The station.
		local at = CFrame.Angles(0, math.rad(random:NextNumber(-12, 12)), 0) * CFrame.new(0, LEVEL, 285)
		shape:lathe(
			at,
			P(17, 0, 17, 6, 15, 13, 9.6, 18, 0, 20),
			10,
			{ color = Kit.PALE, line = 0, bands = { [1] = Kit.STEEL } }
		)
		Kit.peg(shape, at * CFrame.new(26, 0, 4), v2(5, 5), v2(1.4, 1.4), 54, Kit.PLATE)
		Kit.peg(shape, at * CFrame.new(-30, 0, 2), v2(22, 12), v2(20, 10), 9, Kit.STEEL, SNOW)
	end
end

local function landLight(seed: number): (Shape.Shape) -> ()
	return function(shape)
		local random = Random.new(seed)
		-- The same first number as the station has after all mountains does not matter: these lights stand by themselves.
		for i = 1, 5 do
			local a = math.rad(random:NextNumber(-20, 20))
			local at = CFrame.Angles(0, a, 0) * CFrame.new(0, 0, 250 + i * 14)
			Kit.line(shape, at * v3(0, 3, 0), at * v3(0, 14 + i * 2, 0), 0.9, at:VectorToWorldSpace(IN))
		end
	end
end

-- The sky: green and violet curtains of light over a cold evening.

local COLORS = {
	{ -4, rgb(116, 140, 158) },
	{ 4, rgb(96, 126, 150) },
	{ 12, rgb(58, 90, 126) },
	{ 24, rgb(30, 54, 92) },
	{ 42, rgb(17, 31, 62) },
	{ 90, rgb(9, 15, 36) },
}
local GREEN, VIOLET = rgb(70, 226, 168), rgb(110, 92, 214)

local sky: Sky.Design = {
	around = 96,
	rows = Sky.rows(-4, 56, 3, 64, 74),
	color = function(angle, elevation)
		local color = Sky.blend(COLORS, elevation)
		local a = math.rad(angle)
		for i, band in { { low = 17, swing = 5, high = 30 }, { low = 27, swing = 7, high = 26 } } do
			-- Its lower edge winds along the horizon; above it the light fades.
			local edge = band.low
				+ band.swing * math.sin(2 * a + i * 2)
				+ band.swing * 0.6 * math.sin(5 * a + i)
				+ 1.6 * math.sin(11 * a)
			local up = (elevation - edge) / band.high
			if up > -0.12 and up < 1 then
				local strength = if up < 0 then 1 + up / 0.12 else (1 - up) ^ 1.7
				strength *= 0.35 + 0.65 * math.clamp(0.5 + math.noise(angle / 26, i * 9.1) * 1.4, 0, 1)
				strength *= 0.8 + 0.2 * math.sin(angle * 1.4 + i)
				color = color:Lerp(GREEN:Lerp(VIOLET, math.clamp(up * 1.5, 0, 1)), 0.62 * strength)
			end
		end
		return color
	end,
	stars = 130,
	lowest = 30,
	planets = {},
}

-- The cover: a crystal behind slabs of ice.

local R, H = Maps.byId.Ice.radius, Plan.COVER_HEIGHT

local function base(shape: Shape.Shape)
	shape:lathe(CFrame.identity, P(R + 2.4, 0, R + 1.9, 0.7, R + 0.6, 1.3, 0, 1.3), 12, {
		color = PALE,
		bands = { [2] = SNOW, [3] = BLUE },
		line = LINE,
	})
	-- Broken ice that stays: only as high as a foot.
	local random = Random.new(3)
	for i = 1, 6 do
		local a = math.rad(60 * i + 14)
		Kit.prism(
			shape,
			CFrame.new(math.sin(a) * R * 1.06, 0.6, math.cos(a) * R * 1.06),
			Kit.outline(random, 5, 1.5, 0.5),
			{
				{ y = 0, share = 1 },
				{ y = random:NextNumber(1.2, 2.2), share = 0, x = random:NextNumber(-0.5, 0.5) },
			},
			{ color = ICE, line = 0.1 }
		)
	end
	local hole = {}
	for i = 0, 5 do
		local a = math.rad(60 * i + 30)
		hole[i + 1] = v3(math.sin(a) * 3.2, 1.42, math.cos(a) * 3.2)
	end
	Kit.face(shape, hole, UP, nil, true)
end

local function core(shape: Shape.Shape)
	-- The crystal glows; three smaller ones around it do not.
	shape:lathe(CFrame.identity, P(R * 0.34, 1, R * 0.5, 9, R * 0.44, H - 8, 0, H - 0.6), 6, { glow = true })
	local random = Random.new(12)
	for i = 0, 5 do
		local a = math.rad(60 * i + 30)
		local out = v3(math.sin(a), 0, math.cos(a))
		local long = if i % 2 == 0 then H * 0.86 else H * 0.62
		local frame = Shape.along(out * R * 0.52 + v3(0, 0.8, 0), UP + out * 0.06)
		Kit.prism(shape, frame, Kit.outline(random, 5, 1.7, 0.3), {
			{ y = 0, share = 1 },
			{ y = long * 0.8, share = 0.8 },
			{ y = long, share = 0 },
		}, { color = if i % 2 == 0 then PALE else ICE, line = 0.1 })
	end
end

local function plate(second: boolean): (Shape.Shape) -> ()
	return function(shape)
		local high = if second then H - 4.4 else H - 1.2
		local z = -R * 0.8
		-- A thick slab with an edge down its front and snow on its head.
		local foot = {
			v2(-4.1, z + 1),
			v2(-3.4, z - 0.5),
			v2(if second then 0.9 else -0.7, z - 1.5),
			v2(3.5, z - 0.4),
			v2(4.1, z + 1),
		}
		Kit.prism(shape, CFrame.identity, foot, {
			{ y = 0.9, share = 1 },
			{ y = high * 0.5, share = 1.02, z = -0.2 },
			{ y = high - 2.4, share = 0.86, x = if second then 0.4 else -0.4 },
			{ y = high, share = 0.42, x = if second then 1 else -1, z = 0.4 },
		}, {
			color = if second then BLUE else ICE,
			bands = { [1] = if second then BLUE else ICE, [2] = if second then ICE else PALE, [3] = SNOW, [4] = SNOW },
			line = LINE,
		})
		-- Veins of light in it.
		local x = if second then 2 else -2.2
		Kit.line(shape, v3(x, 5, z - 1.3), v3(x * 0.8, 12, z - 1.42), 0.32, IN)
		Kit.line(shape, v3(x * 0.8, 12, z - 1.42), v3(x * 1.1, 17, z - 1.3), 0.32, IN)
	end
end

local around = Kit.sides()
local corners = {}
for i = 0, 7 do
	table.insert(corners, (i + 0.5) * 45)
end
local quarters, first, second = { 0, 90, 180, 270 }, { 0, 90, 180, 270 }, { 45, 135, 225, 315 }

return {
	items = {
		{
			folder = "Floor",
			name = "Slabs",
			draw = function(shape)
				slabs(shape, false)
			end,
			angles = quarters,
		},
		{
			folder = "Floor",
			name = "Cracks",
			draw = function(shape)
				slabs(shape, true)
			end,
			angles = quarters,
			light = rgb(76, 164, 204),
		},
		{ folder = "Floor", name = "Emblem", draw = emblem, angles = { 90 } },
		{ folder = "Floor", name = "Flake", draw = flake, angles = { 90 }, light = CYAN },
		{ folder = "Wall", name = "Side", draw = side, angles = around, shadow = true },
		{ folder = "Wall", name = "SideLight", draw = Rail.light, angles = around, team = true },
		{ folder = "Land", name = "Crystals", draw = crystals, angles = corners },
		{ folder = "Land", name = "CrystalLight", draw = crystalLight, angles = corners, team = true },
		{ folder = "Land", name = "LandA", draw = land(3), angles = first },
		{ folder = "Land", name = "LandB", draw = land(14), angles = second },
		{ folder = "Land", name = "LandALight", draw = landLight(3), angles = first, light = rgb(255, 214, 150) },
	} :: { Kit.Item },
	sky = sky,
	cover = { light = CYAN, base = base, core = core, plate = plate } :: Cover.Design,
}
