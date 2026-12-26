--!strict
-- What stands behind the last row in the city: eight bent towers with lamps, and a truss that joins them high above the fight.

local Look = script.Parent.Parent
local Kit = require(Look.Kit)
local Shape = require(Look.Parent.Parent.Mech.Shape)

local P, v2, v3 = Shape.P, Vector2.new, Vector3.new
local IN = Vector3.new(0, 0, -1)

local COUNT = 8
local BETWEEN = 360 / COUNT
-- Where the head of a tower is: radius and height. It leans in over the last rows.
local HEAD, HIGH = 198, 106

local towers, spans = {}, {}
for i = 0, COUNT - 1 do
	table.insert(towers, (i + 0.5) * BETWEEN)
	table.insert(spans, i * BETWEEN)
end

local PATH = { v3(0, 24, 215), v3(0, 62, 220), v3(0, 90, 215), v3(0, HIGH, HEAD) }
local SIZES = { v2(4.6, 5.6), v2(3.6, 4.6), v2(3.2, 4.2), v2(2.4, 3) }
-- The lamps look at the ground a little before the middle.
local LAMPS = CFrame.lookAt(v3(0, HIGH - 5, HEAD - 4), v3(0, 0, 40))

local function tower(shape: Shape.Shape)
	shape:tube(CFrame.identity, PATH, SIZES, IN, {
		color = Kit.STEEL,
		line = 0,
		sides = { [1] = Kit.PLATE, [7] = Kit.PLATE, [3] = Kit.DARK, [4] = Kit.DARK, [5] = Kit.DARK },
	}, P(0, 1, 0.75, 0.35, 1, -0.6, 0.5, -1, -0.5, -1, -1, -0.6, -0.75, 0.35))
	-- The rig of lamps, with wings.
	shape:plate(LAMPS, P(-15, 4.6, 15, 4.6, 18, 1, 15, -4.6, -15, -4.6, -18, 1), 2.4, {
		color = Kit.DARK,
		edge = Kit.PLATE,
		bevel = 0.5,
		line = 0,
	})
end

local function lamps(shape: Shape.Shape)
	local toward = LAMPS.LookVector
	for x = -2, 2 do
		for y = 0, 1 do
			local c = v2(x * 5.8, (y - 0.5) * 3.9)
			Kit.face(shape, {
				LAMPS * v3(c.X - 2.4, c.Y - 1.45, -1.3),
				LAMPS * v3(c.X + 2.4, c.Y - 1.45, -1.3),
				LAMPS * v3(c.X + 2.4, c.Y + 1.45, -1.3),
				LAMPS * v3(c.X - 2.4, c.Y + 1.45, -1.3),
			}, toward, nil, true)
		end
	end
end

local function towerLight(shape: Shape.Shape)
	-- Along both front edges of the shaft.
	for i = 1, #PATH - 1 do
		local a, b = PATH[i], PATH[i + 1]
		local sa, sb = SIZES[i], SIZES[i + 1]
		local toward = (b - a):Cross(Vector3.xAxis)
		if toward.Z > 0 then
			toward = -toward
		end
		for _, way in { -1, 1 } do
			local out = toward.Unit
			Kit.line(
				shape,
				a + v3(way * sa.X * 0.5, 0, 0) + out * (sa.Y * 0.66 + 0.25),
				b + v3(way * sb.X * 0.5, 0, 0) + out * (sb.Y * 0.66 + 0.25),
				0.7,
				toward.Unit + v3(way * 0.6, 0, 0)
			)
		end
	end
end

-- From one head to the next.
local MIDDLE = HEAD * math.cos(math.rad(BETWEEN / 2))
local LONG = HEAD * math.sin(math.rad(BETWEEN / 2))
local LOW, TALL = HIGH - 0.5, 8

local function truss(shape: Shape.Shape)
	local steel = { color = Kit.PLATE, line = 0 }
	Kit.block(shape, CFrame.new(0, LOW, MIDDLE), v3(2 * LONG, 1.5, 1.8), steel)
	Kit.block(shape, CFrame.new(0, LOW + TALL, MIDDLE + 1), v3(2 * LONG, 1.5, 1.8), steel)
	local bays = 10
	for i = 0, bays - 1 do
		local wide = 2 * LONG / bays
		local x = -LONG + (i + 0.5) * wide
		local long = math.sqrt(wide * wide + TALL * TALL)
		local lean = math.atan2(TALL, wide) * (if i % 2 == 0 then 1 else -1)
		Kit.block(
			shape,
			CFrame.new(x, LOW + TALL / 2, MIDDLE + 0.5) * CFrame.Angles(0, 0, lean),
			v3(long - 1, 0.9, 1),
			{ color = Kit.PLATE, line = 0 }
		)
	end
end

local function trussLight(shape: Shape.Shape)
	Kit.line(shape, v3(-LONG + 8, LOW, MIDDLE - 1), v3(LONG - 8, LOW, MIDDLE - 1), 0.55, IN)
end

return {
	{ folder = "Towers", name = "Tower", draw = tower, angles = towers },
	{ folder = "Towers", name = "TowerLight", draw = towerLight, angles = towers, team = true },
	{ folder = "Towers", name = "Lamps", draw = lamps, angles = towers, light = Color3.fromRGB(226, 236, 255) },
	{ folder = "Towers", name = "Truss", draw = truss, angles = spans },
	{ folder = "Towers", name = "TrussLight", draw = trussLight, angles = spans, team = true },
} :: { Kit.Item }
