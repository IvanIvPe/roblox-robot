--!strict
-- The head: a helmet with a miner's lamp, a plough for a jaw and two swept horns.

local Mech = script.Parent.Parent.Parent
local Palette = require(Mech.Palette).Frost
local Rig = require(Mech.Rig)
local Shape = require(Mech.Shape)

local P, facing = Shape.P, Shape.facing
local v2, v3 = Vector2.new, Vector3.new

return function(rig: Rig.Rig)
	rig:add("Head", "Chest", CFrame.new(0, 9.1, -0.7) * CFrame.Angles(math.rad(-2), 0, 0), function(shape)
		shape:loft(CFrame.identity, {
			{ y = 0.1, w = 1.7, d = 1.9 },
			{ y = 1.3, w = 2.5, d = 2.8 },
			{ y = 2.5, w = 2.5, d = 2.9 },
			{ y = 3.3, w = 1.7, d = 2.2, z = 0.1 },
			{ y = 3.6, w = 0.7, d = 1.3, z = 0.2 },
		}, { color = Palette.navy })
		-- The dark hollow the eyes look out of.
		shape:plate(
			CFrame.new(0, 1.75, -1.3),
			P(-1.15, 0.8, 1.15, 0.8, 0.8, -0.8, -0.8, -0.8),
			0.5,
			{ color = Palette.deep, bevel = 0 }
		)

		shape:both(function(side)
			side:plate(
				facing(v3(0.62, 1.8, -1.58), v3(0.42, 0, -1)),
				P(-0.52, -0.22, 0.42, 0.24, 0.5, 0.02, 0.25, -0.17, -0.4, -0.4),
				0.2,
				{
					glow = true,
				}
			)
			-- Brows, cheeks and the plough.
			side:plate(
				facing(v3(0.7, 2.55, -1.5), v3(0.42, 0.5, -1)),
				P(-0.85, -0.55, 1, 0.12, 1.05, 0.75, -0.3, 0.7, -0.85, 0.35),
				0.45,
				{
					color = Palette.orange,
				}
			)
			side:plate(
				facing(v3(1.35, 1.3, -0.5), v3(1, 0, -0.3)),
				P(-1.15, 0.7, 0.9, 1.1, 1.1, 0.1, 0.1, -0.9, -0.95, -1.3),
				0.4,
				{
					color = Palette.orange,
				}
			)
			side:plate(
				facing(v3(0.62, 0.45, -1.65), v3(0.75, -0.12, -1)),
				P(-0.8, 0.45, 0.95, 0.75, 0.85, -0.25, -0.55, -1, -0.8, -0.9),
				0.35,
				{
					color = Palette.steel,
					edge = Palette.snow,
				}
			)
			for i = 0, 1 do
				side:plate(
					facing(v3(0.62, 0.5 - i * 0.35, -1.86), v3(0.75, -0.12, -1)),
					P(-0.4, 0.05, 0.6, 0.18, 0.55, 0.05, -0.4, -0.08),
					0.1,
					{
						color = Palette.deep,
						bevel = 0,
						line = 0,
					}
				)
			end

			-- Horns.
			side:tube(
				CFrame.identity,
				{ v3(0.95, 2.6, -0.3), v3(1.7, 3.25, -0.2), v3(2.35, 4.5, 0.1), v3(2.6, 6, 0.7), v3(2.45, 7.6, 1.6) },
				{ v2(0.3, 0.5), v2(0.34, 0.62), v2(0.28, 0.55), v2(0.18, 0.4), v2(0, 0) },
				v3(0, 0, -1),
				{ color = Palette.orange, bands = { [1] = Palette.iron } }
			)
			side:tube(
				CFrame.identity,
				{ v3(1.15, 1.9, 0.2), v3(1.9, 2.3, 0.6), v3(2.7, 3.1, 1.3), v3(3.1, 4.1, 2.2) },
				{ v2(0.22, 0.4), v2(0.24, 0.45), v2(0.16, 0.32), v2(0, 0) },
				v3(0, 0, -1),
				{ color = Palette.navy }
			)
		end)

		-- The lamp and the crest behind it.
		local lamp = facing(v3(0, 2.95, -1.5), v3(0, 0.35, -1)) * CFrame.Angles(math.rad(-90), 0, 0)
		shape:lathe(
			lamp,
			P(0.3, -0.3, 0.52, -0.3, 0.52, 0.25, 0.42, 0.35, 0.3, 0.35),
			6,
			{ color = Palette.steel, hollow = true, turn = 0 }
		)
		shape:lathe(lamp, P(0.32, -0.1, 0.32, 0.2), 6, { glow = true, turn = 0 })
		shape:plate(
			CFrame.new(0, 3.4, 0.2) * CFrame.Angles(0, math.rad(-90), 0),
			P(-1.6, -0.4, -1.2, 0.3, 0.3, 1.2, 3.2, 2.6, 1.9, 0.6, 1.2, -0.7),
			0.4,
			{ color = Palette.orange }
		)
		shape:scale(v3(1.14, 1.12, 1.14))
	end)
end
