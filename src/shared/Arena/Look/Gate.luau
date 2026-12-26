--!strict
-- The gate of a robot: two leaning pylons, a door of two leaves and a beam above it, all in the lights of its robot.
-- All of it has only a front. A robot can stand with its back to the gate, and then the camera of its driver
-- hangs behind it: from there it looks right through.

local Kit = require(script.Parent.Kit)
local Shape = require(script.Parent.Parent.Parent.Mech.Shape)
local Plan = require(script.Parent.Parent.Plan)

local P, v2, v3 = Shape.P, Vector2.new, Vector3.new
local IN = Vector3.new(0, 0, -1)

-- The front of the door, half its width and its height.
local DOOR = Plan.WALL + 3.4
local WIDE, HIGH = 17, 35

-- A plate of which only the front and its slanted edge exist. A little darkness around it stands for the dark line.
local function front(shape: Shape.Shape, z: number, outline: { Vector2 }, thick: number, color: Color3, edge: Color3)
	local middle = Vector2.zero
	for _, p in outline do
		middle += p / #outline
	end
	local foot, face = {}, {}
	for i, p in outline do
		-- Towards the middle by about as much as it stands out: good enough for these shapes.
		local way = middle - p
		foot[i] = v3(p.X, p.Y, z)
		local q = p + v2(math.sign(way.X), math.sign(way.Y)) * thick * 0.8
		face[i] = v3(q.X, q.Y, z - thick)
	end
	Kit.face(shape, face, IN, color)
	for i in outline do
		local j = i % #outline + 1
		local out = (foot[i] + foot[j]) / 2 - v3(middle.X, middle.Y, z)
		Kit.face(shape, { foot[i], foot[j], face[j], face[i] }, out.Unit + IN, edge)
	end
end

local function door(shape: Shape.Shape)
	Kit.face(shape, {
		v3(-WIDE - 1, 0, DOOR),
		v3(WIDE + 1, 0, DOOR),
		v3(WIDE + 1, HIGH + 2, DOOR),
		v3(-WIDE - 1, HIGH + 2, DOOR),
	}, IN, Kit.INK)
	for _, way in { -1, 1 } do
		local function mirror(points: { Vector2 }): { Vector2 }
			for i, p in points do
				points[i] = v2(p.X * way, p.Y)
			end
			return points
		end
		-- Four plates in each leaf. They meet in arrows that point up.
		local rows = { { 0.3, 8 }, { 8.6, 17 }, { 17.6, 26 }, { 26.6, 34.4 } }
		for i, row in rows do
			local low, high = row[1], row[2]
			front(
				shape,
				DOOR - 0.05,
				mirror(P(0.35, low + (if i == 1 then 0 else 4), 0.35, high + 4, 10.4, high, 10.4, low)),
				0.7,
				if i % 2 == 0 then Kit.STEEL else Kit.PLATE,
				Kit.PLATE
			)
			front(shape, DOOR - 0.05, mirror(P(11, low, 11, high, 16.6, high, 16.6, low)), 0.9, Kit.STEEL, Kit.PLATE)
		end
	end
	-- The beam.
	local z = DOOR - 1
	Kit.face(
		shape,
		{ v3(-WIDE - 2, 36, z), v3(WIDE + 2, 36, z), v3(WIDE + 2, 43, z), v3(-WIDE - 2, 43, z) },
		IN,
		Kit.INK
	)
	Kit.face(
		shape,
		{ v3(-WIDE - 2, 36, z), v3(WIDE + 2, 36, z), v3(WIDE + 2, 36, DOOR), v3(-WIDE - 2, 36, DOOR) },
		-Vector3.yAxis,
		Kit.DEEP
	)
	front(shape, z - 0.05, P(-7, 43.8, 7, 43.8, 4.4, 34.6, -4.4, 34.6), 1.8, Kit.PLATE, Kit.PALE)
	for _, way in { -1, 1 } do
		front(
			shape,
			z - 0.05,
			P(way * 7.8, 42.8, way * 18, 42.8, way * 18, 36.2, way * 5.8, 36.2),
			1.1,
			Kit.STEEL,
			Kit.PLATE
		)
	end
end

local function doorLight(shape: Shape.Shape)
	-- The seam between the leaves, and arrows in the joints between the plates.
	local z = DOOR - 0.12
	for i = 1, 2 do
		local y = 8.3 + i * 9
		for _, way in { -1, 1 } do
			Kit.line(shape, v3(way * 0.2, y + 4.05, z - 0.02), v3(way * 10.4, y, z - 0.02), 0.62, IN)
		end
	end
	-- On the keystone of the beam: an arrow down to the fight.
	local front2 = DOOR - 1 - 0.05 - 1.8 - 0.06
	for _, way in { -1, 1 } do
		Kit.face(shape, {
			v3(0, 36.8, front2),
			v3(0, 39.2, front2),
			v3(way * 3.6, 42, front2),
			v3(way * 3.6, 39.6, front2),
		}, IN, nil, true)
		Kit.line(shape, v3(way * 9.2, 39.5, DOOR - 2.22), v3(way * 16.4, 39.5, DOOR - 2.22), 0.8, IN)
	end
end

type Level = { y: number, x: number, back: number, front: number, z: number }

-- A shaft that stands before a wall: a narrow front and two slanted sides, all of them turned to the fight. `back` and
-- `front` are half widths, `z` is where the front is. Darkness behind it draws its outline.
local function shaft(shape: Shape.Shape, wall: number, levels: { Level }, color: Color3, sides: { Color3 })
	local rows: { { Vector3 } } = { {}, {}, {}, {}, {}, {} }
	for i, l in levels do
		rows[1][i] = v3(l.x - l.back, l.y, wall)
		rows[2][i] = v3(l.x - l.front, l.y, l.z)
		rows[3][i] = v3(l.x + l.front, l.y, l.z)
		rows[4][i] = v3(l.x + l.back, l.y, wall)
		local up = if i == #levels then 0.5 else 0
		rows[5][i] = v3(l.x - l.back - 0.35, l.y + up, wall + 0.05)
		rows[6][i] = v3(l.x + l.back + 0.35, l.y + up, wall + 0.05)
	end
	Kit.ribbon(shape, rows[1], rows[2], IN - Vector3.xAxis, sides[1])
	Kit.ribbon(shape, rows[2], rows[3], IN, color)
	Kit.ribbon(shape, rows[3], rows[4], IN + Vector3.xAxis, sides[2])
	Kit.ribbon(shape, rows[5], rows[6], IN, Kit.INK)
end

-- One pylon, on the right, with a blade beside it that leans over the wall.
local PYLON: { Level } = {
	{ y = 0, x = 21.4, back = 5.6, front = 4, z = Plan.WALL - 0.45 },
	{ y = 16.8, x = 21.4, back = 5.6, front = 4, z = Plan.WALL - 0.45 },
	{ y = 19.6, x = 20.8, back = 4.6, front = 3, z = Plan.WALL + 1.9 },
	{ y = 36, x = 20.8, back = 4, front = 2.2, z = Plan.WALL + 2.4 },
	{ y = 45, x = 21.4, back = 3.2, front = 1, z = Plan.WALL + 3 },
	{ y = 49, x = 22.4, back = 0.9, front = 0.3, z = Plan.WALL + 4.6 },
}
local BLADE: { Level } = {
	{ y = 12, x = 26.4, back = 2.4, front = 0.1, z = Plan.WALL + 3.4 },
	{ y = 27, x = 27.4, back = 3.4, front = 0.1, z = Plan.WALL + 3 },
	{ y = 44, x = 26.6, back = 2, front = 0.1, z = Plan.WALL + 4 },
	{ y = 56, x = 28.6, back = 0.1, front = 0.02, z = Plan.WALL + 5.4 },
}

local function pylon(shape: Shape.Shape)
	shaft(shape, Plan.WALL + 5.6, BLADE, Kit.PLATE, { Kit.PALE, Kit.STEEL })
	shaft(shape, Plan.WALL + 5.2, PYLON, Kit.PLATE, { Kit.STEEL, Kit.STEEL })
	-- Armour on the foot.
	local z = Plan.WALL - 0.47
	local corners = {}
	for i, p in P(18.2, 1, 24.6, 1, 24.6, 11, 23.4, 12.4, 19.4, 12.4, 18.2, 11) do
		corners[i] = v3(p.X, p.Y, z)
	end
	Kit.face(shape, corners, IN, Kit.INK)
	front(
		shape,
		z - 0.03,
		P(18.5, 1.3, 24.3, 1.3, 24.3, 10.8, 23.2, 12.1, 19.6, 12.1, 18.5, 10.8),
		0.7,
		Kit.PLATE,
		Kit.PALE
	)
end

local function pylonLight(shape: Shape.Shape)
	local function at(x: number, y: number): Vector3
		local t = (y - 19.6) / (36 - 19.6)
		return v3(20.8 + x, y, Plan.WALL + 1.9 + 0.5 * t - 0.07)
	end
	Kit.face(shape, { at(-1, 20.6), at(1, 20.6), at(0.8, 35.4), at(-0.8, 35.4) }, IN, nil, true)
	-- The ridge of the blade.
	Kit.line(shape, v3(26.8, 18, Plan.WALL + 3.1), v3(27.4, 27, Plan.WALL + 2.9), 0.5, IN)
	Kit.line(shape, v3(27.4, 27, Plan.WALL + 2.9), v3(26.6, 44, Plan.WALL + 3.9), 0.5, IN)
end

return {
	{
		folder = "Wall",
		name = "Gate",
		draw = function(shape)
			door(shape)
			shape:both(pylon)
		end,
		angles = Kit.GATES,
		tinted = true,
		shadow = true,
	},
	{
		folder = "Wall",
		name = "GateLight",
		draw = function(shape)
			doorLight(shape)
			shape:both(pylonLight)
		end,
		angles = Kit.GATES,
		team = true,
	},
} :: { Kit.Item }
