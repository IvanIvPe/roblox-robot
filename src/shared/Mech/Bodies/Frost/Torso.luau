--!strict
-- Hips, waist and chest with the snowflake reactor.

local Mech = script.Parent.Parent.Parent
local Palette = require(Mech.Palette).Frost
local Rig = require(Mech.Rig)
local Shape = require(Mech.Shape)

local P, facing, along = Shape.P, Shape.facing, Shape.along
local angles, rad = CFrame.Angles, math.rad

-- A round joint lying on its side, with a glowing ring on the outside.
local function hub(shape: Shape.Shape, position: Vector3, radius: number, width: number)
	local frame = along(position, Vector3.xAxis)
	local w = width / 2
	shape:lathe(frame, P(radius * 0.8, -w, radius, -w + 0.2, radius, w - 0.2, radius * 0.8, w), 10, {
		color = Palette.iron,
		bands = { [1] = Palette.steel, [3] = Palette.steel },
	})
	shape:lathe(frame, P(radius * 0.62, w - 0.1, radius * 0.62, w + 0.06), 10, { glow = true })
	shape:lathe(frame, P(radius * 0.42, w, radius * 0.42, w + 0.14, 0, w + 0.24), 10, { color = Palette.steel })
end

return function(rig: Rig.Rig)
	rig:add("Hips", nil, CFrame.new(0, 16.4, 0), function(shape)
		shape:loft(CFrame.identity, {
			{ y = -2.4, w = 1.8, d = 2 },
			{ y = -0.9, w = 4.6, d = 3.4 },
			{ y = 0.9, w = 5.6, d = 3.8 },
			{ y = 1.7, w = 4.2, d = 3 },
		}, { color = Palette.navy })
		-- The belt and the pointed plate in front.
		shape:plate(CFrame.new(0, 0.95, -2.05), P(-2.7, 0.75, 2.7, 0.75, 2.2, -0.45, -2.2, -0.45), 0.5, {
			color = Palette.steel,
		})
		shape:plate(
			CFrame.new(0, 0, -2.45) * angles(rad(-6), 0, 0),
			P(-1.6, 1.3, 1.6, 1.3, 1.9, 0.3, 0.9, -1.9, 0, -3.9, -0.9, -1.9, -1.9, 0.3),
			0.7,
			{ color = Palette.orange, ridge = { Vector3.new(0, 0.9, 0.35), Vector3.new(0, -2.6, 0.7) } }
		)
		shape:plate(
			CFrame.new(0, 0.95, -3) * angles(rad(-6), 0, 0),
			P(-0.75, 0.55, 0.75, 0.55, 0.5, -0.15, 0, -0.5, -0.5, -0.15),
			0.5,
			{
				color = Palette.steel,
			}
		)
		shape:plate(
			CFrame.new(0, 0, 2.3) * angles(0, rad(180), 0),
			P(-1.6, 1.2, 1.6, 1.2, 1.2, -1, 0, -2.6, -1.2, -1),
			0.7,
			{
				color = Palette.orange,
				ridge = { Vector3.new(0, 0.9, 0.2), Vector3.new(0, -1.6, 0.5) },
			}
		)
		shape:both(function(side)
			hub(side, Vector3.new(3.6, -0.8, 0), 1.45, 1.8)
		end)
	end)

	-- Shields that hang over the thighs: kite shaped, a dark one under an orange one.
	rig:pair(
		"Skirt",
		"Hips",
		CFrame.new(3.4, 1.2, -1.7) * angles(0, rad(-30), 0) * angles(rad(13), 0, rad(9)),
		function(shape)
			shape:plate(
				CFrame.new(0.1, -1.5, -0.15),
				P(-1.5, 1.7, 1.7, 1.9, 2.3, 0.2, 1.3, -2.6, 0.5, -4.9, -0.7, -2.6, -1.7, 0),
				0.4,
				{
					color = Palette.navy,
				}
			)
			shape:plate(
				CFrame.new(0, -1.4, -0.6),
				P(-1.1, 1.6, 1.4, 1.8, 1.8, 0.3, 0.9, -2, 0.35, -3.9, -0.4, -2, -1.2, 0.1),
				0.55,
				{
					color = Palette.orange,
					ridge = { Vector3.new(0.2, 1.1, 0.25), Vector3.new(0.3, -2.4, 0.6) },
				}
			)
			shape:plate(
				CFrame.new(0.15, -4.75, -0.42),
				P(-0.12, 0.7, 0.32, 0.7, 0.42, -0.7, 0.3, -1.1),
				0.24,
				{ glow = true }
			)
		end
	)
	rig:pair(
		"HipGuard",
		"Hips",
		CFrame.new(4.6, 1.1, 0.5) * angles(0, rad(-98), 0) * angles(rad(16), 0, 0),
		function(shape)
			shape:plate(
				CFrame.new(0, -1.5, -0.3),
				P(-1.8, 1.7, 1.7, 2.1, 2.3, 0.1, 1.2, -1.9, 0.2, -4.4, -1.1, -2.1, -2.2, -0.2),
				0.6,
				{
					color = Palette.navy,
					ridge = { Vector3.new(0, 1, 0.3), Vector3.new(0.1, -2.6, 0.55) },
					edge = Palette.orange,
					bevel = 0.34,
				}
			)
			shape:plate(CFrame.new(0, -0.2, -1), P(-0.9, 0.22, 1, 0.34, 0.8, 0.06, -0.7, -0.04), 0.25, { glow = true })
		end
	)
	rig:add("Waist", "Hips", CFrame.new(0, 1.6, 0), function(shape)
		for i = 0, 2 do
			local w = 3.7 - i * 0.25
			shape:loft(CFrame.new(0, i * 0.78, 0), {
				{ y = 0, w = w - 0.5, d = w - 1 },
				{ y = 0.18, w = w, d = w - 0.5 },
				{ y = 0.52, w = w, d = w - 0.5 },
				{ y = 0.72, w = w - 0.5, d = w - 1 },
			}, { color = if i == 1 then Palette.steel else Palette.iron })
		end
		shape:both(function(side)
			-- Hydraulic rods.
			local rod = along(Vector3.new(1.9, -0.2, -0.9), Vector3.new(0.25, 1, -0.1))
			side:lathe(rod, P(0.3, 0, 0.3, 1.5), 8, { color = Palette.deep })
			side:lathe(rod, P(0.17, 1.5, 0.17, 2.9), 8, { color = Palette.steel })
		end)
	end)

	rig:add("Chest", "Waist", CFrame.new(0, 1.75, 0) * angles(rad(-3), 0, 0), function(shape)
		shape:loft(CFrame.identity, {
			{ y = 0, w = 4.4, d = 3.4 },
			{ y = 2.2, w = 7, d = 4.8 },
			{ y = 5.2, w = 10, d = 6 },
			{ y = 7.2, w = 9.2, d = 5.4 },
			{ y = 8.3, w = 5, d = 3.6 },
		}, { color = Palette.navy, bands = { [1] = Palette.deep } })

		shape:both(function(side)
			-- Breast plates: one fold across, so that the upper half catches the light and the lower half lies in shade.
			local breast = facing(Vector3.new(2.7, 5.45, -3.05), Vector3.new(0.38, 0.1, -1))
			side:plate(
				breast * CFrame.new(0.05, -0.3, 0.2),
				P(-2, 1.2, 0, 2.1, 3.9, 2.9, 4.3, 1.2, 3.1, -1.9, 0.6, -3.3, -2, -1.6),
				0.8,
				{ color = Palette.deep }
			)
			side:plate(breast, P(-1.75, 1.15, 0, 1.9, 3.5, 2.7, 3.9, 1.3, 2.7, -1, 0.6, -2.3, -1.75, -0.9), 1.1, {
				color = Palette.orange,
				ridge = { Vector3.new(-1.1, 0, 0.35), Vector3.new(2.9, 1, 0.85) },
				bevel = 0.2,
			})
			side:plate(
				breast * CFrame.new(0.9, -1.35, -0.72) * angles(rad(-14), 0, rad(24)),
				P(-0.85, 0.1, 1.1, 0.14, 0.9, -0.1, -0.7, -0.12),
				0.3,
				{ glow = true }
			)
			-- Ribs like a stack of snow shovels, ice light between them.
			for i = 0, 2 do
				local width = 3.3 - i * 0.55
				local y = 2.75 - i * 1.05
				local rib = facing(Vector3.new(0.25, y, -3 + i * 0.42), Vector3.new(0.34, -0.12, -1))
				side:plate(rib, P(0, -0.15, width, 1.05, width + 0.25, 0.35, width - 0.4, -0.05, 0, -1.05), 0.7, {
					color = if i == 1 then Palette.orange else Palette.rust,
				})
				if i < 2 then
					side:plate(
						rib * CFrame.new(0.2, -0.98, 0.28),
						P(0, -0.1, width - 0.7, 0.8, width - 0.7, 0.52, 0, -0.42),
						0.3,
						{
							glow = true,
						}
					)
				end
			end

			-- High collar.
			side:plate(
				facing(Vector3.new(2, 8.3, -1.9), Vector3.new(0.5, 0.55, -1)),
				P(-1.5, -0.9, 1.7, -1.1, 2.7, 0.5, 2.5, 2.2, 0.9, 1, -0.9, 0.5),
				0.55,
				{
					color = Palette.orange,
					ridge = { Vector3.new(-0.6, -0.4, 0.15), Vector3.new(1.9, 1, 0.4) },
				}
			)
			side:plate(
				facing(Vector3.new(2.7, 8, 0.6), Vector3.new(1, 0.7, 0.1)),
				P(-2, -0.9, 2, -0.9, 1.6, 1, 0, 1.6, -1.7, 1.1),
				0.5,
				{
					color = Palette.navy,
				}
			)
			-- Vents under the arms.
			side:plate(
				facing(Vector3.new(4.55, 3.6, 0), Vector3.new(1, -0.25, 0)),
				P(-1.5, 1.1, 1.5, 1.1, 1.1, -1.4, -1.1, -1.4),
				0.5,
				{
					color = Palette.iron,
				}
			)
			for i = 0, 2 do
				side:plate(
					facing(Vector3.new(4.75 - i * 0.17, 4.15 - i * 0.65, 0), Vector3.new(1, -0.25, 0)),
					P(-1, 0.13, 1, 0.13, 0.9, -0.13, -0.9, -0.13),
					0.3,
					{
						glow = true,
					}
				)
			end
			-- Shoulder sockets.
			side:lathe(along(Vector3.new(4.3, 6.2, 0), Vector3.xAxis), P(1.9, 0, 1.9, 0.7, 1.5, 1, 1.5, 1.4), 10, {
				color = Palette.iron,
				bands = { [2] = Palette.steel },
			})
		end)

		-- The reactor: a hexagon of ice light with a dark snowflake in front of it.
		local core = facing(Vector3.new(0, 4.75, -3.55), Vector3.new(0, 0.08, -1))
		local flat = core * angles(rad(-90), 0, 0)
		shape:lathe(flat, P(1.2, -0.7, 1.75, -0.7, 1.75, 0.35, 1.5, 0.6, 1.2, 0.6), 6, {
			color = Palette.steel,
			hollow = true,
			turn = 0,
			bands = { [2] = Palette.iron, [4] = Palette.snow },
		})
		shape:lathe(flat, P(1.2, -0.2, 1.2, 0.15), 6, { glow = true, turn = 0 })
		for i = 0, 5 do
			local arm = core * angles(0, 0, rad(60 * i))
			shape:plate(
				arm * CFrame.new(0, 0.55, -0.22),
				P(-0.075, -0.55, 0.075, -0.55, 0.075, 0.6, -0.075, 0.6),
				0.14,
				{
					color = Palette.deep,
					bevel = 0,
					line = 0,
				}
			)
			for _, s in { -1, 1 } do
				shape:plate(
					arm * CFrame.new(0, 0.62, -0.22) * angles(0, 0, rad(-52 * s)),
					P(-0.06, 0, 0.06, 0, 0.06, 0.4, -0.06, 0.4),
					0.14,
					{ color = Palette.deep, bevel = 0, line = 0 }
				)
			end
		end

		shape:lathe(CFrame.new(0, 8, -0.3), P(1.25, 0, 1.25, 0.5, 0.95, 0.7, 0.95, 1.4), 8, { color = Palette.iron })
	end)
end
