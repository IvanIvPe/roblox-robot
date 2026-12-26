--!strict
-- What the walls of several maps share: half a post at each end of a side, the coping between them with a strip of light, and a few
-- thin lines of energy above. All of it is one side of the ring.

local Kit = require(script.Parent.Kit)
local Shape = require(script.Parent.Parent.Parent.Mech.Shape)
local Plan = require(script.Parent.Parent.Plan)

local v3 = Vector3.new
local IN = Vector3.new(0, 0, -1)
-- The inner face, and the front of the body behind the plates.
local FACE = Plan.WALL
local BODY = FACE + 1.5
local LINE = 0.16

local Rail = {}

-- Half a post, cut where two sides of the ring meet. `u` is how far a corner is from that cut.
function Rail.post(shape: Shape.Shape)
	local levels = {
		{ y = 0, from = FACE - 0.1, to = FACE + 7.6, u = 2.3 },
		{ y = 14.6, from = FACE - 0.1, to = FACE + 7.6, u = 2.3 },
		{ y = 17.4, from = FACE + 1.4, to = FACE + 7, u = 1.7 },
		{ y = 23.4, from = FACE + 5, to = FACE + 7.4, u = 0.7 },
		{ y = 25, from = FACE + 6.6, to = FACE + 7.4, u = 0.25 },
	}
	for _, way in { -1, 1 } do
		local rings = {}
		for i, level in levels do
			local cut = level.u * 0.45
			local function corner(z: number, u: number): Vector3
				return v3(way * (z * Kit.SLOPE - u), level.y, z)
			end
			rings[i] = {
				corner(level.from, 0),
				corner(level.from, level.u - cut),
				corner(level.from + cut, level.u),
				corner(level.to, level.u),
				corner(level.to, 0),
			}
		end
		shape:rings(CFrame.identity, rings, {
			color = Kit.STEEL,
			bands = { [2] = Kit.PLATE, [3] = Kit.PLATE, [4] = Kit.PALE },
			line = LINE,
		})
		-- Without the cut itself, or its dark line would run down the middle of the post.
		local solid = shape.paint[#shape.paint]
		local open = {}
		for _, t in solid.triangles do
			local count = 0
			for _, corner in { t.a, t.b, t.c } do
				local p = solid.points[corner]
				if math.abs(way * p.Z * Kit.SLOPE - p.X) < 0.01 then
					count += 1
				end
			end
			if count < 3 then
				table.insert(open, t)
			end
		end
		solid.triangles = open
		-- Beside a gate one sees it from behind.
		for i = 1, #rings - 1 do
			local low, high = rings[i], rings[i + 1]
			Kit.face(shape, { low[1], low[5], high[5], high[1] }, v3(way, 0, 0), Kit.DARK)
		end
	end
end

local function postLight(shape: Shape.Shape)
	for _, way in { -1, 1 } do
		local function corner(y: number, z: number, u: number): Vector3
			return v3(way * (z * Kit.SLOPE - u), y, z)
		end
		local a, b = FACE - 0.14, FACE + 1.36
		Kit.face(shape, { corner(3, a, 0), corner(3, a, 0.4), corner(14.2, a, 0.4), corner(14.2, a, 0) }, IN, nil, true)
		Kit.face(shape, {
			corner(17.7, b + 0.14, 0),
			corner(17.7, b + 0.14, 0.55),
			corner(23, b + 3.4, 0.3),
			corner(23, b + 3.4, 0),
		}, IN, nil, true)
	end
end

-- Seen only from inside: a driver's camera behind the wall looks through it.
local function fence(shape: Shape.Shape)
	for i = 0, 2 do
		local y = 18.4 + i * 2
		local z = FACE + 4.5 + i * 0.6
		local x = z * Kit.SLOPE - 1.2
		Kit.line(shape, v3(-x, y, z), v3(x, y, z), 0.12, IN)
	end
end

-- The top of the wall, with a slanted edge.
function Rail.coping(shape: Shape.Shape)
	Kit.arc(shape, {
		{ y = 14.3, from = FACE + 0.9, to = FACE + 7.4, away = 0.9 },
		{ y = 15, from = FACE + 0.2, to = FACE + 7.4, away = 0.9 },
		{ y = 15.7, from = FACE + 0.2, to = FACE + 7.4, away = 0.9 },
		{ y = 16.2, from = FACE + 0.8, to = FACE + 6.8, away = 0.9 },
	}, { color = Kit.STEEL, line = LINE, bands = { [1] = Kit.PLATE, [2] = Kit.PALE } })
end

-- Everything that glows in the colour of the robot.
function Rail.light(shape: Shape.Shape)
	-- Under the coping, from post to post.
	Kit.line(shape, v3(-15.4, 13.2, BODY - 0.05), v3(15.4, 13.2, BODY - 0.05), 0.75, IN)
	postLight(shape)
	fence(shape)
end

return Rail
