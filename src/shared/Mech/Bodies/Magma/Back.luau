--!strict
-- The boiler on the back and its two tall exhaust pipes.

local Mech = script.Parent.Parent.Parent
local Palette = require(Mech.Palette).Magma
local Rig = require(Mech.Rig)
local Shape = require(Mech.Shape)
local Rock = require(script.Parent.Rock)

local P, facing = Shape.P, Shape.facing
local v3 = Vector3.new
local angles, rad = CFrame.Angles, math.rad

return function(rig: Rig.Rig)
	rig:add("Backpack", "Chest", CFrame.new(0, 5, 3.7), function(shape)
		shape:loft(CFrame.identity, {
			{ y = -3.4, w = 4.4, d = 2, z = 0.1 },
			{ y = -2, w = 7, d = 3.2, z = 0.4 },
			{ y = 1.6, w = 7.8, d = 3.6, z = 0.5 },
			{ y = 3, w = 6, d = 2.6, z = 0.4 },
		}, { color = Palette.deep, bands = { [2] = Rock.RED } })
		-- The boiler with its hoops.
		local boiler = CFrame.new(0, -0.4, 2)
		shape:lathe(boiler, P(0.9, -3.3, 1.7, -2.7, 1.9, -2, 1.9, 2.3, 1.6, 3.1, 0.7, 3.6, 0, 3.6), 10, {
			color = Palette.iron,
		})
		for _, y in { -1.8, 0.2, 2.1 } do
			shape:lathe(boiler * CFrame.new(0, y, 0), P(1.8, -0.25, 2.08, -0.25, 2.08, 0.25, 1.8, 0.25), 10, {
				color = Palette.steel,
				hollow = true,
			})
		end
		for i = 0, 2 do
			shape:plate(
				facing(v3(0, 0.35 - i * 0.5, 3.9), Vector3.zAxis),
				P(-0.75, 0.15, 0.75, 0.15, 0.75, -0.15, -0.75, -0.15),
				0.3,
				{ glow = true }
			)
		end
		shape:both(function(side)
			Rock.plate(
				side,
				facing(v3(2.95, -0.1, 2.15), v3(0.35, 0, 1)),
				P(-1, 1.6, 0.9, 1.4, 1, -1.3, 0.3, -2, -0.9, -1.7),
				0.6,
				{ { -1, 0.3, 1, -0.2 } }
			)
		end)
	end)

	rig:pair("Chute", "Backpack", CFrame.new(3.4, 1.6, 1.3) * angles(rad(12), 0, rad(-11)), function(shape)
		shape:lathe(CFrame.identity, P(1.1, -1.6, 1.5, -1.2, 1.5, 0.6, 1.2, 1.1), 10, {
			color = Palette.iron,
			bands = { [1] = Palette.steel, [3] = Palette.steel },
		})
		shape:lathe(CFrame.identity, P(1, 0.8, 1, 9), 10, { color = Palette.rust })
		for _, y in { 3.6, 5.9 } do
			shape:lathe(CFrame.new(0, y, 0), P(0.95, -0.35, 1.25, -0.25, 1.25, 0.25, 0.95, 0.35), 10, {
				color = Palette.steel,
				hollow = true,
			})
		end
		for i = 0, 3 do
			-- Slots through which one sees the fire.
			shape:plate(
				angles(0, rad(90 * i + 45), 0) * CFrame.new(0, 4.75, -0.95),
				P(-0.2, 0.55, 0.2, 0.55, 0.2, -0.55, -0.2, -0.55),
				0.2,
				{ glow = true }
			)
		end
		shape:lathe(CFrame.identity, P(0.95, 8.2, 1.25, 8.4, 1.35, 9, 1.7, 10.7, 1.45, 10.8, 1.05, 9.2), 10, {
			color = Palette.steel,
			hollow = true,
			bands = { [1] = Palette.iron, [3] = Rock.BLACK, [5] = Palette.deep },
		})
		shape:lathe(CFrame.new(0, 9.7, 0), P(1.2, 0, 1.2, 0.3), 10, { glow = true })
	end)
end
