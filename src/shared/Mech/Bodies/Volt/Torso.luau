--!strict
-- Hips, a thin waist and a chest like a wedge, with a lightning bolt for a reactor.

local Mech = script.Parent.Parent.Parent
local Palette = require(Mech.Palette).Volt
local Rig = require(Mech.Rig)
local Shape = require(Mech.Shape)
local Fin = require(script.Parent.Fin)

local P, facing, along = Shape.P, Shape.facing, Shape.along
local v2, v3 = Vector2.new, Vector3.new
local angles, rad = CFrame.Angles, math.rad

return function(rig: Rig.Rig)
	rig:add("Hips", nil, CFrame.new(0, 18.4, 0), function(shape)
		shape:loft(CFrame.identity, {
			{ y = -2.3, w = 1.1, d = 1.4 },
			{ y = -0.8, w = 3.2, d = 2.7 },
			{ y = 0.8, w = 3.8, d = 2.9 },
			{ y = 1.6, w = 2.5, d = 2.1 },
		}, { color = Palette.navy, bands = { [1] = Palette.deep } })
		-- A long dagger in front, a shorter one behind.
		shape:plate(
			CFrame.new(0, 0.1, -1.85) * angles(rad(-5), 0, 0),
			P(-1.15, 1.3, 0, 0.8, 1.15, 1.3, 1.3, 0.2, 0.55, -2.4, 0, -5.4, -0.55, -2.4, -1.3, 0.2),
			0.55,
			{ color = Palette.orange, ridge = { v3(0, 0.4, 0.4), v3(0, -3.6, 0.45) } }
		)
		shape:plate(
			CFrame.new(0, 0.95, -2.25) * angles(rad(-5), 0, 0),
			P(-0.5, 0.35, 0, 0.15, 0.5, 0.35, 0, -0.75),
			0.5,
			{ glow = true }
		)
		shape:plate(
			CFrame.new(0, 0.1, 1.7) * angles(0, rad(180), 0) * angles(rad(8), 0, 0),
			P(-1.2, 1.2, 1.2, 1.2, 1.1, -0.4, 0, -4.2, -1.1, -0.4),
			0.55,
			{ color = Palette.orange, ridge = { v3(0, 0.6, 0.2), v3(0, -2.4, 0.5) } }
		)
		shape:both(function(side)
			local hub = along(v3(2.6, -0.8, 0), Vector3.xAxis)
			side:lathe(hub, P(0.9, -0.8, 1.1, -0.6, 1.1, 0.6, 0.9, 0.8), 10, {
				color = Palette.iron,
				bands = { [1] = Palette.steel, [3] = Palette.steel },
			})
		end)
	end)

	-- Narrow kites in front of the thighs, and long fins beside them that sweep back.
	rig:pair(
		"Skirt",
		"Hips",
		CFrame.new(2.2, 1.2, -1.45) * angles(0, rad(-34), 0) * angles(rad(16), 0, rad(14)),
		function(shape)
			shape:plate(
				CFrame.new(0.1, -1.4, -0.1),
				P(-0.9, 1.4, 1, 1.7, 1.55, 0.2, 0.8, -2.1, 0.35, -3.6, -0.4, -1.9, -1.05, 0),
				0.4,
				{ color = Palette.navy }
			)
			shape:plate(
				CFrame.new(0.05, -1.3, -0.45),
				P(-0.6, 1.3, 0.8, 1.6, 1.15, 0.3, 0.6, -1.6, 0.25, -2.9, -0.25, -1.5, -0.75, 0.1),
				0.45,
				{ color = Palette.orange, ridge = { v3(0.2, 0.9, 0.2), v3(0.2, -1.9, 0.4) } }
			)
		end
	)
	rig:pair(
		"HipGuard",
		"Hips",
		CFrame.new(3.35, 1.1, 0.5) * angles(0, rad(-100), 0) * angles(rad(15), 0, 0),
		function(shape)
			Fin(shape, CFrame.new(0, -1.4, -0.25), {
				{ -1.1, 1.5, 0.9, 1.9, 0.8 },
				{ -1.1, -0.2, 1.75, 0.4 },
				{ 0.5, -2.8, 2.3, -2.2, 0.9 },
			}, v2(3.9, -6.6), { thick = 0.45, light = { 1.3, 2.9 } })
		end
	)

	rig:add("Waist", "Hips", CFrame.new(0, 1.5, 0), function(shape)
		for i = 0, 2 do
			local w = 2.3 - i * 0.1
			shape:loft(CFrame.new(0, i * 0.8, 0), {
				{ y = 0, w = w - 0.5, d = w - 0.7 },
				{ y = 0.18, w = w, d = w - 0.2 },
				{ y = 0.5, w = w, d = w - 0.2 },
				{ y = 0.7, w = w - 0.5, d = w - 0.7 },
			}, { color = if i == 1 then Palette.steel else Palette.iron })
		end
		shape:both(function(side)
			local rod = along(v3(1.2, -0.3, 0.5), v3(0.2, 1, -0.05))
			side:lathe(rod, P(0.24, 0, 0.24, 1.4), 8, { color = Palette.deep })
			side:lathe(rod, P(0.14, 1.4, 0.14, 3), 8, { color = Palette.steel })
		end)
	end)

	rig:add("Chest", "Waist", CFrame.new(0, 1.9, 0) * angles(rad(-3), 0, 0), function(shape)
		shape:loft(CFrame.identity, {
			{ y = 0, w = 2.5, d = 2.2 },
			{ y = 1.7, w = 3.9, d = 3.2 },
			{ y = 4.7, w = 7.6, d = 4.4 },
			{ y = 6.6, w = 7.2, d = 4 },
			{ y = 7.7, w = 3.4, d = 2.7 },
		}, { color = Palette.navy, bands = { [1] = Palette.deep } })

		-- The reactor: a bolt of lightning in a dark frame that runs down to a point.
		local core = facing(v3(0, 4.35, -2.55), v3(0, -0.12, -1))
		shape:plate(
			core,
			P(-1.15, 2.5, 1.15, 2.5, 1.45, 0.7, 0.95, -2.3, 0, -4, -0.95, -2.3, -1.45, 0.7),
			0.9,
			{ color = Palette.deep, edge = Palette.steel, bevel = 0.2 }
		)
		shape:plate(
			core * CFrame.new(0, 0, -0.45),
			P(0.72, 2.15, -0.2, 2.15, -0.92, -0.35, -0.12, -0.35, -0.5, -3.1, 0.95, 0.5, 0.2, 0.5),
			0.4,
			{ glow = true }
		)

		shape:both(function(side)
			-- One big wedge on each side, that leaves the bolt free and points at the shoulder.
			local breast = facing(v3(2.5, 5.15, -2.6), v3(0.46, 0.1, -1))
			side:plate(
				breast * CFrame.new(0.05, -0.25, 0.25),
				P(-1.25, 1.9, 0.8, 2.7, 3.3, 2, 3.5, 0.2, 1.9, -1.8, -0.35, -4.3, -1.05, -1.4),
				0.7,
				{ color = Palette.navy }
			)
			side:plate(breast, P(-1.05, 1.75, 0.8, 2.45, 3, 1.85, 3.2, 0.5, 1.7, -1.2, -0.3, -3.5, -0.85, -1.1), 0.9, {
				color = Palette.orange,
				ridge = { v3(-0.15, -1.9, 0.35), v3(1.3, 0.9, 0.8) },
				bevel = 0.18,
			})
			side:plate(
				breast * CFrame.new(1.15, -1.75, -0.42) * angles(0, 0, rad(50)),
				P(-1.1, 0.12, 1.2, 0.14, 1, -0.12, -0.95, -0.12),
				0.3,
				{ glow = true }
			)
			-- Two thin ribs under it.
			for i = 0, 1 do
				side:plate(
					facing(v3(1.05 - i * 0.18, 1.55 - i * 0.95, -1.75 + i * 0.32), v3(0.55, -0.1, -1)),
					P(-0.35, -0.5, 1.5, 0.62, 1.6, 0.2, 1.1, -0.2, -0.35, -1.05),
					0.5,
					{ color = if i == 0 then Palette.orange else Palette.rust }
				)
			end
			-- A sharp collar that stands beside the head.
			side:plate(
				facing(v3(1.7, 7.7, -1.1), v3(0.6, 0.45, -1)),
				P(-1.2, -0.9, 1.3, -1.2, 2.1, -0.1, 2.4, 2.4, 0.9, 0.7, -0.8, 0.3),
				0.45,
				{ color = Palette.orange, ridge = { v3(-0.4, -0.4, 0.12), v3(1.6, 0.6, 0.3) } }
			)
			side:plate(
				facing(v3(2.1, 7.35, 0.7), v3(0.75, 0.9, 0.2)),
				P(-1.5, -0.8, 1.5, -0.8, 1.1, 0.8, -1.1, 0.8),
				0.4,
				{ color = Palette.navy }
			)
			-- Light on the flank.
			side:plate(
				facing(v3(2.95, 3.3, 0), v3(1, -0.62, 0)),
				P(-1.1, 1.3, 1.1, 1.3, 0.75, -1.5, -0.75, -1.5),
				0.4,
				{ color = Palette.iron }
			)
			for _, z in { -0.4, 0.4 } do
				side:plate(
					facing(v3(3.12, 3.22, z), v3(1, -0.62, 0)),
					P(-0.13, 0.95, 0.13, 0.95, 0.13, -1.1, -0.13, -1.1),
					0.26,
					{ glow = true }
				)
			end
			side:lathe(along(v3(3.1, 6.2, 0), Vector3.xAxis), P(1.4, 0, 1.4, 0.7, 1.05, 0.95, 1.05, 1.3), 10, {
				color = Palette.iron,
				bands = { [2] = Palette.steel },
			})
		end)
		shape:lathe(CFrame.new(0, 7.4, -0.3), P(0.85, 0, 0.85, 0.5, 0.65, 0.7, 0.65, 1.6), 8, { color = Palette.iron })
	end)
end
