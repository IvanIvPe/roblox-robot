--!strict
-- A tall sign of light above each gate, behind the last row.

local Kit = require(script.Parent.Kit)
local Shape = require(script.Parent.Parent.Parent.Mech.Shape)

local v3 = Vector3.new
local IN, UP = Vector3.new(0, 0, -1), Vector3.yAxis

-- Two blades and arrows that fall between them, down to the robot.
local SIGN = 216
local function sign(shape: Shape.Shape)
	shape:both(function(right)
		right:rings(CFrame.identity, {
			{ v3(24, 20, SIGN - 2), v3(33, 20, SIGN + 3), v3(26, 20, SIGN + 5) },
			{ v3(21, 66, SIGN - 3), v3(33, 72, SIGN + 2), v3(24, 68, SIGN + 4) },
			{ v3(25, 104, SIGN - 2), v3(32, 116, SIGN + 1), v3(27, 106, SIGN + 2.5) },
			{ v3(38, 142, SIGN) },
		}, { color = Kit.STEEL, line = 0, sides = { [1] = Kit.PLATE, [2] = Kit.DARK, [3] = Kit.DARK } })
	end)
	Kit.block(shape, CFrame.new(0, 66, SIGN + 2), v3(46, 3, 2), { color = Kit.DARK, line = 0 })
	Kit.block(shape, CFrame.new(0, 96, SIGN + 2), v3(48, 2.4, 2), { color = Kit.DARK, line = 0 })
end

local function signLight(shape: Shape.Shape)
	for i = 0, 2 do
		local y, wide, thick = 60 + i * 13, 11 + i * 2.6, 4.4 - i * 0.8
		for _, way in { -1, 1 } do
			Kit.face(shape, {
				v3(0, y, SIGN),
				v3(0, y + thick, SIGN),
				v3(way * wide, y + thick + wide * 0.62, SIGN),
				v3(way * wide, y + wide * 0.62, SIGN),
			}, IN, nil, true)
		end
	end
	for _, way in { -1, 1 } do
		Kit.line(shape, v3(way * 23.6, 40, SIGN - 2.9), v3(way * 20.9, 66, SIGN - 3.3), 0.8, IN)
		Kit.line(shape, v3(way * 20.9, 66, SIGN - 3.3), v3(way * 24.9, 104, SIGN - 2.3), 0.8, IN)
		Kit.line(shape, v3(way * 24.9, 104, SIGN - 2.3), v3(way * 37.6, 141, SIGN - 0.3), 0.8, IN + UP * 0.1)
	end
end

return {
	{ folder = "Signs", name = "Sign", draw = sign, angles = Kit.GATES, tinted = true },
	{ folder = "Signs", name = "SignLight", draw = signLight, angles = Kit.GATES, team = true },
} :: { Kit.Item }
