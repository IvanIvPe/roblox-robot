--!strict
-- Upper arms, the big left fist, the boulders on the right shoulder and the furnace door on the left one.

local Mech = script.Parent.Parent.Parent
local Palette = require(Mech.Palette).Magma
local Rig = require(Mech.Rig)
local Shape = require(Mech.Shape)
local Rock = require(script.Parent.Rock)

local P, facing, along = Shape.P, Shape.facing, Shape.along
local v2, v3 = Vector2.new, Vector3.new
local angles, rad = CFrame.Angles, math.rad

-- The left hand is drawn small and made bigger.
local HAND = 1.32

local function upperArm(shape: Shape.Shape)
	shape:lathe(along(v3(-0.8, 0, 0), Vector3.xAxis), P(1.3, -0.6, 1.85, -0.2, 1.85, 1.6, 1.3, 2), 10, {
		color = Palette.iron,
		bands = { [2] = Palette.steel },
	})
	shape:loft(CFrame.identity, {
		{ y = -0.7, w = 2.2, d = 2.4 },
		{ y = -1.8, w = 3.1, d = 3.3 },
		{ y = -3.7, w = 2.9, d = 3.1 },
		{ y = -4.6, w = 2, d = 2.2 },
	}, { color = Rock.RED })
	shape:plate(
		facing(v3(0, -2.7, -1.65), v3(0, 0, -1)),
		P(-1, 1, 1, 1, 1.15, -0.5, 0.7, -1.3, -0.7, -1.3, -1.15, -0.5),
		0.5,
		{ color = Rock.BLACK, peak = v3(0, 0, 0.25) }
	)
	Rock.hub(shape, v3(0, -5.2, 0), 1.2, 2.7)
end

-- One layer of the shoulder: a thick slab that bends over it from the neck outwards, broken open on the outside.
local function boulder(shape: Shape.Shape, size: number, depth: number, color: Color3)
	local outline =
		P(-1.9, 0.9, -0.6, 1.9, 1.5, 2, 3.1, 1, 3.9, -0.6, 3.8, -2.1, 2.7, -1.9, 2.3, -0.7, 1, 0.3, -1.7, 0.1)
	for i, p in outline do
		outline[i] = p * size
	end
	shape:plate(CFrame.identity, outline, depth, {
		color = color,
		side = color,
		bevel = 0.4,
		sides = { [6] = Palette.deep, [7] = Palette.deep, [8] = Palette.deep, [9] = Palette.deep },
	})
	-- Lava on the front and on the back.
	for _, s in { -1, 1 } do
		local front = CFrame.new(0, 0, (depth / 2 + 0.02) * s) * angles(0, if s < 0 then 0 else math.pi, 0)
		local points = {
			v2(-0.9, 1.1),
			v2(0, 0.95),
			v2(0.5, 1.4),
			v2(1.4, 0.85),
			v2(2, 0.95),
			v2(2.7, -0.1),
			v2(3.2, -1.3),
		}
		for i, p in points do
			points[i] = v2(p.X * -s, p.Y) * size
		end
		Rock.vein(shape, front, points, 0.34)
	end
	-- Loose pieces on the three outer faces.
	for i = 3, 5 do
		local a, b = outline[i], outline[i + 1]
		local way = b - a
		local out = v3(-way.Y, way.X, 0).Unit
		out *= if out.X < 0 then -1 else 1
		local center = v3((a.X + b.X) / 2, (a.Y + b.Y) / 2, 0) + out * 0.12
		local w, h = depth * 0.42, way.Magnitude * 0.42
		local shift = (i - 4) * depth * 0.1
		Rock.plate(
			shape,
			facing(center, out, v3(-way.X, -way.Y, 0).Unit),
			P(-w, h * 0.8, -w * 0.8, h, w * 0.85, h, w, h * 0.6, w * 0.95, -h, -w * 0.9, -h),
			0.45,
			{ { shift - 0.3, h, shift + 0.4, -h } },
			color
		)
	end
end

local function door(shape: Shape.Shape)
	local frame = facing(v3(-2.5, -0.95, 0), v3(-1, 0.1, 0))
	local outline = P(-2.2, 3.9, 2.2, 3.9, 3.5, 2.7, 3.5, -2.7, 2.2, -4, -2.2, -4, -3.5, -2.7, -3.5, 2.7)
	shape:plate(frame, outline, 1, { color = Palette.iron, bevel = 0.3 })
	-- The inside, for the times when it is held up.
	shape:plate(
		frame * CFrame.new(0, 0, 0.6) * angles(0, math.pi, 0),
		P(-1.8, 3.2, 1.8, 3.2, 2.8, 2.2, 2.8, -2.2, 1.8, -3.3, -1.8, -3.3, -2.8, -2.2, -2.8, 2.2),
		0.4,
		{ color = Palette.deep }
	)
	-- The rim, in eight thick pieces with a bolt on each.
	local bolts = {}
	for i, p in outline do
		local q = outline[i % #outline + 1]
		local r, s = p * 0.76, q * 0.76
		shape:plate(frame * CFrame.new(0, 0, -0.55), { p * 0.98, q * 0.98, s, r }, 0.6, {
			color = if i % 2 == 0 then Rock.BLACK else Rock.RED,
			bevel = 0.12,
		})
		table.insert(bolts, (p + q) / 2 * 0.87)
	end
	Rock.rivets(shape, frame * CFrame.new(0, 0, -0.85), bolts, 0.27)
	-- A window with a grate.
	local flat = frame * CFrame.new(0, 0.1, -0.5) * angles(rad(-90), 0, 0)
	shape:lathe(flat, P(1.35, -0.2, 2, -0.2, 2, 0.35, 1.75, 0.6, 1.35, 0.6), 12, {
		color = Palette.steel,
		hollow = true,
	})
	shape:lathe(flat, P(1.4, -0.1, 1.4, 0.26), 12, { glow = true })
	for i = -1, 1 do
		local tall = if i == 0 then 1.4 else 1.2
		shape:plate(
			frame * CFrame.new(i * 0.72, 0.1, -0.87),
			P(-0.15, tall, 0.15, tall, 0.15, -tall, -0.15, -tall),
			0.26,
			{ color = Palette.rust, bevel = 0.07, line = 0.05 }
		)
	end
	-- The bar that locks it, and the slots of light above and below.
	for _, s in { -1, 1 } do
		shape:box(frame * CFrame.new(2.35 * s, 0.1, -0.75), v3(1, 1, 0.8), { color = Palette.steel })
		shape:plate(
			frame * CFrame.new(0, 0.05 + 2.55 * s, -0.55),
			P(-1.3, 0.17, 1.3, 0.17, 1.3, -0.17, -1.3, -0.17),
			0.24,
			{ glow = true }
		)
	end
end

return function(rig: Rig.Rig)
	rig:add("ShoulderR", "Chest", CFrame.new(7.7, 8, -0.2) * angles(rad(6), 0, rad(-6)), function(shape)
		shape:loft(CFrame.identity, {
			{ y = -0.4, w = 2.6, d = 4 },
			{ y = 0.8, w = 3.6, d = 5 },
			{ y = 1.7, w = 2.4, d = 3.8 },
		}, { color = Palette.deep })
	end)
	for i, layer in
		{
			{ x = 0.5, y = 1.05, size = 1.36, depth = 8.2 },
			{ x = 1.05, y = -0.55, size = 1.22, depth = 7.2 },
			{ x = 1.5, y = -1.95, size = 1.04, depth = 6.2 },
		}
	do
		rig:add(
			"ScaleR" .. i,
			"ShoulderR",
			CFrame.new(layer.x, layer.y, 0) * angles(0, 0, rad(-7 * (i - 1))),
			function(shape)
				boulder(shape, layer.size, layer.depth, if i == 2 then Rock.RED else Rock.BLACK)
			end
		)
	end

	rig:add("ShoulderL", "Chest", CFrame.new(-8.2, 8, -0.2) * angles(rad(6), 0, rad(5)), function(shape)
		shape:loft(CFrame.identity, {
			{ y = -1.1, w = 3.4, d = 4.6, x = 0.6 },
			{ y = 0.6, w = 5.8, d = 7.4, x = 0.4 },
			{ y = 2.6, w = 4.8, d = 6.6, x = 0.5 },
			{ y = 3.6, w = 2.6, d = 4.4, x = 0.6 },
		}, { color = Rock.BLACK, bands = { [1] = Palette.deep } })
		for _, s in { -1, 1 } do
			-- Arms that push the door out.
			local rod = along(v3(-0.8, 0.4, 2.1 * s), v3(-1, -0.45, 0))
			shape:lathe(rod, P(0.45, 0, 0.45, 1.6), 8, { color = Palette.iron })
			shape:lathe(rod, P(0.28, 1.6, 0.28, 2.6), 8, { color = Palette.steel })
			Rock.vein(
				shape,
				facing(v3(0.4, 1.6, 3.54 * s), v3(0, 0.2, s)),
				{ v2(-1.3, 0.4), v2(-0.5, -0.2), v2(0.1, 0.3), v2(1.2, -0.3) },
				0.3
			)
		end
	end)
	rig:add("Plough", "ShoulderL", CFrame.new(-0.9, 0.4, 0) * angles(0, 0, rad(3)), door)

	rig:add("UpperArmR", "Chest", CFrame.new(8.6, 6.9, -0.3) * angles(rad(11), 0, rad(13)), upperArm)
	rig:add("UpperArmL", "Chest", CFrame.new(-8.6, 6.9, -0.3) * angles(rad(8), 0, rad(-12)), function(shape)
		local right = Shape.new()
		upperArm(right)
		shape:merge(right:mirrored())
	end)

	-- A gauntlet that gets thicker towards the fist.
	rig:add("ForearmL", "UpperArmL", CFrame.new(0, -5.2, 0) * angles(rad(22), rad(8), rad(6)), function(shape)
		shape:loft(CFrame.identity, {
			{ y = 0.5, w = 1.9, d = 2.1 },
			{ y = -1, w = 3.2, d = 3.5 },
			{ y = -3.6, w = 4.3, d = 4.6 },
			{ y = -5.3, w = 4.3, d = 4.6 },
			{ y = -6, w = 3, d = 3.2 },
		}, { color = Rock.RED, bands = { [4] = Palette.deep } })
		shape:loft(CFrame.identity, {
			{ y = -5.6, w = 4.4, d = 4.7 },
			{ y = -5.4, w = 4.8, d = 5.1 },
			{ y = -4.8, w = 4.8, d = 5.1 },
			{ y = -4.6, w = 4.4, d = 4.7 },
		}, { color = Palette.iron, bands = { [2] = Palette.steel } })
		Rock.plate(
			shape,
			facing(v3(-2, -2.6, 0), v3(-1, 0.18, 0)),
			P(-1.3, 2.1, 1.3, 2.1, 2, 0.2, 1.9, -1.8, -1.9, -1.8, -2, 0.2),
			0.8,
			{ { -1.9, 0.9, 1.6, -1.7 }, { 0.3, -0.2, 1.8, 1 } }
		)
		Rock.plate(
			shape,
			facing(v3(0, -2.6, -2.1), v3(0, 0.18, -1)),
			P(-1.1, 1.8, 1.1, 1.8, 1.7, -0.4, 1.6, -1.8, -1.6, -1.8, -1.7, -0.4),
			0.6,
			{ { -1, 1.7, 1.1, -1.8 } },
			Rock.RED
		)
	end)
	rig:add("HandL", "ForearmL", CFrame.new(0, -6, 0) * angles(rad(6), 0, rad(3)), function(shape)
		shape:loft(CFrame.identity, {
			{ y = 0.3, w = 1.8, d = 2 },
			{ y = -0.5, w = 2.3, d = 3.6 },
			{ y = -1.9, w = 2.3, d = 4 },
			{ y = -2.4, w = 1.7, d = 3.5 },
		}, { color = Palette.iron })
		shape:plate(
			facing(v3(-1.2, -1.1, 0), v3(-1, 0.05, 0)),
			P(-1.6, 0.9, 1.6, 0.9, 1.9, -0.7, 1.5, -1.2, -1.5, -1.2, -1.9, -0.7),
			0.5,
			{ color = Rock.BLACK, ridge = { v3(-1, 0, 0.25), v3(1, 0, 0.25) } }
		)
		shape:scale(v3(HAND, HAND, HAND))
	end)
	for i, finger in
		{
			{ z = -1.35, y = -2.2, spread = 8, curl = 0 },
			{ z = 0, y = -2.35, spread = 0, curl = 4 },
			{ z = 1.35, y = -2.2, spread = -8, curl = 8 },
			{ z = -1.8, y = -0.8, spread = 38, curl = -6 },
		}
	do
		-- The hand hangs down with its palm to the leg, so the fingers bend towards +X.
		local joint = CFrame.new(0, finger.y * HAND, finger.z * HAND)
			* angles(rad(finger.spread), 0, rad(6 + finger.curl))
		rig:add("FingerL" .. i, "HandL", joint, function(shape)
			shape:lathe(along(v3(0, 0, 0), Vector3.zAxis), P(0.58, -0.56, 0.58, 0.56), 8, { color = Palette.steel })
			shape:loft(CFrame.identity, {
				{ y = 0, w = 1, d = 0.95 },
				{ y = -0.8, w = 1.2, d = 1.15 },
				{ y = -1.5, w = 1, d = 1 },
			}, { color = Rock.BLACK })
			shape:scale(v3(HAND, HAND, HAND))
		end)
		rig:add("ClawL" .. i, "FingerL" .. i, CFrame.new(0, -1.55 * HAND, 0) * angles(0, 0, rad(48)), function(shape)
			shape:lathe(along(v3(0, 0, 0), Vector3.zAxis), P(0.5, -0.53, 0.5, 0.53), 8, { color = Palette.steel })
			shape:loft(CFrame.identity, {
				{ y = 0, w = 0.9, d = 0.95 },
				{ y = -0.9, w = 1.05, d = 1.1 },
				{ y = -1.6, w = 0.6, d = 0.8, x = 0.15 },
			}, { color = Palette.iron, bands = { [2] = Palette.steel } })
			shape:scale(v3(HAND, HAND, HAND))
		end)
	end
end
