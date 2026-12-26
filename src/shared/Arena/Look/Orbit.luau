--!strict
-- The orbit: a platform of a space station, high above a blue planet. White plates, shields of energy instead of walls, solar panels
-- behind them, asteroids and a ring station far out.

local Look = script.Parent
local Cover = require(Look.Cover)
local Kit = require(Look.Kit)
local Sky = require(Look.Sky)
local Slabs = require(Look.Slabs)
local Shape = require(Look.Parent.Parent.Mech.Shape)
local Maps = require(Look.Parent.Maps)
local Plan = require(Look.Parent.Plan)

local rgb, v2, v3, P = Color3.fromRGB, Vector2.new, Vector3.new, Shape.P
local IN, UP = Vector3.new(0, 0, -1), Vector3.yAxis
local LINE = 0.14

local WHITE, SHELL, GREY, DARK = rgb(206, 212, 224), rgb(170, 178, 196), rgb(112, 120, 142), rgb(54, 60, 82)
local CELL = rgb(30, 50, 112)
local BLUE = rgb(92, 168, 255)

-- The floor: hexagons, a round window in the middle.

local WINDOW = 21
local HEX = 13
local GAP, BEVEL, DEEP = 0.24, 0.3, -0.25
local LIMIT = Plan.RADIUS + 1.5
local TONES = { rgb(98, 104, 122), rgb(106, 112, 131), rgb(90, 96, 114) }

local function circle(count: number, radius: number, y: number): { Vector3 }
	local points = {}
	for i = 0, count do
		local a = 2 * math.pi * i / count
		points[i + 1] = v3(math.sin(a) * radius, y, math.cos(a) * radius)
	end
	return points
end

local function hexagons(): { { x: number, z: number } }
	local result = {}
	for q = -12, 12 do
		for r = -12, 12 do
			local x, z = HEX * math.sqrt(3) * (q + r / 2), HEX * 1.5 * r
			local out = math.sqrt(x * x + z * z)
			if out < Plan.WALL + 6 and out > 14 then
				table.insert(result, { x = x, z = z })
			end
		end
	end
	return result
end

local function deck(shape: Shape.Shape)
	Kit.ribbon(shape, circle(48, Plan.WALL + 9, DEEP), circle(48, WINDOW - 1, DEEP), UP, rgb(30, 34, 52))
	for _, hex in hexagons() do
		local function ring(radius: number, y: number): { Vector3 }
			local points = {}
			for i = 0, 5 do
				local a = math.rad(60 * i)
				points[i + 1] = v3(hex.x + math.sin(a) * radius, y, hex.z + math.cos(a) * radius)
			end
			return points
		end
		local top, foot = ring(HEX - (GAP + BEVEL) * 1.155, 0), ring(HEX - GAP * 1.155, DEEP)
		-- The same colour for the hexagon on the other side of the middle.
		local tone = TONES[math.floor(math.abs(hex.x * 0.37 + hex.z * 0.61) + 0.5) % #TONES + 1]
		Kit.face(shape, top, UP, tone)
		for i = 1, 6 do
			local j = i % 6 + 1
			Kit.face(shape, { top[i], top[j], foot[j], foot[i] }, UP, SHELL)
		end
	end
	-- The frame of the window, and the dark behind its glass.
	Slabs.disc(shape, 36, {
		{ radius = WINDOW + 3, color = GREY },
		{ radius = WINDOW + 1.6, color = WHITE },
		{ radius = WINDOW - 0.4, color = DARK },
		{ radius = WINDOW - 1.6, color = rgb(14, 24, 54) },
	}, 0.07)
	-- As far as a robot can go.
	Kit.ribbon(shape, circle(72, LIMIT + 1.1, 0.02), circle(72, LIMIT - 1.1, 0.02), UP, DARK)
end

local function deckLight(shape: Shape.Shape)
	Kit.ribbon(shape, circle(72, LIMIT + 0.4, 0.04), circle(72, LIMIT - 0.4, 0.04), UP, nil, true)
	Kit.ribbon(shape, circle(36, WINDOW - 0.6, 0.14), circle(36, WINDOW - 1.3, 0.14), UP, nil, true)
	-- Lines like those of a globe on the glass.
	for i = 0, 3 do
		local a = math.rad(45 * i)
		local way = v3(math.sin(a), 0, math.cos(a)) * (WINDOW - 1.6)
		Kit.line(shape, way + UP * 0.12, UP * 0.12 - way, 0.16, UP)
	end
	for _, radius in { 6.5, 13 } do
		Kit.ribbon(shape, circle(30, radius + 0.1, 0.12), circle(30, radius - 0.1, 0.12), UP, nil, true)
	end
end

-- The wall: two rails, a slim post at each end, and a shield between them.

local FACE = Plan.WALL

local function side(shape: Shape.Shape)
	Kit.arc(shape, {
		{ y = -0.3, from = FACE - 0.2, to = FACE + 5 },
		{ y = 2, from = FACE - 0.2, to = FACE + 5 },
		{ y = 3.2, from = FACE + 0.9, to = FACE + 4.4 },
	}, { color = SHELL, line = LINE, bands = { [2] = WHITE, [3] = GREY } })
	Kit.arc(shape, {
		{ y = 14.2, from = FACE + 0.8, to = FACE + 3 },
		{ y = 14.8, from = FACE + 0.4, to = FACE + 3.4 },
		{ y = 15.6, from = FACE + 0.4, to = FACE + 3.4 },
	}, { color = SHELL, line = LINE, bands = { [3] = WHITE } })
	for _, way in { -1, 1 } do
		local x = way * FACE * Kit.SLOPE
		-- Half of a post, up to the cut between two sides.
		Kit.prism(shape, CFrame.identity, {
			v2(x, FACE - 0.6),
			v2(x - way * 1.3, FACE - 0.2),
			v2(x - way * 1.9, FACE + 1.6),
			v2(x - way * 1.3, FACE + 4),
			v2(x + way * 0.5, FACE + 4),
		}, {
			{ y = 0, share = 1 },
			{ y = 15.4, share = 0.9 },
			{ y = 19, share = 0.55, z = 1 },
			{ y = 24, share = 0, z = 2 },
		}, { color = WHITE, bands = { [2] = SHELL, [3] = GREY }, line = LINE })
	end
end

local function sideLight(shape: Shape.Shape)
	local z = FACE - 0.26
	local x = z * Kit.SLOPE - 2.6
	Kit.line(shape, v3(-x, 1.1, z), v3(x, 1.1, z), 0.6, IN)
	Kit.line(shape, v3(-x, 15.2, FACE + 0.34), v3(x, 15.2, FACE + 0.34), 0.5, IN)
	for _, way in { -1, 1 } do
		local at = way * (FACE * Kit.SLOPE - 0.75)
		Kit.line(shape, v3(at, 3.6, FACE - 0.52), v3(at, 13.6, FACE - 0.36), 0.42, IN)
	end
end

-- The shield: thin lines, and a haze of the same colour that is another item because it is nearly clear.
local function shieldLines(shape: Shape.Shape)
	local z = FACE + 1.7
	for i = -2, 2 do
		Kit.line(shape, v3(i * 6.2 - 1.5, 3.2, z), v3(i * 6.2 + 1.5, 14.2, z), 0.14, IN)
		Kit.line(shape, v3(i * 6.2 + 1.5, 3.2, z), v3(i * 6.2 - 1.5, 14.2, z), 0.14, IN)
	end
end

local function shield(shape: Shape.Shape)
	local z = FACE + 1.8
	local x = z * Kit.SLOPE - 1.6
	Kit.face(shape, { v3(-x, 3.2, z), v3(x, 3.2, z), v3(x, 14.2, z), v3(-x, 14.2, z) }, IN, nil, true)
end

-- Behind them: masts with solar panels.

local function mast(shape: Shape.Shape)
	Kit.peg(shape, CFrame.new(0, -4, 224), v2(9, 9), v2(5, 5), 58, SHELL, WHITE)
	Kit.peg(shape, CFrame.new(0, 54, 224), v2(3.4, 3.4), v2(1.2, 1.2), 74, GREY)
	shape:lathe(CFrame.new(0, 54, 224), P(0, -3, 6.6, -3, 7.4, 0, 6.6, 3, 0, 3), 10, { color = WHITE, line = 0 })
	for _, way in { -1, 1 } do
		for i = 0, 1 do
			local frame = CFrame.new(way * 31, 70 + i * 34, 224) * CFrame.Angles(math.rad(-14), 0, 0)
			Kit.block(shape, frame, v3(48, 25, 1), { color = GREY, line = 0 })
			for c = -2, 2 do
				Kit.face(shape, {
					frame * v3(c * 9.4 - 4.4, -11.6, -0.6),
					frame * v3(c * 9.4 + 4.4, -11.6, -0.6),
					frame * v3(c * 9.4 + 4.4, 11.6, -0.6),
					frame * v3(c * 9.4 - 4.4, 11.6, -0.6),
				}, IN, if (c + i) % 2 == 0 then CELL else CELL:Lerp(BLUE, 0.14))
			end
			Kit.block(shape, CFrame.new(way * 4, 70 + i * 34, 224), v3(8, 1.8, 1.8), { color = SHELL, line = 0 })
		end
	end
end

-- What the big screens stand on: there are no stands behind them here.
local function pylons(shape: Shape.Shape)
	for _, way in { -1, 1 } do
		Kit.peg(shape, CFrame.new(way * 24.6, -4, 226.5), v2(15, 15), v2(9, 10), 27, GREY, WHITE)
		Kit.block(shape, CFrame.new(way * 24.6, 9, 184), v3(3, 3, 80), { color = GREY, line = 0 })
	end
end

local function mastLight(shape: Shape.Shape)
	Kit.line(shape, v3(0, 8, 219), v3(0, 48, 221), 1, IN)
	for _, way in { -1, 1 } do
		for i = 0, 1 do
			Kit.line(shape, v3(way * 9, 56 + i * 34, 219.6), v3(way * 53, 56 + i * 34, 219.6), 0.8, IN)
		end
	end
	shape:lathe(CFrame.new(0, 129, 224), P(0, -1.6, 1.6, 0, 0, 1.6), 6, { glow = true })
end

-- Far out.

local SECTOR = 45
local ROCKS = { rgb(74, 72, 86), rgb(60, 60, 76), rgb(88, 84, 94) }

local function space(seed: number): (Shape.Shape) -> ()
	return function(shape)
		local random = Random.new(seed)
		-- Nothing below: a dark plane hides the ground of the place.
		local outer, inner = {}, {}
		for i = 0, 3 do
			local a = math.rad((i / 3 - 0.5) * SECTOR)
			table.insert(outer, v3(math.sin(a) * 1010, 1, math.cos(a) * 1010))
			table.insert(inner, v3(math.sin(a) * 139, 1, math.cos(a) * 139))
		end
		Kit.ribbon(shape, outer, inner, UP, rgb(5, 7, 16))
		for i = 1, 7 do
			local a = math.rad(random:NextNumber(-22, 22))
			local far = 330 + i * 68
			local at = CFrame.Angles(0, a, 0) * CFrame.new(0, random:NextNumber(40, 90 + far * 0.32), far)
			local size = random:NextNumber(5, 9 + far * 0.03)
			local turn = CFrame.Angles(random:NextNumber(0, 6), random:NextNumber(0, 6), random:NextNumber(0, 6))
			local long = size * random:NextNumber(0.9, 1.5)
			Kit.prism(shape, at * turn, Kit.outline(random, 7, size, 0.5), {
				{ y = -long, share = 0, x = size * 0.2 },
				{ y = -long * 0.6, share = 0.7 },
				{ y = 0, share = 1 },
				{ y = long * 0.55, share = 0.74, x = size * 0.12 },
				{ y = long, share = 0 },
			}, { color = ROCKS[random:NextInteger(1, #ROCKS)], line = 0 })
		end
	end
end

-- A station that turns around a hub: a ring with spokes, tilted.
local STATION = CFrame.new(0, 235, 680) * CFrame.Angles(math.rad(62), 0, math.rad(20))
local function station(shape: Shape.Shape)
	shape:lathe(STATION, P(128, -10, 146, -10, 152, 0, 146, 10, 128, 10), 40, {
		color = SHELL,
		hollow = true,
		line = 0,
		bands = { [1] = GREY, [2] = WHITE, [3] = SHELL, [4] = GREY, [5] = DARK },
	})
	shape:lathe(
		STATION,
		P(0, -46, 14, -40, 26, -14, 26, 14, 14, 40, 0, 46),
		12,
		{ color = WHITE, line = 0, bands = { [3] = GREY } }
	)
	for i = 0, 3 do
		Kit.block(shape, STATION * CFrame.Angles(0, math.rad(45 * i), 0), v3(262, 7, 7), { color = GREY, line = 0 })
	end
end

local function stationLight(shape: Shape.Shape)
	shape:lathe(STATION, P(151, -2.2, 153.2, -2.2, 153.2, 2.2, 151, 2.2), 40, { glow = true, hollow = true })
	shape:lathe(STATION, P(26, -3, 27.4, -3, 27.4, 3, 26, 3), 12, { glow = true, hollow = true })
end

-- The sky: black, a pale band of stars, and the planet.

local BAND = v3(0.34, 0.72, 0.6).Unit
local OCEAN, SHALLOW, LANDS, CLOUD = rgb(18, 58, 138), rgb(34, 104, 176), rgb(64, 104, 84), rgb(196, 214, 236)
local AIR, NIGHT = rgb(120, 192, 255), rgb(5, 8, 22)

local function planet(x: number, y: number, height: number): Color3
	-- A point on the ball, so that everything gets narrower to its edge.
	local p = v3(x, y, height) * 2.1
	local shape = math.noise(p.X + 3.1, p.Y, p.Z) + 0.5 * math.noise(p.X * 2.2, p.Y * 2.2 + 9, p.Z * 2.2)
	local color = if shape > 0.16 then LANDS elseif shape > 0.06 then SHALLOW else OCEAN
	local cloud = math.noise(p.X * 1.4 + 20, p.Y * 3.4, p.Z * 1.4) + 0.6 * math.noise(p.X * 3.2, p.Y * 6 + 4, p.Z * 3.2)
	color = color:Lerp(CLOUD, math.clamp(cloud * 2.2 - 0.1, 0, 0.8))
	-- The air at its edge, and the night on the right.
	color = color:Lerp(AIR, (1 - height) ^ 3 * 0.8)
	-- Neon makes everything stronger.
	local tone = 0.3 * color.R + 0.5 * color.G + 0.2 * color.B
	color = color:Lerp(Color3.new(tone, tone, tone), 0.3):Lerp(Color3.new(), 0.24)
	return color:Lerp(NIGHT, math.clamp(0.42 + x * 1.25 - y * 0.35, 0, 0.93))
end

local function moon(x: number, y: number, height: number): Color3
	local p = v3(x, y, height) * 3
	local tone = 0.72 + 0.3 * math.noise(p.X, p.Y + 5, p.Z)
	local color = Color3.new(0.66 * tone, 0.64 * tone, 0.68 * tone)
	return color:Lerp(NIGHT, math.clamp(0.3 + x * 1.2 - y * 0.5, 0, 0.94))
end

local sky: Sky.Design = {
	around = 60,
	rows = Sky.rows(-4, 72, 4, 80),
	color = function(angle, elevation)
		local a, e = math.rad(angle), math.rad(elevation)
		local way = v3(math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e))
		local near = math.max(1 - math.abs(way:Dot(BAND)) / 0.34, 0)
		local wisp = 0.55 + 0.9 * math.noise(way.X * 4, way.Y * 4, way.Z * 4)
		local color = rgb(6, 8, 20):Lerp(rgb(12, 16, 38), math.clamp(1 - elevation / 40, 0, 1))
		return color:Lerp(rgb(72, 58, 118), math.clamp(near * near * wisp, 0, 0.6))
	end,
	stars = 420,
	lowest = 1,
	planets = {
		{ angle = 28, elevation = 9, size = 330, far = 930, rows = 14, sides = 80, color = planet },
		{ angle = 214, elevation = 27, size = 74, far = 940, rows = 7, sides = 32, color = moon },
	},
}

-- The cover: a white tank with a blue core.

local R, H = Maps.byId.Orbit.radius, Plan.COVER_HEIGHT

local function base(shape: Shape.Shape)
	shape:lathe(CFrame.identity, P(R + 2, 0, R + 2, 0.5, R + 1.1, 1.1, 0, 1.1), 18, {
		color = SHELL,
		bands = { [2] = WHITE, [3] = DARK },
		line = LINE,
	})
	Kit.ribbon(shape, circle(18, 4.4, 1.2), circle(18, 2.8, 1.2), UP, nil, true)
end

local function core(shape: Shape.Shape)
	shape:lathe(
		CFrame.identity,
		P(0, 1, R * 0.8, 1, R * 0.8, 3, R * 0.56, 4.2, 0, 4.2),
		12,
		{ color = GREY, line = LINE }
	)
	shape:lathe(
		CFrame.identity,
		P(0, H - 5, R * 0.56, H - 5, R * 0.84, H - 3.6, R * 1.02, H - 2.4, R * 0.96, H - 1.2, R * 0.5, H, 0, H),
		12,
		{ color = WHITE, bands = { [2] = GREY, [3] = SHELL, [6] = SHELL }, line = LINE }
	)
	shape:lathe(CFrame.identity, P(R * 0.46, 4, R * 0.46, H - 5), 10, { glow = true })
	for _, y in { H * 0.34, H * 0.62 } do
		shape:lathe(
			CFrame.identity,
			P(R * 0.44, y - 0.6, R * 0.66, y - 0.6, R * 0.66, y + 0.6, R * 0.44, y + 0.6),
			12,
			{
				color = SHELL,
				hollow = true,
				line = 0.1,
			}
		)
	end
end

local function plate(second: boolean): (Shape.Shape) -> ()
	return function(shape)
		-- Bent plates: together they are a round tank.
		shape:shell(CFrame.identity, -28.6, 28.6, 4, {
			{ y = 1.3, r = R * 0.9 },
			{ y = 2.4, r = R },
			{ y = H - 5.2, r = R },
			{ y = H - 3.8, r = R * 0.9 },
		}, 0.9, { color = if second then SHELL else WHITE, bands = { [1] = GREY, [3] = GREY }, line = LINE })
		local z = -R - 0.06
		if second then
			-- Stripes of a warning on every second one.
			for i = 0, 2 do
				Kit.face(shape, {
					v3(-1.9, 7 + i * 2.6, z - 0.06),
					v3(1.9, 8.6 + i * 2.6, z - 0.06),
					v3(1.9, 10 + i * 2.6, z - 0.06),
					v3(-1.9, 8.4 + i * 2.6, z - 0.06),
				}, IN, rgb(232, 170, 62))
			end
		else
			Kit.line(shape, v3(-1.9, 18.4, z), v3(1.9, 18.4, z), 0.7, IN)
			Kit.line(shape, v3(-1.9, 8, z), v3(1.9, 8, z), 0.7, IN)
			Kit.line(shape, v3(0, 9.4, z), v3(0, 17, z), 0.7, IN)
		end
	end
end

local around = Kit.sides()
local corners = {}
for i = 0, 7 do
	table.insert(corners, (i + 0.5) * 45)
end
local first, second = { 0, 90, 180, 270 }, { 45, 135, 225, 315 }

return {
	items = {
		{ folder = "Floor", name = "Deck", draw = deck, angles = { 90 } },
		{ folder = "Floor", name = "DeckLight", draw = deckLight, angles = { 90 }, light = rgb(70, 128, 214) },
		{ folder = "Wall", name = "Side", draw = side, angles = around, shadow = true },
		{ folder = "Wall", name = "SideLight", draw = sideLight, angles = around, team = true },
		{ folder = "Wall", name = "Lines", draw = shieldLines, angles = around, team = true, transparency = 0.45 },
		{ folder = "Wall", name = "Shield", draw = shield, angles = around, team = true, transparency = 0.84 },
		{ folder = "Land", name = "Mast", draw = mast, angles = corners },
		{ folder = "Land", name = "MastLight", draw = mastLight, angles = corners, team = true },
		{ folder = "Land", name = "Pylons", draw = pylons, angles = { 45, 135, 225, 315 } },
		{ folder = "Land", name = "SpaceA", draw = space(2), angles = first },
		{ folder = "Land", name = "SpaceB", draw = space(16), angles = second },
		{ folder = "Land", name = "Station", draw = station, angles = { 200 } },
		{ folder = "Land", name = "StationLight", draw = stationLight, angles = { 200 }, light = BLUE },
	} :: { Kit.Item },
	sky = sky,
	cover = { light = BLUE, base = base, core = core, plate = plate } :: Cover.Design,
}
