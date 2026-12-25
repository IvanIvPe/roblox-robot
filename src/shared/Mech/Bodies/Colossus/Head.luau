--!strict
-- The head: the turret of a tank, with one wide slit of light instead of eyes.

local Mech = script.Parent.Parent.Parent
local Palette = require(Mech.Palette).Colossus
local Rig = require(Mech.Rig)
local Shape = require(Mech.Shape)
local Parts = require(script.Parent.Parts)

local P, facing, along = Shape.P, Shape.facing, Shape.along
local v2, v3 = Vector2.new, Vector3.new
local angles, rad = CFrame.Angles, math.rad

return function(rig: Rig.Rig)
	rig:add("Head", "Chest", CFrame.new(0, 9.3, -1.5) * angles(rad(-2), 0, 0), function(shape)
		shape:lathe(CFrame.new(0, -0.1, 0.1), P(2, -0.4, 2.2, -0.2, 2.2, 0.3, 1.8, 0.5), 10, {
			color = Palette.iron,
			bands = { [2] = Palette.steel },
		})
		shape:loft(CFrame.identity, {
			{ y = 0.1, w = 3.2, d = 3.4 },
			{ y = 0.6, w = 4.2, d = 4.6 },
			{ y = 1.9, w = 4.6, d = 5 },
			{ y = 2.7, w = 3.8, d = 4.2, z = 0.1 },
			{ y = 3.1, w = 2.2, d = 2.8, z = 0.3 },
		}, { color = Palette.navy })

		-- The dark slot, and the light in it: rises to the outside, so that it looks angry.
		shape:plate(CFrame.new(0, 1.42, -2.42), P(-1.75, 0.55, 1.75, 0.55, 1.75, -0.5, -1.75, -0.5), 0.4, {
			color = Palette.deep,
			bevel = 0,
		})
		shape:both(function(side)
			side:plate(
				facing(v3(0.66, 1.4, -2.62), v3(0.05, 0, -1)),
				P(-0.68, 0.1, 0.72, 0.3, 0.72, -0.24, -0.68, -0.3),
				0.3,
				{
					glow = true,
				}
			)
			side:plate(
				facing(v3(1.78, 1.46, -2.28), v3(0.8, 0, -1)),
				P(-0.55, 0.25, 0.6, 0.5, 0.55, 0.02, -0.55, -0.26),
				0.3,
				{
					glow = true,
				}
			)
			-- Cheeks: slabs with a bolt.
			local cheek = facing(v3(2.35, 0.95, -0.75), v3(1, -0.05, -0.25))
			side:plate(
				cheek,
				P(-1.5, 0.35, -0.6, 0.35, 0.3, 1.2, 1.5, 1.2, 1.5, -0.7, 0.8, -1.15, -1.1, -1.15, -1.5, -0.6),
				0.6,
				{
					color = Parts.GREEN,
					edge = Palette.orange,
				}
			)
			Parts.bolts(side, cheek, 0.3, 0.17, { v2(-0.85, -0.55), v2(0.85, -0.45) })
			-- The jaw.
			side:plate(
				facing(v3(0.95, 0.35, -2.45), v3(0.5, -0.22, -1)),
				P(-1.1, 0.55, 1.1, 0.75, 1.15, -0.2, 0.5, -0.8, -1.1, -0.8),
				0.55,
				{ color = Palette.steel, edge = Palette.snow }
			)
			for i = 0, 2 do
				side:plate(
					facing(v3(0.3 + i * 0.52, 0.32, -2.88 + i * 0.26), v3(0.5, -0.22, -1)),
					P(-0.1, 0.36, 0.1, 0.38, 0.1, -0.36, -0.1, -0.36),
					0.14,
					{ color = Palette.deep, bevel = 0, line = 0 }
				)
			end
		end)
		-- The hood over the slot.
		shape:plate(
			facing(v3(0, 2.28, -2.35), v3(0, 0.75, -1)),
			P(-2.1, 0.75, 2.1, 0.75, 2.35, -0.25, 1.9, -0.45, 0.45, -0.75, -0.45, -0.75, -1.9, -0.45, -2.35, -0.25),
			0.6,
			{ color = Palette.orange, bevel = 0.18 }
		)

		-- On the roof: a hatch, a sight and the aerials.
		shape:lathe(CFrame.new(0, 2.95, 0.5), P(0.95, 0, 0.95, 0.35, 0.7, 0.55, 0, 0.55), 8, { color = Palette.orange })
		shape:box(CFrame.new(1.25, 2.95, -0.9), v3(0.8, 0.7, 1.3), { color = Palette.iron })
		Parts.bar(shape, CFrame.new(1.25, 2.98, -1.6), 0.24, 0.17)
		for i, tall in { 3.6, 2.2 } do
			local foot = v3(-1.5, 2.5, 0.1 + i * 0.75)
			local rod = along(foot, v3(-0.14, 1, 0.16))
			shape:lathe(
				rod,
				P(0.28, 0, 0.28, 0.5, 0.12, 0.7, 0.09, tall, 0, tall),
				6,
				{ color = Palette.steel, line = 0.06 }
			)
			shape:lathe(rod, P(0, tall - 0.2, 0.2, tall, 0, tall + 0.2), 6, { color = Palette.orange, line = 0.05 })
		end
		shape:scale(v3(1.16, 1.14, 1.12))
	end)
end
