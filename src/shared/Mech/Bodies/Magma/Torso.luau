--!strict
-- Hips, waist and the hunched chest with the furnace.

local Mech = script.Parent.Parent.Parent
local Palette = require(Mech.Palette).Magma
local Rig = require(Mech.Rig)
local Shape = require(Mech.Shape)
local Rock = require(script.Parent.Rock)

local P, facing, along = Shape.P, Shape.facing, Shape.along
local v2, v3 = Vector2.new, Vector3.new
local angles, rad = CFrame.Angles, math.rad

local FURNACE = facing(v3(0, 4.45, -4.2), v3(0, 0.06, -1))

-- A round door: the ring with its bolts, fire behind a grate of thick bars.
local function furnace(shape: Shape.Shape)
	local flat = FURNACE * angles(rad(-90), 0, 0)
	shape:lathe(flat, P(2.15, -1.1, 3.15, -1.1, 3.15, 0.25, 2.85, 0.7, 2.3, 0.7, 2.15, 0.45), 14, {
		color = Palette.iron,
		hollow = true,
		bands = { [2] = Palette.steel, [3] = Palette.steel, [4] = Palette.iron, [5] = Palette.deep },
	})
	shape:lathe(flat, P(2.2, -0.45, 2.2, 0.24), 14, { glow = true })
	for i = -2, 2 do
		local x = i * 0.82
		local tall = math.sqrt(2.25 ^ 2 - x ^ 2)
		shape:plate(
			FURNACE * CFrame.new(x, 0, -0.36),
			P(-0.15, tall, 0.15, tall, 0.15, -tall, -0.15, -tall),
			0.28,
			{ color = Palette.rust, bevel = 0.08, line = 0.05 }
		)
	end
	shape:plate(FURNACE * CFrame.new(0, 0, -0.42), P(-2.2, 0.2, 2.2, 0.2, 2.2, -0.2, -2.2, -0.2), 0.4, {
		color = Palette.iron,
		bevel = 0.1,
		line = 0.05,
	})
	local bolts = {}
	for i = 0, 7 do
		local angle = rad(45 * i + 22.5)
		bolts[i + 1] = v2(math.cos(angle), math.sin(angle)) * 2.6
	end
	Rock.rivets(shape, FURNACE * CFrame.new(0, 0, -0.68), bolts, 0.24)
	-- Hinges on the left, the latch on the right.
	for _, y in { -1.1, 1.1 } do
		shape:box(FURNACE * CFrame.new(-3, y, -0.25), v3(1.1, 0.7, 0.8), { color = Palette.steel })
	end
	shape:box(FURNACE * CFrame.new(3.05, 0, -0.3), v3(0.9, 1.7, 0.8), { color = Palette.steel })
end

return function(rig: Rig.Rig)
	rig:add("Hips", nil, CFrame.new(0, 15.35, 0), function(shape)
		shape:loft(CFrame.identity, {
			{ y = -2.3, w = 2.4, d = 2.6 },
			{ y = -0.9, w = 6, d = 4.2 },
			{ y = 0.9, w = 7.6, d = 4.8 },
			{ y = 1.7, w = 5.8, d = 3.8 },
		}, { color = Rock.RED, bands = { [1] = Palette.deep } })
		for _, turn in { 0, 180 } do
			local side = angles(0, rad(turn), 0)
			local belt = side * CFrame.new(0, 0.95, -2.5)
			shape:plate(belt, P(-3, 0.75, 3, 0.75, 2.6, -0.55, -2.6, -0.55), 0.6, { color = Palette.iron })
			Rock.rivets(shape, belt * CFrame.new(0, 0, -0.3), { v2(-2.2, 0.15), v2(2.2, 0.15) }, 0.22)
			Rock.plate(
				shape,
				side * CFrame.new(0, -1.35, -2.5) * angles(rad(-7), 0, 0),
				P(-1.9, 1.7, 1.9, 1.7, 1.75, -1.1, 0.85, -2.5, -0.85, -2.5, -1.75, -1.1),
				0.75,
				{ { -1.9, 1, 1.4, -1.8 }, { 0.2, 0, 1.6, 1.2 } }
			)
		end
		-- The buckle: a small burner.
		local buckle = facing(v3(0, 0.95, -2.95), v3(0, 0, -1)) * angles(rad(-90), 0, 0)
		shape:lathe(buckle, P(0.62, -0.2, 1.05, -0.2, 1.05, 0.2, 0.85, 0.4, 0.62, 0.4), 8, {
			color = Palette.steel,
			hollow = true,
		})
		shape:lathe(buckle, P(0.65, -0.1, 0.65, 0.12), 8, { glow = true })
		shape:both(function(side)
			Rock.hub(side, v3(4.4, -0.9, 0), 1.65, 2)
		end)
	end)

	-- Slabs that hang over the thighs.
	rig:pair(
		"Skirt",
		"Hips",
		CFrame.new(4.1, 1.2, -2.2) * angles(0, rad(-30), 0) * angles(rad(12), 0, rad(8)),
		function(shape)
			shape:plate(
				CFrame.new(0, -1.2, 0.1),
				P(-1.7, 1.6, 1.9, 1.6, 2.2, -1.8, 1.5, -3, -1.1, -3, -1.9, -1.8),
				0.4,
				{
					color = Palette.deep,
				}
			)
			Rock.plate(
				shape,
				CFrame.new(0, -1.05, -0.4),
				P(-1.5, 1.5, 1.7, 1.5, 1.95, -1.4, 1.2, -2.5, -0.9, -2.5, -1.65, -1.4),
				0.65,
				{ { -1.5, -0.9, 1.7, 0.9 }, { 0, 0, 0.9, -2.4 } }
			)
		end
	)
	rig:pair(
		"HipGuard",
		"Hips",
		CFrame.new(5.5, 1.2, 0.6) * angles(0, rad(-98), 0) * angles(rad(15), 0, 0),
		function(shape)
			shape:plate(
				CFrame.new(0, -1, -0.3),
				P(-2, 1.6, 2, 1.6, 2.3, -1.2, 1.4, -2.7, -1.4, -2.7, -2.3, -1.2),
				0.7,
				{
					color = Rock.RED,
					ridge = { v3(0, 0.9, 0.2), v3(0, -1.6, 0.4) },
					bevel = 0.25,
				}
			)
			shape:plate(CFrame.new(0, 0.3, -0.78), P(-1.2, 0.18, 1.2, 0.18, 1, -0.18, -1, -0.18), 0.3, { glow = true })
		end
	)

	-- Rings with fire in the grooves between them.
	rig:add("Waist", "Hips", CFrame.new(0, 1.6, 0), function(shape)
		for i = 0, 2 do
			shape:loft(CFrame.new(0, i * 0.8, 0), {
				{ y = 0, w = 4.5, d = 3.4 },
				{ y = 0.18, w = 5.2, d = 4 },
				{ y = 0.56, w = 5.2, d = 4 },
				{ y = 0.74, w = 4.5, d = 3.4 },
			}, { color = if i == 1 then Palette.steel else Palette.iron })
		end
		shape:loft(CFrame.identity, { { y = 0.3, w = 4.7, d = 3.6 }, { y = 2, w = 4.7, d = 3.6 } }, { glow = true })
		shape:both(function(side)
			local rod = along(v3(2.6, -0.2, -1), v3(0.2, 1, -0.05))
			side:lathe(rod, P(0.4, 0, 0.4, 1.6), 8, { color = Palette.rust })
			side:lathe(rod, P(0.24, 1.6, 0.24, 2.9), 8, { color = Palette.steel })
		end)
	end)

	rig:add("Chest", "Waist", CFrame.new(0, 1.9, 0.3) * angles(rad(-13), 0, 0), function(shape)
		shape:loft(CFrame.identity, {
			{ y = 0, w = 6, d = 4.4 },
			{ y = 1.9, w = 9.2, d = 6.4 },
			{ y = 4.8, w = 12.8, d = 7.8 },
			{ y = 7.3, w = 12.6, d = 7.2 },
			{ y = 9.1, w = 8.8, d = 5, z = 0.8 },
		}, { color = Rock.RED, bands = { [1] = Palette.deep } })
		-- The hump, higher than the head in front of it.
		shape:loft(CFrame.identity, {
			{ y = 7, w = 10, d = 4.8, z = 2 },
			{ y = 9.6, w = 9.8, d = 5.2, z = 2.1 },
			{ y = 11.8, w = 7, d = 4.4, z = 1.9 },
			{ y = 12.8, w = 3.8, d = 2.6, z = 1.8 },
		}, { color = Rock.BLACK })
		furnace(shape)

		shape:both(function(side)
			-- Breast plates.
			Rock.plate(
				side,
				facing(v3(4.75, 6.2, -3.2), v3(0.6, 0.22, -1)),
				P(-2.7, 1.5, 0.6, 2.2, 2.4, 1.4, 2.8, -0.6, 1.4, -2.2, -0.9, -1.9, -1.9, -0.4),
				1,
				{ { -1.7, 1.6, 0.3, -2.1 }, { -0.5, 0.5, 2.8, 0.9 } },
				Rock.RED
			)
			-- Ribs beside the furnace, bent iron with fire between them.
			for i = 0, 1 do
				local rib = facing(v3(3.35 - i * 0.55, 2.45 - i * 1.15, -2.75 + i * 0.45), v3(0.6, -0.3, -1))
				side:plate(rib, P(-1.5, 0.35, 1.9, 1, 2.1, 0.1, 1.7, -0.35, -1.3, -0.6), 0.7, {
					color = if i == 0 then Palette.iron else Palette.rust,
				})
				side:plate(rib * CFrame.new(0.1, -0.55, 0.05), P(-1.3, 0.1, 1.7, 0.45, 1.7, -0.05, -1.3, -0.45), 0.4, {
					glow = true,
				})
			end
			-- Vents under the arms.
			side:plate(
				facing(v3(5.7, 3.4, 0.3), v3(1, -0.5, 0)),
				P(-1.7, 1.1, 1.7, 1.1, 1.3, -1.3, -1.3, -1.3),
				0.5,
				{ color = Palette.iron }
			)
			for i = 0, 1 do
				side:plate(
					facing(v3(5.97 - i * 0.4, 3.75 - i * 0.8, 0.3), v3(1, -0.5, 0)),
					P(-1.1, 0.16, 1.1, 0.16, 1, -0.16, -1, -0.16),
					0.3,
					{ glow = true }
				)
			end
			side:lathe(along(v3(5.8, 6.9, -0.3), Vector3.xAxis), P(2.1, 0, 2.1, 0.8, 1.7, 1.2, 1.7, 1.7), 10, {
				color = Palette.iron,
				bands = { [2] = Palette.steel },
			})
			-- Cracks and crags on the hump.
			Rock.vein(
				side,
				facing(v3(4.25, 10.7, 2), v3(1, 0.64, 0)),
				{ v2(-1.4, 0.7), v2(-0.6, 0.1), v2(0.1, 0.5), v2(0.8, -0.3), v2(1.5, 0) },
				0.3
			)
			for i, crag in { { x = 3.3, z = 0.5, tall = 1.9 }, { x = 3.9, z = 2.4, tall = 2.3 } } do
				side:loft(along(v3(crag.x, 10.6, crag.z), v3(0.5, 1, 0.25)), {
					{ y = -0.4, w = 1.7, d = 1.9 },
					{ y = crag.tall * 0.55, w = 1.3, d = 1.4, x = 0.1 },
					{ y = crag.tall, w = 0.5, d = 0.4, x = 0.2 + i * 0.05 },
				}, { color = Palette.rust })
			end
		end)
		-- The belly under the furnace.
		shape:plate(
			facing(v3(0, 0.75, -2.65), v3(0, -0.35, -1)),
			P(-1.7, 0.9, 1.7, 0.9, 1.3, -0.9, -1.3, -0.9),
			0.6,
			{ color = Palette.steel }
		)
		-- The neck.
		shape:lathe(along(v3(0, 7.6, -1.6), v3(0, 0.6, -1)), P(1.7, 0, 1.7, 0.8, 1.3, 1, 1.3, 1.8), 8, {
			color = Palette.iron,
		})
	end)
end
