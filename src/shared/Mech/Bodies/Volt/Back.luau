--!strict
-- A flat backpack with two nozzles and two pairs of long wings that stand like an X.

local Mech = script.Parent.Parent.Parent
local Palette = require(Mech.Palette).Volt
local Rig = require(Mech.Rig)
local Shape = require(Mech.Shape)
local Fin = require(script.Parent.Fin)

local P, along = Shape.P, Shape.along
local v2, v3 = Vector2.new, Vector3.new
local angles, rad = CFrame.Angles, math.rad

return function(rig: Rig.Rig)
	rig:add("Backpack", "Chest", CFrame.new(0, 4.8, 2), function(shape)
		shape:loft(CFrame.identity, {
			{ y = -3, w = 1.2, d = 0.9, z = 0.2 },
			{ y = -1.2, w = 3, d = 1.8, z = 0.6 },
			{ y = 1.4, w = 3.6, d = 2, z = 0.7 },
			{ y = 2.4, w = 2, d = 1.2, z = 0.4 },
		}, { color = Palette.deep, bands = { [2] = Palette.navy } })
		shape:plate(
			CFrame.new(0, 0.1, 1.75) * angles(0, rad(180), 0),
			P(-0.8, 2.2, 0, 1.7, 0.8, 2.2, 1.05, 0.6, 0.45, -2, 0, -4, -0.45, -2, -1.05, 0.6),
			0.45,
			{ color = Palette.orange, ridge = { v3(0, 1, 0.3), v3(0, -2.4, 0.4) } }
		)
		shape:both(function(side)
			local nozzle = along(v3(1.35, -1.1, 0.9), v3(0.25, -1, 0.45))
			side:lathe(nozzle, P(0.5, -0.4, 0.75, 0.2, 0.7, 0.9, 0.95, 1.9, 0.7, 1.9, 0.5, 1), 8, {
				color = Palette.iron,
				bands = { [3] = Palette.orange, [4] = Palette.steel, [5] = Palette.deep },
			})
			side:lathe(nozzle, P(0.6, 1.2, 0.6, 1.4), 8, { glow = true })
		end)
	end)

	-- An upper and a lower wing, and a thin antenna between the upper ones.
	for _, wing in
		{
			{ name = "Blade1", x = 1.5, y = 1.3, long = 15.5, up = 56, back = 24, flip = 1, wide = 1 },
			{ name = "Blade2", x = 0.8, y = 2, long = 10.5, up = 76, back = 50, flip = 1, wide = 0.42 },
			{ name = "Blade3", x = 1.5, y = -0.5, long = 13, up = -26, back = 26, flip = -1, wide = 1 },
		}
	do
		local joint = CFrame.new(wing.x, wing.y, 1.1) * angles(0, rad(-wing.back), 0) * angles(0, 0, rad(wing.up))
		rig:pair(wing.name, "Backpack", joint, function(shape)
			local l, h = wing.long, wing.flip * wing.wide
			shape:lathe(angles(rad(90), 0, 0), P(0.45, -0.45, 0.62, -0.3, 0.62, 0.3, 0.45, 0.45), 8, {
				color = Palette.steel,
			})
			Fin(
				shape,
				CFrame.identity,
				{
					{ 0, 0.5 * h, 0, -0.5 * h },
					{ l * 0.14, 1.35 * h, l * 0.12, -0.8 * h },
					{ l * 0.46, 1.3 * h, l * 0.5, -0.75 * h, 0.9 },
					{ l * 0.72, 1.65 * h, l * 0.78, 0.35 * h, 0.7 },
				},
				v2(l, 2.8 * h),
				{
					thick = 0.2 + 0.16 * wing.wide,
					heart = if wing.wide == 1 then { 1.4, 4.4 } else nil,
					light = { 1.7, 4.1 },
					lightWidth = 0.06 + 0.1 * wing.wide,
				}
			)
		end)
	end
end
