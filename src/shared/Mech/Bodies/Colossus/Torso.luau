--!strict
-- Hips, the turning ring of the waist and the chest: a square barrel of armour with a caged reactor.

local Mech = script.Parent.Parent.Parent
local Palette = require(Mech.Palette).Colossus
local Rig = require(Mech.Rig)
local Shape = require(Mech.Shape)
local Parts = require(script.Parent.Parts)

local P, facing, along = Shape.P, Shape.facing, Shape.along
local v2, v3 = Vector2.new, Vector3.new
local angles, rad = CFrame.Angles, math.rad
local GREEN = Parts.GREEN

return function(rig: Rig.Rig)
	rig:add("Hips", nil, CFrame.new(0, 14.6, 0), function(shape)
		shape:loft(CFrame.identity, {
			{ y = -2.2, w = 3.6, d = 3.6 },
			{ y = -1.1, w = 6.2, d = 5.2 },
			{ y = 1, w = 7.4, d = 5.8 },
			{ y = 1.7, w = 6.2, d = 4.8 },
		}, { color = Palette.navy, bands = { [1] = Palette.deep } })
		for _, s in { 0, 180 } do
			local side = angles(0, rad(s), 0)
			-- The belt with its buckle, and the plate that hangs from it.
			shape:plate(
				side * CFrame.new(0, -0.9, -3),
				P(-1.9, 1, 1.9, 1, 2.1, -0.7, 1.2, -2.6, -1.2, -2.6, -2.1, -0.7),
				0.9,
				{
					color = GREEN,
					edge = Palette.orange,
					bevel = 0.26,
				}
			)
			Parts.bolts(shape, side * CFrame.new(0, -0.9, -3), 0.45, 0.2, { v2(-0.75, -1.9), v2(0.75, -1.9) })
			shape:plate(side * CFrame.new(0, 0.75, -3.05), Parts.cut(3.5, 0.7, 0.3), 0.7, { color = Palette.orange })
			shape:plate(side * CFrame.new(0, 0.75, -3.5), Parts.cut(1.15, 0.85, 0.4), 0.5, { color = Palette.steel })
			Parts.bar(shape, side * CFrame.new(0, 0.75, -3.72), 0.62, 0.17)
		end
		shape:both(function(side)
			Parts.axle(side, v3(4.1, -0.8, 0), 1.7, 1.9)
		end)
	end)

	-- Slabs over the thighs, in front and outside.
	rig:pair(
		"Skirt",
		"Hips",
		CFrame.new(3.95, 1.35, -3) * angles(0, rad(-7), 0) * angles(rad(9), 0, rad(3)),
		function(shape)
			Parts.slab(
				shape,
				CFrame.new(0, -3.1, 0.1),
				1.75,
				1.7,
				0.5,
				{ color = Palette.iron, edge = Palette.steel, bolt = 0 }
			)
			Parts.slab(shape, CFrame.new(0, -1.5, -0.35), 2.05, 1.95, 0.8, { bevel = 0.28 })
			Parts.bar(shape, CFrame.new(0, -4.05, -0.18), 0.9, 0.14)
		end
	)
	rig:pair(
		"HipGuard",
		"Hips",
		CFrame.new(6.75, 1.35, 0.2) * angles(0, rad(-90), 0) * angles(rad(14), 0, 0),
		function(shape)
			Parts.slab(
				shape,
				CFrame.new(0, -3.2, 0.1),
				1.9,
				1.7,
				0.5,
				{ color = Palette.iron, edge = Palette.steel, bolt = 0 }
			)
			Parts.slab(shape, CFrame.new(0, -1.5, -0.3), 2.25, 2, 0.8, { bevel = 0.28 })
			shape:box(CFrame.new(0, 0.1, 0.35), v3(2.4, 1, 1.4), { color = Palette.iron })
		end
	)

	-- The ring a turret turns on.
	rig:add("Waist", "Hips", CFrame.new(0, 1.6, 0), function(shape)
		shape:lathe(
			CFrame.identity,
			P(2.5, -0.1, 3.3, 0.1, 3.3, 0.6, 2.85, 0.7, 2.85, 1.15, 3.5, 1.25, 3.5, 1.75, 2.8, 2),
			12,
			{ color = Palette.iron, bands = { [2] = Palette.steel, [6] = Palette.orange } }
		)
		shape:lathe(CFrame.identity, P(2.95, 0.76, 2.95, 1.1), 12, { glow = true })
		for i = 0, 11 do
			shape:box(
				angles(0, rad(30 * i), 0) * CFrame.new(0, 0.35, -3.3),
				v3(0.7, 0.55, 0.5),
				{ color = Palette.steel, bevel = 0, line = 0.05 }
			)
		end
		shape:scale(v3(1, 1, 0.86))
	end)

	rig:add("Chest", "Waist", CFrame.new(0, 1.75, 0) * angles(rad(-3), 0, 0), function(shape)
		shape:loft(CFrame.identity, {
			{ y = 0, w = 6.4, d = 5.2 },
			{ y = 1.8, w = 11, d = 7.8 },
			{ y = 4.4, w = 13.8, d = 9.2 },
			{ y = 7.4, w = 13.8, d = 8.8 },
			{ y = 8.9, w = 9.6, d = 6.6 },
			{ y = 9.3, w = 6.4, d = 5 },
		}, { color = Palette.navy, bands = { [1] = Palette.deep, [5] = Palette.deep } })

		shape:both(function(side)
			-- Upper plate: leans back like the front of a tank.
			local upper = facing(v3(4.05, 6.55, -4.5), v3(0.22, 0.32, -1))
			side:plate(upper, P(-2.6, 1.75, 2.1, 1.75, 2.75, 0.9, 2.75, -1.5, -1.3, -1.5, -2.6, 0), 1.1, {
				color = GREEN,
				edge = Palette.orange,
				bevel = 0.3,
			})
			Parts.bolts(side, upper, 0.55, 0.24, { v2(-1.95, 1.1), v2(1.75, 1.1), v2(2.1, -0.85), v2(-0.95, -0.85) })
			for i = 0, 1 do
				Parts.bar(side, upper * CFrame.new(0.75 + i * 0.25, 0.42 - i * 0.62, -0.5), 1.15, 0.15)
			end
			-- Lower plate: turned to the ground, darker.
			local lower = facing(v3(3.9, 3.15, -4.2), v3(0.3, -0.42, -1))
			side:plate(lower, P(-1.2, 1.5, 2.9, 1.5, 2.9, 0.2, 1.7, -1.7, -2.2, -1.7, -2.2, 0.5), 0.9, {
				color = Palette.navy,
				edge = GREEN,
				bevel = 0.28,
			})
			Parts.bolts(side, lower, 0.45, 0.2, { v2(-0.9, 0.85), v2(2.2, 0.85), v2(1.2, -1.1), v2(-1.6, -1.1) })

			-- The side under the arm: a grille with light behind it.
			local vent = facing(v3(6.55, 3.9, 0), v3(1, -0.36, 0))
			Parts.slab(side, vent, 2.6, 1.5, 0.7, { color = Palette.iron, edge = Palette.steel, bolt = 0 })
			for i = -1, 1 do
				Parts.bar(side, vent * CFrame.new(0, i * 0.62, -0.28), 1.9, 0.15)
			end
			-- Shoulder socket.
			side:lathe(along(v3(6.3, 6.7, 0), Vector3.xAxis), P(2.6, 0, 2.6, 0.9, 2.1, 1.2, 1.7, 1.6), 10, {
				color = Palette.iron,
				bands = { [2] = Palette.orange },
			})
			-- A parapet around the turret.
			side:box(CFrame.new(3.3, 9.3, -2.7) * angles(rad(-12), rad(-14), 0), v3(2.6, 1.6, 1), { color = GREEN })
			side:box(CFrame.new(3.9, 9.4, 0.2), v3(1, 1.6, 3), { color = GREEN })
			side:box(CFrame.new(1.7, 9.5, 2.9), v3(1.9, 1.7, 1), { color = GREEN })
		end)

		-- Belly: bands that slide under each other.
		for i = 0, 1 do
			shape:plate(
				CFrame.new(0, 1.75 - i * 1.15, -4.05 + i * 0.75) * angles(rad(24), 0, 0),
				Parts.cut(2.1 - i * 0.35, 0.65, 0.25),
				0.8,
				{ color = if i == 0 then Palette.orange else Palette.rust }
			)
		end

		-- The reactor: a hexagon of light behind bars.
		local core = facing(v3(0, 4.75, -4.75), v3(0, 0.04, -1))
		local flat = core * angles(rad(-90), 0, 0)
		shape:lathe(flat, P(1.75, -0.7, 2.65, -0.7, 2.65, 0.45, 2.3, 0.8, 1.75, 0.8), 6, {
			color = Palette.orange,
			hollow = true,
			bands = { [2] = Palette.rust, [4] = Palette.steel, [5] = Palette.deep },
		})
		shape:lathe(flat, P(1.8, -0.4, 1.8, 0.2), 6, { glow = true })
		for _, x in { -0.65, 0.65 } do
			shape:box(core * CFrame.new(x, 0, -0.55), v3(0.34, 3.4, 0.35), { color = Palette.iron, line = 0.06 })
		end
		for i = 0, 5 do
			local a = rad(60 * i)
			Parts.bolts(
				shape,
				core * CFrame.new(math.sin(a) * 2.15, math.cos(a) * 2.15, 0),
				0.72,
				0.17,
				{ Vector2.zero }
			)
		end
	end)
end
