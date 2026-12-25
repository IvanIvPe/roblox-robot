--!strict
-- The generator on the back: a square block with a ring gear and two short stacks.

local Mech = script.Parent.Parent.Parent
local Palette = require(Mech.Palette).Colossus
local Rig = require(Mech.Rig)
local Shape = require(Mech.Shape)
local Parts = require(script.Parent.Parts)

local P, facing, along = Shape.P, Shape.facing, Shape.along
local v2, v3 = Vector2.new, Vector3.new
local angles, rad = CFrame.Angles, math.rad

return function(rig: Rig.Rig)
	rig:add("Backpack", "Chest", CFrame.new(0, 5.3, 4.3), function(shape)
		shape:loft(CFrame.new(0, 0, 1.6), {
			{ y = -4.2, w = 6.6, d = 2.4, z = -0.4, c = 0.5 },
			{ y = -3.2, w = 9, d = 4, c = 0.8 },
			{ y = 3, w = 9, d = 4, c = 0.8 },
			{ y = 3.7, w = 7.8, d = 3, c = 0.6 },
		}, { color = Palette.navy, bands = { [1] = Palette.deep, [3] = Palette.orange } })
		-- A frame of brass around it.
		for _, y in { -2.7, 2.5 } do
			shape:box(CFrame.new(0, y, 1.6), v3(9.5, 0.8, 4.5), { color = Palette.orange })
		end
		shape:both(function(side)
			local grille = facing(v3(4.5, -0.1, 1.6), Vector3.xAxis)
			Parts.slab(side, grille, 1.5, 1.9, 0.5, { color = Palette.iron, edge = Palette.steel, bolt = 0 })
			for i = -1, 1 do
				Parts.bar(side, grille * CFrame.new(0, i * 0.8, -0.18), 1, 0.16)
			end
			-- The stacks.
			local stack = along(v3(2.7, 3.2, 1.5), v3(0.12, 1, 0.1))
			side:lathe(stack, P(1.25, 0, 1.25, 0.9, 1, 1.1, 1, 2.7), 10, {
				color = Palette.iron,
				bands = { [1] = Palette.steel },
			})
			side:lathe(stack, P(0.8, 2.4, 1.3, 2.4, 1.3, 3.3, 1.1, 3.5, 0.8, 3.5), 10, {
				color = Palette.orange,
				hollow = true,
				bands = { [5] = Palette.deep },
			})
			side:lathe(stack, P(0.85, 2.6, 0.85, 3), 10, { glow = true })
			Parts.bolts(side, CFrame.new(3.75, 0, 3.6) * angles(0, rad(180), 0), 0, 0.24, { v2(0, 1.6), v2(0, -1.7) })
		end)

		-- The ring gear, looking back.
		local gear = CFrame.new(0, -0.1, 3.7) * angles(rad(90), 0, 0)
		shape:lathe(gear, P(1.95, -0.3, 2.75, -0.3, 2.75, 0.6, 2.5, 0.8, 1.95, 0.8), 12, {
			color = Palette.steel,
			hollow = true,
			bands = { [4] = Palette.snow, [5] = Palette.deep },
		})
		for i = 0, 11 do
			shape:box(gear * angles(0, rad(30 * i), 0) * CFrame.new(0, 0.2, -2.85), v3(0.75, 0.75, 0.7), {
				color = Palette.steel,
				bevel = 0,
				line = 0.06,
			})
		end
		shape:lathe(gear, P(2, 0, 2, 0.2), 12, { glow = true })
		for i = 0, 2 do
			shape:box(gear * angles(0, rad(60 * i), 0) * CFrame.new(0, 0.42, 0), v3(0.5, 0.35, 4), {
				color = Palette.iron,
				line = 0.06,
			})
		end
		shape:lathe(gear, P(0.85, 0.2, 0.85, 0.9, 0.5, 1.2, 0, 1.2), 6, { color = Palette.orange })
	end)
end
