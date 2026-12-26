--!strict
-- What lies on the floor of every map: a start pad for each robot, with the lane that leads to it from its gate.

local Kit = require(script.Parent.Kit)
local Shape = require(script.Parent.Parent.Parent.Mech.Shape)
local Plan = require(script.Parent.Parent.Plan)

local v3 = Vector3.new
local UP = Vector3.yAxis
local PAD = 15

local function hexagon(radius: number, y: number): { Vector3 }
	local points = {}
	for i = 0, 6 do
		local a = math.rad(60 * i)
		table.insert(points, v3(math.sin(a) * radius, y, math.cos(a) * radius + Plan.HALF))
	end
	return points
end

-- Where a robot starts, with the lane that leads to it from its gate.
local function pad(shape: Shape.Shape)
	Kit.ribbon(shape, hexagon(PAD + 0.5, -0.1), hexagon(PAD, 0.1), UP, Kit.PLATE)
	Kit.ribbon(shape, hexagon(PAD, 0.1), hexagon(PAD - 1.6, 0.1), UP, Kit.PLATE)
	Kit.ribbon(shape, hexagon(PAD - 2.1, 0.1), hexagon(6.5, 0.1), UP, Kit.DARK)
	Kit.ribbon(shape, hexagon(6.5, 0.1), hexagon(0.01, 0.1), UP, Kit.STEEL)
	for _, side in { -1, 1 } do
		local x = side * 12
		Kit.line(shape, v3(x, 0.06, Plan.HALF + 17), v3(x, 0.06, Plan.WALL + 1), 2, UP, Kit.DEEP)
	end
end

local function padLight(shape: Shape.Shape)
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

return {
	{ folder = "Pads", name = "Pad", draw = pad, angles = Kit.GATES, tinted = true },
	{ folder = "Pads", name = "PadLight", draw = padLight, angles = Kit.GATES, team = true },
} :: { Kit.Item }
