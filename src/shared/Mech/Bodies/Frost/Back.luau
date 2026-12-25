--!strict
-- The backpack: engine, two snow chutes and three pairs of long blades.

local Mech = script.Parent.Parent.Parent
local Palette = require(Mech.Palette).Frost
local Rig = require(Mech.Rig)
local Shape = require(Mech.Shape)

local P, facing = Shape.P, Shape.facing
local v2, v3 = Vector2.new, Vector3.new
local angles, rad = CFrame.Angles, math.rad

return function(rig: Rig.Rig)
	rig:add("Backpack", "Chest", CFrame.new(0, 5, 2.9), function(shape)
		shape:loft(CFrame.identity, {
			{ y = -3, w = 3.4, d = 1.6, z = 0.4 },
			{ y = -1.6, w = 5.4, d = 2.8, z = 0.8 },
			{ y = 1.6, w = 6, d = 3.2, z = 1 },
			{ y = 2.8, w = 4.4, d = 2, z = 0.7 },
		}, { color = Palette.deep, bands = { [2] = Palette.navy } })
		shape:plate(
			CFrame.new(0, 0.1, 2.65) * angles(0, rad(180), 0),
			P(-1.5, 1.8, 1.5, 1.8, 1.9, 0.2, 0.9, -2.4, -0.9, -2.4, -1.9, 0.2),
			0.5,
			{
				color = Palette.orange,
				ridge = { v3(0, 1.1, 0.2), v3(0, -1.2, 0.45) },
			}
		)
		for i = 0, 2 do
			shape:plate(
				CFrame.new(0, 0.9 - i * 0.7, 3.2) * angles(0, rad(180), 0),
				P(-0.8 + i * 0.12, 0.14, 0.8 - i * 0.12, 0.14, 0.7 - i * 0.12, -0.14, -0.7 + i * 0.12, -0.14),
				0.3,
				{
					glow = true,
				}
			)
		end
	end)

	-- Chutes: square pipes that bend outwards, with light in the mouth.
	rig:pair("Chute", "Backpack", CFrame.new(1.7, 2.2, 1.2), function(shape)
		local square = P(-0.7, 1, 0.7, 1, 1, 0.7, 1, -0.7, 0.7, -1, -0.7, -1, -1, -0.7, -1, 0.7)
		shape:tube(
			CFrame.identity,
			{ v3(0, -0.8, 0), v3(0.1, 1, 0.1), v3(0.35, 2.6, 0), v3(0.8, 3.9, -0.5), v3(1.4, 4.7, -1.4) },
			{ v2(0.8, 0.8), v2(0.85, 0.85), v2(0.85, 0.85), v2(0.95, 0.95), v2(1.15, 1.1) },
			v3(0, 0, 1),
			{ color = Palette.navy, bands = { [1] = Palette.iron, [4] = Palette.orange } },
			square
		)
		local mouth = v3(0.6, 0.8, -0.9)
		local opening = facing(v3(1.4, 4.7, -1.4) + mouth.Unit * 0.05, mouth)
		shape:plate(opening, P(-0.8, 0.8, 0.8, 0.8, 0.8, -0.8, -0.8, -0.8), 0.2, { color = Palette.deep, bevel = 0 })
		for i = -1, 1 do
			shape:plate(
				opening * CFrame.new(0, i * 0.5, -0.1),
				P(-0.65, 0.09, 0.65, 0.09, 0.65, -0.09, -0.65, -0.09),
				0.14,
				{ glow = true }
			)
		end
	end)

	for i, blade in
		{
			{ y = 1.9, long = 12.5, up = 57, back = 14 },
			{ y = 0.6, long = 10.5, up = 31, back = 20 },
			{ y = -0.9, long = 8, up = 4, back = 26 },
		}
	do
		local joint = CFrame.new(2.5, blade.y, 1.7) * angles(0, rad(-blade.back), 0) * angles(0, 0, rad(blade.up))
		rig:pair("Blade" .. i, "Backpack", joint, function(shape)
			local l = blade.long
			shape:lathe(
				CFrame.Angles(rad(90), 0, 0),
				P(0.6, -0.55, 0.8, -0.35, 0.8, 0.35, 0.6, 0.55),
				8,
				{ color = Palette.steel }
			)
			shape:plate(
				CFrame.identity,
				P(
					0,
					0.5,
					l * 0.18,
					1.15,
					l * 0.6,
					1.25,
					l,
					2.3,
					l * 0.86,
					0.5,
					l * 0.72,
					0.25,
					l * 0.68,
					-0.35,
					l * 0.48,
					-0.2,
					l * 0.44,
					-0.85,
					l * 0.14,
					-0.7,
					0,
					-0.5
				),
				0.42,
				{ color = Palette.orange, bevel = 0.12 }
			)
			shape:plate(
				CFrame.identity,
				P(
					l * 0.06,
					0.35,
					l * 0.2,
					0.75,
					l * 0.6,
					0.85,
					l * 0.82,
					1.3,
					l * 0.7,
					0.55,
					l * 0.46,
					0.1,
					l * 0.4,
					-0.45,
					l * 0.15,
					-0.35
				),
				0.72,
				{ color = Palette.navy, bevel = 0.14 }
			)
			for _, z in { -0.36, 0.36 } do
				shape:plate(
					CFrame.new(0, 0, z),
					P(l * 0.16, 0.25, l * 0.22, 0.42, l * 0.58, 0.52, l * 0.52, 0.32, l * 0.2, 0.12),
					0.16,
					{ glow = true }
				)
			end
		end)
	end
end
