--!strict
-- Upper arms, the big left fist, and the shoulders: blocks of a castle wall. The right one carries two launch tubes.

local Mech = script.Parent.Parent.Parent
local Palette = require(Mech.Palette).Colossus
local Rig = require(Mech.Rig)
local Shape = require(Mech.Shape)
local Parts = require(script.Parent.Parts)

local P, facing, along = Shape.P, Shape.facing, Shape.along
local v2, v3 = Vector2.new, Vector3.new
local angles, rad = CFrame.Angles, math.rad
local GREEN = Parts.GREEN

local function upperArm(shape: Shape.Shape)
	shape:lathe(along(v3(-1.6, 0, 0), Vector3.xAxis), P(1.7, 0, 2.05, 0.3, 2.05, 2.9, 1.7, 3.2), 10, {
		color = Palette.iron,
		bands = { [2] = Palette.steel },
	})
	shape:loft(CFrame.identity, {
		{ y = -0.9, w = 2.8, d = 3 },
		{ y = -1.7, w = 3.6, d = 3.8 },
		{ y = -3.7, w = 3.6, d = 3.8 },
		{ y = -4.6, w = 2.4, d = 2.6 },
	}, { color = Palette.navy })
	Parts.slab(shape, CFrame.new(0, -2.8, -1.95), 1.35, 1.15, 0.5, { inside = 0.3, bolt = 0.16 })
	Parts.slab(shape, facing(v3(1.85, -2.8, 0), Vector3.xAxis), 1.35, 1.15, 0.5, { inside = 0.3, bolt = 0.16 })
	Parts.axle(shape, v3(0, -5.2, 0), 1.4, 3.1)
end

-- The teeth of a wall along one edge, `length` long, seen from above: `frame` stands in the middle of the edge.
local function merlons(shape: Shape.Shape, frame: CFrame, length: number, count: number, size: Vector3)
	for i = 0, count - 1 do
		local x = if count == 1 then 0 else (i / (count - 1) - 0.5) * (length - size.X)
		shape:box(frame * CFrame.new(x, size.Y / 2 - 0.1, 0), size, { color = GREEN, bevel = 0.1 })
	end
end

return function(rig: Rig.Rig)
	-- Right shoulder: three layers that slide apart when the arm needs room.
	rig:add("ShoulderR", "Chest", CFrame.new(9.35, 7.9, 0), function(shape)
		shape:loft(CFrame.identity, {
			{ y = -0.5, w = 3.4, d = 4.6 },
			{ y = 0.6, w = 5.4, d = 7 },
			{ y = 1.6, w = 5.4, d = 7 },
		}, { color = Palette.deep })
	end)
	rig:add("ScaleR1", "ShoulderR", CFrame.new(0, 1.6, 0), function(shape)
		shape:loft(CFrame.identity, {
			{ y = -0.3, w = 6.6, d = 8.2, c = 0.9 },
			{ y = 0.1, w = 7.2, d = 8.8, c = 1 },
			{ y = 1.3, w = 7.2, d = 8.8, c = 1 },
			{ y = 1.7, w = 6.6, d = 8.2, c = 0.9 },
		}, { color = GREEN, bands = { [1] = Palette.orange, [3] = Palette.orange } })
		merlons(shape, CFrame.new(3, 1.6, 0) * angles(0, rad(90), 0), 8, 3, v3(1.8, 1.7, 0.9))
		-- The launcher.
		shape:loft(CFrame.new(-0.7, 1.6, 0.3), {
			{ y = 0, w = 5, d = 7, c = 0.5 },
			{ y = 2.2, w = 5, d = 7, c = 0.5 },
			{ y = 2.7, w = 4.2, d = 6, c = 0.5 },
		}, { color = Palette.navy })
		for _, x in { -1.95, 0.55 } do
			local tube = along(v3(x, 2.85, -3), v3(0, 0, -1))
			shape:lathe(tube, P(0.72, -0.4, 1.1, -0.4, 1.1, 1, 0.95, 1.2, 0.72, 1.2), 10, {
				color = Palette.orange,
				hollow = true,
				bands = { [4] = Palette.steel, [5] = Palette.deep },
			})
			shape:lathe(tube, P(0.78, 0, 0.78, 0.45), 10, { glow = true })
		end
		Parts.bolts(shape, facing(v3(1.8, 2.7, 0.3), Vector3.xAxis), 0, 0.2, { v2(-2, 0.6), v2(0, 0.6), v2(2, 0.6) })
	end)
	rig:add("ScaleR2", "ShoulderR", CFrame.new(0.15, 0.55, 0), function(shape)
		shape:loft(CFrame.identity, {
			{ y = -0.8, w = 6.4, d = 8, c = 0.9 },
			{ y = -0.5, w = 6.9, d = 8.5, c = 1 },
			{ y = 0.45, w = 6.9, d = 8.5, c = 1 },
			{ y = 0.75, w = 6.4, d = 8, c = 0.9 },
		}, { color = Palette.iron })
		for _, s in { 0, 180 } do
			Parts.bar(shape, angles(0, rad(s), 0) * CFrame.new(0, 0, -4.2), 1.9, 0.17)
		end
		Parts.bar(shape, facing(v3(3.4, 0, 0), Vector3.xAxis), 2.4, 0.17)
	end)
	-- Hangs on two arms, clear of the intake of the cannon behind it.
	rig:add("ScaleR3", "ShoulderR", CFrame.new(3.7, 0.5, 0) * angles(0, 0, rad(4)), function(shape)
		Parts.slab(shape, facing(v3(2.5, -1.2, 0), Vector3.xAxis), 4, 1.75, 0.9, { bevel = 0.32, bolt = 0.26 })
		for _, z in { -2.2, 2.2 } do
			shape:box(CFrame.new(0.7, 0.05, z), v3(3.4, 0.7, 1.2), { color = Palette.iron })
		end
	end)

	-- Left shoulder: a tower with battlements, and the arms that hold the shield.
	rig:add("ShoulderL", "Chest", CFrame.new(-9.35, 7.9, 0), function(shape)
		shape:loft(CFrame.identity, {
			{ y = -0.9, w = 3.6, d = 5 },
			{ y = 0, w = 6, d = 7.4, c = 0.9 },
			{ y = 0.4, w = 6.6, d = 8, c = 1 },
			{ y = 2.4, w = 6.6, d = 8, c = 1 },
			{ y = 2.8, w = 7, d = 8.4, c = 1 },
			{ y = 3.3, w = 7, d = 8.4, c = 1 },
		}, {
			color = GREEN,
			bands = { [1] = Palette.deep, [2] = Palette.orange, [4] = Palette.orange, [5] = Palette.orange },
		})
		for _, z in { -3.7, 3.7 } do
			merlons(shape, CFrame.new(0, 3.3, z), 7, 3, v3(1.65, 1.8, 1))
		end
		for _, x in { -3, 3 } do
			merlons(shape, CFrame.new(x, 3.3, 0) * angles(0, rad(90), 0), 2, 1, v3(1.9, 1.8, 1))
		end
		for _, s in { -1, 1 } do
			local face = facing(v3(0, 1.4, 4 * s), v3(0, 0, s))
			Parts.bar(shape, face, 1.5, 0.17)
			Parts.bolts(shape, face, 0, 0.24, { v2(-2.1, 0), v2(2.1, 0) })
			local rod = along(v3(-2.9, 1.2, 2.2 * s), v3(-1, -0.1, 0))
			shape:lathe(rod, P(0.6, 0, 0.6, 1.1, 0.45, 1.2), 8, { color = Palette.iron })
			shape:lathe(rod, P(0.32, 1.1, 0.32, 1.9), 8, { color = Palette.steel })
		end
	end)

	rig:add("UpperArmR", "Chest", CFrame.new(9.3, 6.7, 0) * angles(rad(-4), 0, rad(12)), upperArm)
	rig:add("UpperArmL", "Chest", CFrame.new(-9.3, 6.7, 0) * angles(rad(-6), 0, rad(-11)), function(shape)
		local right = Shape.new()
		upperArm(right)
		shape:merge(right:mirrored())
	end)

	-- A gauntlet as big as a safe.
	rig:add("ForearmL", "UpperArmL", CFrame.new(0, -5.2, 0) * angles(rad(22), rad(6), rad(6.5)), function(shape)
		shape:loft(CFrame.identity, {
			{ y = 0.6, w = 2, d = 2.6 },
			{ y = -0.8, w = 3.6, d = 4 },
			{ y = -1.8, w = 4.6, d = 5 },
			{ y = -4.8, w = 4.8, d = 5.2 },
			{ y = -5.9, w = 3.2, d = 3.8 },
		}, { color = Palette.navy, bands = { [4] = Palette.deep } })
		Parts.slab(shape, facing(v3(-2.45, -3, 0), -Vector3.xAxis), 1.9, 1.7, 0.6, { cut = 0.45 })
		local front = CFrame.new(0, -3, -2.6)
		Parts.slab(shape, front, 1.65, 1.7, 0.6, { cut = 0.45, bolt = 0 })
		for i = -1, 1 do
			Parts.bar(shape, front * CFrame.new(0, i * 0.62, -0.24), 0.9, 0.15)
		end
		shape:loft(CFrame.new(0, -5.1, 0), {
			{ y = -0.5, w = 4.7, d = 5.1, c = 0.8 },
			{ y = -0.3, w = 5.3, d = 5.7, c = 0.9 },
			{ y = 0.2, w = 5.3, d = 5.7, c = 0.9 },
			{ y = 0.4, w = 4.7, d = 5.1, c = 0.8 },
		}, { color = Palette.orange, bands = { [1] = Palette.rust, [3] = Palette.rust } })
	end)

	rig:add("HandL", "ForearmL", CFrame.new(0, -6, 0) * angles(rad(-6), 0, rad(4)), function(shape)
		shape:loft(CFrame.identity, {
			{ y = 0.3, w = 2, d = 2.8 },
			{ y = -0.5, w = 2.6, d = 4.4, c = 0.5 },
			{ y = -2, w = 2.8, d = 4.8, c = 0.5 },
			{ y = -2.6, w = 2, d = 4.4, c = 0.5 },
		}, { color = Palette.iron })
		-- The back of the hand.
		Parts.slab(shape, facing(v3(-1.45, -1.3, 0), -Vector3.xAxis), 2, 0.95, 0.5, {
			color = Palette.orange,
			edge = Palette.snow,
			cut = 0.35,
			inside = 0.25,
			bolt = 0.17,
		})
	end)
	for i, finger in
		{
			{ x = -0.35, y = -2.4, z = -1.55, spread = 3, bend = 24, size = 1 },
			{ x = -0.35, y = -2.5, z = 0, spread = 0, bend = 27, size = 1.05 },
			{ x = -0.35, y = -2.4, z = 1.55, spread = -3, bend = 30, size = 1 },
			-- The thumb lies in front of the others.
			{ x = 0.7, y = -1.1, z = -2.35, spread = 16, bend = 30, size = 0.85 },
		}
	do
		-- The palm looks to the leg, so the fingers bend towards +X.
		local joint = CFrame.new(finger.x, finger.y, finger.z) * angles(rad(finger.spread), 0, rad(finger.bend))
		local k = finger.size
		rig:add("FingerL" .. i, "HandL", joint, function(shape)
			shape:lathe(
				along(v3(0, 0, -0.65 * k), Vector3.zAxis),
				P(0.6 * k, 0, 0.6 * k, 1.3 * k),
				8,
				{ color = Palette.steel }
			)
			shape:box(CFrame.new(-0.05, -0.95 * k, 0), v3(1.25, 1.7, 1.35) * k, { color = Palette.navy, bevel = 0.18 })
		end)
		rig:add("ClawL" .. i, "FingerL" .. i, CFrame.new(0, -1.95 * k, 0) * angles(0, 0, rad(68)), function(shape)
			shape:box(CFrame.new(-0.05, -0.75 * k, 0), v3(1.3, 1.75, 1.4) * k, { color = Palette.orange, bevel = 0.2 })
			shape:box(CFrame.new(0.05, -1.8 * k, 0), v3(1, 0.7, 1.1) * k, { color = Palette.steel, bevel = 0.18 })
		end)
	end
end
