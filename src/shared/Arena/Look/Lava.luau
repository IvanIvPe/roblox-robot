--!strict
-- The lava: a stadium in the crater of a volcano. Black rock with glowing cracks, walls of basalt columns, horns of rock behind the
-- last row and burning mountains around.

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

local ASH, STONE, ROCK, COAL = rgb(118, 104, 102), rgb(86, 74, 76), rgb(64, 54, 58), rgb(34, 28, 32)
local FIRE, EMBER = rgb(255, 118, 34), rgb(214, 74, 22)

-- The cracks in the floor glow less than all other fire: they are everywhere, and the danger rings of the robots must stand out.
local CRACK = rgb(196, 92, 26)

-- The floor.

local EMBLEM = 22
local slabs = Slabs.draw({
	seed = 8,
	from = EMBLEM,
	tones = { rgb(66, 58, 62), rgb(74, 65, 68), rgb(58, 51, 56), rgb(70, 60, 62) },
	edge = rgb(104, 90, 90),
	under = rgb(30, 18, 18),
	gap = 0.42,
	bevel = 0.5,
	rough = 3.4,
	hot = 0.34,
})

local function emblem(shape: Shape.Shape)
	Slabs.disc(shape, 24, {
		{ radius = EMBLEM + 1.4, color = COAL },
		{ radius = EMBLEM - 0.6, color = STONE },
		{ radius = EMBLEM - 2.4, color = rgb(50, 43, 48) },
	}, 0)
end

-- A crown of flames around the middle.
local function flames(shape: Shape.Shape)
	for i = 0, 11 do
		local turn = CFrame.Angles(0, math.rad(30 * i), 0)
		local long = if i % 2 == 0 then 6.4 else 3.8
		for _, way in { -1, 1 } do
			Kit.face(shape, {
				turn * v3(0, 0.08, 10.4 + long * 0.42),
				turn * v3(way * 1.9, 0.08, 10),
				turn * v3(way * 1.3, 0.08, 10 + long * 0.5),
				turn * v3(0, 0.08, 10.4 + long),
			}, UP, nil, true)
		end
	end
	local outer, inner = {}, {}
	for i = 0, 24 do
		local a = math.rad(15 * i)
		outer[i + 1] = v3(math.sin(a) * 8.6, 0.08, math.cos(a) * 8.6)
		inner[i + 1] = v3(math.sin(a) * 7.7, 0.08, math.cos(a) * 7.7)
	end
	Kit.ribbon(shape, outer, inner, UP, nil, true)
end

-- The wall: columns of basalt, held by a steel band with the light of the robot.

local COLUMNS = { 15.8, 13.4, 11.6, 14.2, 12.2, 13.8, 11.8, 15.6 }
local FACE = Plan.WALL
local BAND = 9.4

local function side(shape: Shape.Shape)
	local random = Random.new(6)
	Kit.arc(shape, {
		{ y = 0, from = FACE + 4.4, to = FACE + 7 },
		{ y = 11, from = FACE + 4.4, to = FACE + 7 },
	}, { color = COAL, line = 0 })
	local wide = 2 * FACE * Kit.SLOPE / #COLUMNS
	for i, high in COLUMNS do
		local x = (i - 0.5) * wide - FACE * Kit.SLOPE
		local z = FACE + 3 + random:NextNumber(-0.2, 0.7)
		local w = wide / 2 + 0.12
		local foot = {
			v2(x - w * 0.52, z - 2.6),
			v2(x + w * 0.52, z - 2.6),
			v2(x + w, z - 0.4),
			v2(x + w * 0.52, z + 2),
			v2(x - w * 0.52, z + 2),
			v2(x - w, z - 0.4),
		}
		local tone = if i % 3 == 0 then STONE else ROCK
		Kit.prism(shape, CFrame.identity, foot, {
			{ y = 0, share = 1 },
			{ y = high - 0.5, share = 1 },
			{ y = high, share = 0.84 },
		}, {
			color = tone,
			bands = { [2] = ASH, [3] = STONE },
			sides = { [2] = COAL, [6] = COAL },
			line = LINE,
		})
	end
	Kit.arc(shape, {
		{ y = BAND - 1.5, from = FACE + 0.1, to = FACE + 3 },
		{ y = BAND - 1, from = FACE - 0.3, to = FACE + 3 },
		{ y = BAND + 1, from = FACE - 0.3, to = FACE + 3 },
		{ y = BAND + 1.5, from = FACE + 0.1, to = FACE + 3 },
	}, { color = Kit.STEEL, line = LINE, bands = { [1] = Kit.PLATE, [3] = Kit.PALE } })
end

local function sideLight(shape: Shape.Shape)
	local z = FACE - 0.36
	Kit.line(shape, v3(-z * Kit.SLOPE + 0.6, BAND, z), v3(z * Kit.SLOPE - 0.6, BAND, z), 0.9, IN)
	-- Lamps on the high columns at the ends.
	for _, way in { -1, 1 } do
		local x = way * (FACE * Kit.SLOPE - 2.2)
		Kit.line(shape, v3(x, 11.8, FACE + 0.3), v3(x, 14.8, FACE + 0.3), 1.3, IN)
	end
end

-- Lava behind the feet of the columns.
local function sideLava(shape: Shape.Shape)
	local wide = 2 * FACE * Kit.SLOPE / #COLUMNS
	for i = 1, #COLUMNS - 1, 2 do
		local x = i * wide - FACE * Kit.SLOPE
		Kit.face(shape, {
			v3(x - 0.75, 0.2, FACE + 1.6),
			v3(x + 0.75, 0.2, FACE + 1.6),
			v3(x + 0.3, 6.4, FACE + 1.9),
			v3(x - 0.3, 6.4, FACE + 1.9),
		}, IN, nil, true)
	end
end

-- Horns of rock behind the last row, bent over it.

local PATH = { v3(0, 0, 226), v3(0, 40, 236), v3(-2, 78, 230), v3(1, 106, 210), v3(3, 120, 192) }
local SIZES = { v2(13, 12), v2(10, 10), v2(7, 7.4), v2(3.8, 4.2), v2(0, 0) }

local function horn(shape: Shape.Shape)
	local section = P(0.1, 1, 0.8, 0.5, 1, -0.5, 0.2, -1, -0.8, -0.7, -1, 0.4)
	shape:tube(CFrame.identity, PATH, SIZES, IN, {
		color = ROCK,
		sides = { [1] = STONE, [6] = STONE, [2] = ROCK, [3] = COAL, [4] = COAL, [5] = COAL },
		line = 0,
	}, section)
	local random = Random.new(17)
	for i, s in { { -20, 222, 34, 8 }, { 19, 226, 46, 9 }, { -12, 214, 20, 5 }, { 12, 215, 17, 5 } } do
		Kit.prism(shape, CFrame.new(s[1], -1, s[2]), Kit.outline(random, 5, s[4], 0.4), {
			{ y = 0, share = 1 },
			{ y = s[3] * 0.6, share = 0.6, x = -s[1] * 0.1 },
			{ y = s[3], share = 0, x = -s[1] * 0.3, z = -3 },
		}, { color = if i % 2 == 0 then ROCK else STONE, sides = { [2] = COAL, [3] = COAL }, line = 0 })
	end
end

-- Cracks with lava up its front.
local function hornLight(shape: Shape.Shape)
	local points = { v3(1.2, 22, 219.6), v3(-1.8, 36, 224.6), v3(1.6, 50, 224.4), v3(-1, 64, 223), v3(0.8, 76, 221.6) }
	for i = 1, #points - 1 do
		Kit.line(shape, points[i], points[i + 1], 1.3 - i * 0.2, IN)
	end
end

local function hornTeam(shape: Shape.Shape)
	Kit.line(shape, v3(-9.4, 30, 222), v3(-6.4, 74, 223), 0.8, IN)
	Kit.line(shape, v3(9.4, 30, 222), v3(6.4, 74, 223), 0.8, IN)
end

-- The land around.

local SECTOR = 45
local LEVEL, NEAR, FAR = 1.6, 185, 1010
local HORIZON = rgb(112, 46, 38)

local function land(seed: number): (Shape.Shape) -> ()
	return function(shape)
		local random = Random.new(seed)
		local outer, inner = {}, {}
		for i = 0, 3 do
			local a = math.rad((i / 3 - 0.5) * SECTOR)
			table.insert(outer, v3(math.sin(a) * FAR, LEVEL, math.cos(a) * FAR))
			table.insert(inner, v3(math.sin(a) * NEAR, LEVEL, math.cos(a) * NEAR))
		end
		Kit.ribbon(shape, outer, inner, UP, rgb(34, 22, 24))
		for r, row in
			{
				{ radius = 380, count = 6, low = 34, high = 90, wide = 44 },
				{ radius = 540, count = 5, low = 70, high = 170, wide = 78 },
				{ radius = 800, count = 4, low = 120, high = 230, wide = 150 },
			}
		do
			for i = 1, row.count do
				local angle = ((i - 0.5) / row.count - 0.5) * SECTOR + random:NextNumber(-2, 2)
				local at = CFrame.Angles(0, math.rad(angle), 0)
					* CFrame.new(0, 0, row.radius + random:NextNumber(-30, 30))
				local high = row.low + (row.high - row.low) * random:NextNumber() ^ 1.4
				local wide = row.wide * random:NextNumber(0.8, 1.2)
				local x = random:NextNumber(-0.35, 0.35) * wide
				Kit.prism(shape, at, Kit.outline(random, 6, wide, 0.5), {
					{ y = 0, share = 1 },
					{ y = high * 0.5, share = random:NextNumber(0.4, 0.55), x = x * 0.4 },
					{ y = high, share = 0, x = x },
				}, {
					-- The air is clear for the engine, so the haze is painted: further away more like the horizon.
					color = rgb(50, 38, 42),
					bands = {
						[1] = rgb(48, 32, 34):Lerp(HORIZON, 0.24 * r - 0.1),
						[2] = rgb(66, 48, 50):Lerp(HORIZON, 0.24 * r - 0.1),
					},
					line = 0,
				})
			end
		end
	end
end

-- Lakes of lava between the rocks: seen from far as thin bright lines.
local function lakes(seed: number): (Shape.Shape) -> ()
	return function(shape)
		local random = Random.new(seed + 50)
		for i = 1, 5 do
			local a = math.rad(random:NextNumber(-20, 20))
			local at = CFrame.Angles(0, a, 0) * CFrame.new(0, LEVEL + 0.4, 250 + i * 62)
			local points = {}
			for k, p in Kit.outline(random, 8, 24 + i * 8, 0.5) do
				points[k] = at * v3(p.X * 1.5, 0, p.Y * 0.7)
			end
			Kit.face(shape, points, UP, nil, true)
		end
	end
end

-- A volcano with a burning crater, and lava that runs down to the fight.
local FAR_OFF, TALL = 700, 300
local function volcano(shape: Shape.Shape)
	local random = Random.new(31)
	Kit.prism(shape, CFrame.new(0, 0, FAR_OFF), Kit.outline(random, 14, 270, 0.16), {
		{ y = 0, share = 1 },
		{ y = TALL * 0.3, share = 0.62 },
		{ y = TALL * 0.68, share = 0.33 },
		{ y = TALL, share = 0.19 },
		{ y = TALL - 16, share = 0.13 },
	}, { color = rgb(52, 38, 42), bands = { [1] = rgb(42, 30, 34), [3] = rgb(70, 50, 50) }, line = 0 })
end

local function volcanoLight(shape: Shape.Shape)
	-- From the crater down, on the side one can see; each point is a height and how far to the side.
	for _, stream in
		{
			{ { TALL + 1, -14 }, { 246, -20 }, { 204, -10 }, { 150, -30 }, { 90, -44 } },
			{ { TALL + 1, 20 }, { 250, 26 }, { 204, 44 }, { 160, 50 } },
		}
	do
		local function at(entry: { number }): Vector3
			local y, x = entry[1], entry[2]
			-- The slope of the mountain at this height, a little in front of it.
			local share
			if y > TALL * 0.68 then
				share = 0.33 + (0.19 - 0.33) * (y - TALL * 0.68) / (TALL * 0.32)
			else
				share = 0.62 + (0.33 - 0.62) * (y - TALL * 0.3) / (TALL * 0.38)
			end
			return v3(x, y, FAR_OFF - 270 * share - 3)
		end
		for i = 1, #stream - 1 do
			Kit.line(shape, at(stream[i]), at(stream[i + 1]), 12 - i * 2, IN)
		end
	end
	local rim = {}
	for i = 0, 12 do
		local a = math.rad(30 * i)
		rim[i + 1] = v3(math.cos(a) * 40, TALL + 5 + 9 * math.abs(math.sin(a * 2.5)), FAR_OFF + math.sin(a) * 20)
	end
	for i = 1, 12 do
		Kit.face(
			shape,
			{ rim[i], rim[i + 1], rim[i + 1] * v3(1, 0, 1) + UP * (TALL - 10), rim[i] * v3(1, 0, 1) + UP * (TALL - 10) },
			IN,
			nil,
			true
		)
	end
end

-- The sky: the glow of the fire below, and smoke.

local COLORS = {
	{ -4, rgb(134, 86, 64) },
	{ 3, rgb(120, 74, 58) },
	{ 11, rgb(92, 56, 50) },
	{ 22, rgb(66, 44, 46) },
	{ 40, rgb(48, 34, 40) },
	{ 90, rgb(32, 25, 32) },
}
local SMOKE = rgb(38, 28, 34)

local sky: Sky.Design = {
	around = 72,
	rows = Sky.rows(-4, 60, 4, 68, 78),
	color = function(angle, elevation)
		local a, e = math.rad(angle), math.rad(elevation)
		local at = v3(math.sin(a) * math.cos(e), math.sin(e) * 2.6, math.cos(a) * math.cos(e)) * 2.4
		local cloud = math.noise(at.X, at.Y, at.Z) + 0.5 * math.noise(at.X * 2.3 + 7, at.Y * 2.3, at.Z * 2.3)
		local color = Sky.blend(COLORS, elevation)
		return color:Lerp(SMOKE, math.clamp(cloud * 1.7 + 0.12, 0, 0.85) * math.clamp((elevation + 1) / 14, 0, 1))
	end,
	stars = 0,
	planets = {},
}

-- The cover: a thick rock with fire inside.

local LIGHTER, BODY, SHADE = rgb(150, 132, 128), rgb(112, 97, 97), rgb(92, 79, 82)
local R, H = Maps.byId.Lava.radius, Plan.COVER_HEIGHT

local function base(shape: Shape.Shape)
	shape:lathe(CFrame.identity, P(R + 2.4, 0, R + 1.6, 0.8, R + 0.2, 1.4, 0, 1.4), 12, {
		color = BODY,
		bands = { [2] = LIGHTER, [3] = COAL },
		line = LINE,
	})
	local hole = {}
	for i = 0, 7 do
		local a = math.rad(45 * i)
		hole[i + 1] = v3(math.sin(a) * 4.6, 1.52, math.cos(a) * 4.6)
	end
	Kit.face(shape, hole, UP, nil, true)
end

local function core(shape: Shape.Shape)
	shape:lathe(
		CFrame.identity,
		P(R * 0.62, 1, R * 0.66, 8, R * 0.56, H * 0.6, R * 0.6, H - 5, 0, H - 4.4),
		9,
		{ glow = true }
	)
	-- The lid: a flat rock.
	shape:lathe(CFrame.identity, P(0, H - 4.2, R * 0.72, H - 4.2, R * 0.86, H - 2.8, R * 0.7, H - 0.6, 0, H), 9, {
		color = BODY,
		bands = { [3] = LIGHTER, [4] = BODY },
		line = LINE,
	})
	for i = 0, 5 do
		local a = math.rad(60 * i + 30)
		local at = v3(math.sin(a) * R * 0.64, 0, math.cos(a) * R * 0.64)
		Kit.peg(shape, CFrame.new(at) * CFrame.Angles(0, a, 0), v2(2.2, 1.4), v2(1.6, 1), H - 4, COAL)
	end
end

local function plate(second: boolean): (Shape.Shape) -> ()
	return function(shape)
		local z = -R * 0.76
		-- Two or three columns of basalt, grown together.
		local columns = if second
			then { { -2.9, 2.6, H - 3.2 }, { 2.2, 3.2, H - 6.4 } }
			else { { -3.2, 2.3, H - 7.4 }, { 0.6, 2.7, H - 1.6 }, { 4, 1.9, H - 9.6 } }
		for i, c in columns do
			local x, w, high = c[1], c[2], c[3]
			local out = if i % 2 == 0 then 0.7 else 0
			local foot = {
				v2(x - w * 0.55, z - 1.8 - out),
				v2(x + w * 0.55, z - 1.8 - out),
				v2(x + w, z - 0.3),
				v2(x + w * 0.8, z + 1),
				v2(x - w * 0.8, z + 1),
				v2(x - w, z - 0.3),
			}
			Kit.prism(shape, CFrame.identity, foot, {
				{ y = 1, share = 1 },
				{ y = high - 0.7, share = 0.97 },
				{ y = high, share = 0.8 },
			}, {
				color = if i % 2 == 0 then BODY else SHADE,
				bands = { [2] = LIGHTER, [3] = BODY },
				line = LINE,
			})
		end
		-- Fire in the joint between them.
		local x = if second then -0.4 else -1.6
		Kit.line(shape, v3(x, 2, z - 1.1), v3(x, H * (if second then 0.62 else 0.55), z - 1.1), 0.8, IN)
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
			light = CRACK,
		},
		{ folder = "Floor", name = "Emblem", draw = emblem, angles = { 90 } },
		{ folder = "Floor", name = "Flames", draw = flames, angles = { 90 }, light = CRACK },
		{ folder = "Wall", name = "Side", draw = side, angles = around, shadow = true },
		{ folder = "Wall", name = "SideLight", draw = sideLight, angles = around, team = true },
		{ folder = "Wall", name = "SideLava", draw = sideLava, angles = around, light = EMBER },
		{ folder = "Land", name = "Horn", draw = horn, angles = corners },
		{ folder = "Land", name = "HornLight", draw = hornLight, angles = corners, light = FIRE },
		{ folder = "Land", name = "HornTeam", draw = hornTeam, angles = corners, team = true },
		{ folder = "Land", name = "LandA", draw = land(5), angles = first },
		{ folder = "Land", name = "LandB", draw = land(12), angles = second },
		{ folder = "Land", name = "LakesA", draw = lakes(5), angles = first, light = EMBER },
		{ folder = "Land", name = "LakesB", draw = lakes(12), angles = second, light = EMBER },
		{ folder = "Land", name = "Volcano", draw = volcano, angles = { 90, 270 } },
		{ folder = "Land", name = "VolcanoLight", draw = volcanoLight, angles = { 90, 270 }, light = FIRE },
	} :: { Kit.Item },
	sky = sky,
	cover = { light = FIRE, base = base, core = core, plate = plate } :: Cover.Design,
}
