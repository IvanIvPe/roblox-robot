--!strict
-- One side of the wall: armour plates on a dark body, a strip of light under the coping, half a post at each end and a
-- few thin lines of energy above. Repeated on every side but the two gates.

local Kit = require(script.Parent.Kit)
local Shape = require(script.Parent.Parent.Parent.Mech.Shape)
local Plan = require(script.Parent.Parent.Plan)

local P = Shape.P
local v3 = Vector3.new
local IN = Vector3.new(0, 0, -1)
-- The inner face, and the front of the body behind the plates.
local FACE = Plan.WALL
local BODY = FACE + 1.5
local LINE = 0.16

local function side(shape: Shape.Shape)
	Kit.arc(shape, {
		{ y = 0, from = BODY, to = FACE + 7 },
		{ y = 14.4, from = BODY, to = FACE + 7 },
	}, { color = Kit.DARK, line = 0 })
	-- Kick plate below and coping above, both with a slanted edge.
	Kit.arc(shape, {
		{ y = 0, from = FACE, to = BODY + 0.5, away = 2 },
		{ y = 1.3, from = FACE, to = BODY + 0.5, away = 2 },
		{ y = 2.1, from = FACE + 0.9, to = BODY + 0.5, away = 2 },
	}, { color = Kit.STEEL, line = LINE })
	Kit.arc(shape, {
		{ y = 14.3, from = FACE + 0.9, to = FACE + 7.4, away = 0.9 },
		{ y = 15, from = FACE + 0.2, to = FACE + 7.4, away = 0.9 },
		{ y = 15.7, from = FACE + 0.2, to = FACE + 7.4, away = 0.9 },
		{ y = 16.2, from = FACE + 0.8, to = FACE + 6.8, away = 0.9 },
	}, { color = Kit.STEEL, line = LINE, bands = { [1] = Kit.PLATE, [2] = Kit.PALE } })

	-- The big plate, folded along the middle.
	shape:plate(
		CFrame.new(0, 7.4, BODY - 0.35),
		P(-7.4, 4.6, 7.4, 4.6, 9.8, 1.6, 7.6, -4.6, -7.6, -4.6, -9.8, 1.6),
		0.8,
		{
			color = Kit.PLATE,
			edge = Kit.PALE,
			bevel = 0.34,
			line = LINE,
			ridge = { v3(-6.6, 1.1, 0.75), v3(6.6, 1.1, 0.75) },
		}
	)
	shape:both(function(right)
		-- Beside it: a slanted plate with a slot of light.
		right:plate(CFrame.new(12.4, 7.4, BODY - 0.25), P(-3.6, 4.6, 2.6, 4.6, 2.6, -4.6, -5.6, -4.6, -3.2, 1.6), 0.7, {
			color = Kit.STEEL,
			edge = Kit.PLATE,
			bevel = 0.3,
			line = LINE,
		})
	end)
end

local function sideLight(shape: Shape.Shape)
	local z = BODY - 0.05
	-- Under the coping, from post to post.
	Kit.line(shape, v3(-15.4, 13.2, z), v3(15.4, 13.2, z), 0.75, IN)
	shape:both(function(right)
		for i = 0, 1 do
			local x = 12.1 + i * 1.5
			Kit.line(right, v3(x - 1.1, 4.4, z - 0.62), v3(x + 0.5, 10.2, z - 0.62), 0.5, IN)
		end
	end)
end

-- Half a post, cut where two sides of the ring meet. `u` is how far a corner is from that cut.
local function post(shape: Shape.Shape)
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

local around = Kit.sides()

return {
	{
		folder = "Wall",
		name = "Side",
		draw = function(shape)
			side(shape)
			post(shape)
		end,
		angles = around,
		shadow = true,
	},
	{
		folder = "Wall",
		name = "SideLight",
		draw = function(shape)
			sideLight(shape)
			postLight(shape)
			fence(shape)
		end,
		angles = around,
		team = true,
	},
} :: { Kit.Item }
