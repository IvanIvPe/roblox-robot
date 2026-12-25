--!strict
-- Upper arms, the left hand with shovel claws, and the shoulder armour.

local Mech = script.Parent.Parent.Parent
local Palette = require(Mech.Palette).Frost
local Rig = require(Mech.Rig)
local Shape = require(Mech.Shape)

local P, facing, along = Shape.P, Shape.facing, Shape.along
local v2, v3 = Vector2.new, Vector3.new
local angles, rad = CFrame.Angles, math.rad

local function upperArm(shape: Shape.Shape)
	shape:lathe(along(v3(-0.6, 0, 0), Vector3.xAxis), P(1.1, -0.6, 1.55, -0.2, 1.55, 1.2, 1.1, 1.6), 10, {
		color = Palette.iron,
		bands = { [2] = Palette.steel },
	})
	shape:loft(CFrame.identity, {
		{ y = -0.7, w = 1.9, d = 2 },
		{ y = -1.7, w = 2.5, d = 2.7 },
		{ y = -3.6, w = 2.3, d = 2.5 },
		{ y = -4.6, w = 1.6, d = 1.8 },
	}, { color = Palette.navy })
	shape:plate(
		facing(v3(0, -2.6, -1.4), v3(0, 0, -1)),
		P(-0.9, 1.1, 0.9, 1.1, 1.05, 0, 0.6, -1.5, -0.6, -1.5, -1.05, 0),
		0.4,
		{
			color = Palette.orange,
			ridge = { v3(0, 0.6, 0.2), v3(0, -0.8, 0.35) },
		}
	)
	shape:lathe(along(v3(0, -5.2, 0), Vector3.xAxis), P(0.8, -1.2, 1.05, -1, 1.05, 1, 0.8, 1.2), 10, {
		color = Palette.iron,
		bands = { [1] = Palette.steel, [3] = Palette.steel },
	})
	for _, s in { -1, 1 } do
		local elbow = along(v3(s * 1.2, -5.2, 0), v3(s, 0, 0))
		shape:lathe(elbow, P(0.66, -0.05, 0.66, 0.08), 10, { glow = true })
		shape:lathe(elbow, P(0.48, 0, 0.48, 0.2, 0, 0.3), 10, { color = Palette.steel })
	end
end

-- One layer of shoulder armour: a thick wedge that bends over the shoulder from the neck outwards.
local function scale(shape: Shape.Shape, size: number, depth: number, outside: Color3, face: Color3)
	local outline = P(-1.7, 1, 0.1, 1.55, 1.8, 1.2, 2.9, 0, 3.5, -2.1, 2.3, -1.1, 1.2, -0.3, -1.5, -0.4)
	for i, p in outline do
		outline[i] = p * size
	end
	shape:plate(CFrame.identity, outline, depth, {
		color = face,
		side = outside,
		edge = outside:Lerp(Color3.new(1, 1, 1), 0.2),
		bevel = 0.24,
		sides = { [5] = Palette.deep, [6] = Palette.deep, [7] = Palette.deep },
	})
	-- An iron panel with a line of light on the front and on the back.
	for _, s in { -1, 1 } do
		local front = CFrame.new(0, 0, depth / 2 * s) * angles(0, if s < 0 then 0 else math.pi, 0)
		local panel = P(-1.35, 0.7, 0.1, 1.15, 1.6, 0.85, 2.5, -0.1, 2.75, -0.95, 2.1, -0.45, 1.25, 0.2, -1.3, 0.05)
		local light = P(0.35, 0.68, 1.4, 0.5, 2.15, -0.25, 1.36, 0.38, 0.35, 0.56)
		for _, list in { panel, light } do
			for i, p in list do
				list[i] = v2(p.X * -s, p.Y) * size
			end
		end
		shape:plate(front, panel, 0.24, { color = Palette.iron, line = 0.05 })
		shape:plate(front * CFrame.new(0, 0, -0.1), light, 0.16, { glow = true })
	end
end
return function(rig: Rig.Rig)
	-- Right shoulder: three layers that will slide apart when the arm becomes a cannon.
	rig:add("ShoulderR", "Chest", CFrame.new(6, 6.9, 0) * angles(0, 0, rad(-6)), function(shape)
		shape:loft(CFrame.identity, {
			{ y = -0.4, w = 2.2, d = 3.4 },
			{ y = 0.7, w = 3, d = 4.2 },
			{ y = 1.5, w = 2, d = 3.2 },
		}, { color = Palette.deep })
	end)
	for i, layer in
		{
			{ x = 0.2, y = 0.9, size = 1.12, depth = 6, spike = 2.6 },
			{ x = 0.75, y = -0.2, size = 1.06, depth = 5.3, spike = 2.1 },
			{ x = 1.15, y = -1.3, size = 0.98, depth = 4.6, spike = 1.6 },
		}
	do
		rig:add(
			"ScaleR" .. i,
			"ShoulderR",
			CFrame.new(layer.x, layer.y, 0) * angles(0, 0, rad(-8 * (i - 1))),
			function(shape)
				scale(
					shape,
					layer.size,
					layer.depth,
					if i == 2 then Palette.navy else Palette.orange,
					if i == 2 then Palette.orange else Palette.navy
				)
				-- A row of picks along the top edge.
				for k = -1, 1 do
					local z = k * layer.depth * 0.3
					local tall = layer.spike * (if k == 0 then 1 else 0.75)
					shape:plate(
						CFrame.new(1.55 * layer.size, 1.1 * layer.size, z) * angles(0, 0, rad(-35)),
						P(-0.6, -0.3, 0.7, -0.3, 0.55, 0.5 * tall, 0.1, tall, -0.25, 0.5 * tall),
						0.5,
						{ color = if i == 2 then Palette.orange else Palette.navy, bevel = 0.12 }
					)
				end
				shape:plate(
					facing(v3(2.98 * layer.size, -0.85 * layer.size, 0), v3(1, 0.28, 0)),
					P(
						-layer.depth * 0.36,
						0.14,
						layer.depth * 0.36,
						0.14,
						layer.depth * 0.3,
						-0.16,
						-layer.depth * 0.3,
						-0.16
					),
					0.3,
					{ glow = true }
				)
			end
		)
	end

	-- Left shoulder: the blade of a snow plough.
	rig:add("ShoulderL", "Chest", CFrame.new(-6, 6.9, 0) * angles(0, 0, rad(5)), function(shape)
		shape:loft(CFrame.identity, {
			{ y = -0.8, w = 2.6, d = 3.6 },
			{ y = 0.6, w = 4.2, d = 6 },
			{ y = 2, w = 3.2, d = 5 },
			{ y = 2.4, w = 2, d = 3.6 },
		}, { color = Palette.navy, bands = { [1] = Palette.deep } })
		for _, s in { -1, 1 } do
			-- Hydraulic arms that push the blade.
			local rod = along(v3(-0.6, 0.2, 2.2 * s), v3(-1, -0.9, 0))
			shape:lathe(rod, P(0.34, 0, 0.34, 1.6), 8, { color = Palette.iron })
			shape:lathe(rod, P(0.2, 1.6, 0.2, 2.9), 8, { color = Palette.steel })
		end
	end)
	rig:add("Plough", "ShoulderL", CFrame.new(-0.9, 0.4, 0) * angles(0, 0, rad(4)), function(shape)
		-- Seen from the front. Sides 1-6 are the outside of the blade, from the top down to the cutting edge.
		local outline = P(
			1.9,
			2.5,
			0.2,
			2.9,
			-1.5,
			2.4,
			-2.6,
			1.1,
			-3,
			-0.7,
			-3.2,
			-2.3,
			-4.3,
			-4.3,
			-3.75,
			-4.4,
			-2.65,
			-2.4,
			-2.45,
			-0.7,
			-2.1,
			0.8,
			-1.2,
			1.8,
			0.2,
			2.25,
			1.8,
			1.9
		)
		shape:plate(CFrame.identity, outline, 7.4, {
			color = Palette.orange,
			side = Palette.orange,
			edge = Palette.snow,
			bevel = 0.15,
			sides = { [6] = Palette.steel, [7] = Palette.snow, [8] = Palette.iron },
		})
		-- End plates, as on a real plough, with the pins that hold the blade.
		for _, s in { -1, 1 } do
			local cheek = CFrame.new(0, 0, 3.45 * s) * angles(0, if s < 0 then 0 else math.pi, 0)
			local rim = P(
				1.5,
				2.1,
				0.2,
				2.4,
				-1.25,
				1.95,
				-2.2,
				0.9,
				-2.55,
				-0.7,
				-2.75,
				-2.3,
				-1.9,
				-1.9,
				-1.2,
				-0.3,
				0.2,
				0.9
			)
			local panel = P(1, 1.75, 0.2, 1.95, -1.05, 1.55, -1.8, 0.7, -2.15, -0.8, -1.65, -0.55, -0.9, 0.5, 0.2, 1.3)
			if s > 0 then
				for _, list in { rim, panel } do
					for i, p in list do
						list[i] = v2(-p.X, p.Y)
					end
				end
			end
			shape:plate(cheek, rim, 0.4, { color = Palette.navy })
			shape:plate(cheek * CFrame.new(0, 0, -0.25), panel, 0.25, { color = Palette.iron, line = 0.05 })
			for _, p in { v2(-0.4, 1.45), v2(-1.7, 0) } do
				shape:lathe(
					cheek * CFrame.new(p.X * -s, p.Y, -0.36) * angles(rad(-90), 0, 0),
					P(0.24, -0.1, 0.24, 0.12, 0.14, 0.2, 0, 0.2),
					6,
					{ color = Palette.steel, line = 0.05 }
				)
			end
		end
		-- Ribs that hold the blade, and strips of light between them.
		for _, z in { -2.4, 0, 2.4 } do
			shape:plate(
				CFrame.new(0, 0, z),
				P(
					0.2,
					3.3,
					-1.7,
					2.75,
					-3,
					1.3,
					-3.4,
					-0.7,
					-3.5,
					-1.6,
					-3.2,
					-2.45,
					-3,
					-2.3,
					-2.7,
					-0.7,
					-2.3,
					0.9,
					-1.3,
					2,
					0.2,
					2.5
				),
				0.55,
				{ color = Palette.navy, side = Palette.navy, bevel = 0.1 }
			)
		end
		for _, z in { -1.2, 1.2 } do
			shape:plate(
				facing(v3(-2.87, 0.15, z), v3(-1, 0.22, 0)),
				P(-0.16, 0.8, 0.16, 0.8, 0.12, -0.8, -0.12, -0.8),
				0.24,
				{ glow = true }
			)
		end
		for k = -1, 1 do
			shape:plate(
				CFrame.new(-1.3, 2.5, k * 2.4) * angles(0, 0, rad(38)),
				P(-0.7, -0.4, 0.6, -0.4, 0.3, 1, -0.15, if k == 0 then 2.8 else 2.1, -0.55, 1),
				0.5,
				{ color = Palette.orange }
			)
		end
	end)

	rig:add("UpperArmR", "Chest", CFrame.new(6.9, 6.1, 0) * angles(rad(-4), 0, rad(13)), upperArm)
	rig:add("UpperArmL", "Chest", CFrame.new(-6.9, 6.1, 0) * angles(rad(-6), 0, rad(-17)), function(shape)
		local right = Shape.new()
		upperArm(right)
		right:scale(v3(1.14, 1, 1.14))
		shape:merge(right:mirrored())
	end)

	rig:add("ForearmL", "UpperArmL", CFrame.new(0, -5.2, 0) * angles(rad(24), rad(8), rad(12)), function(shape)
		shape:loft(CFrame.identity, {
			{ y = 0.5, w = 1.5, d = 1.8 },
			{ y = -0.9, w = 2.6, d = 3 },
			{ y = -3.2, w = 2.9, d = 3.2 },
			{ y = -5.2, w = 2.2, d = 2.4 },
			{ y = -5.9, w = 1.5, d = 1.7 },
		}, { color = Palette.navy, sides = { [3] = Palette.deep } })
		-- The guard on the outside runs past the elbow into a pick.
		local guard = facing(v3(-1.65, -2.7, 0), v3(-1, 0.08, 0))
		shape:plate(
			guard * CFrame.new(0, 0, 0.15),
			P(1.7, 0.6, 0.3, 2.4, -2, 3.5, -1.9, -1.2, -1, -3.1, 1, -3.1, 1.8, -1.2),
			0.4,
			{ color = Palette.iron }
		)
		shape:plate(
			guard * CFrame.new(0, 0, -0.15),
			P(1.35, 0.4, 0.2, 2, -2.3, 4.1, -1.5, 0.8, -1.5, -1.1, -0.6, -2.7, 0.7, -2.7, 1.45, -1.1),
			0.6,
			{
				color = Palette.orange,
				ridge = { v3(-0.9, 2.1, 0.25), v3(0, -1.5, 0.6) },
				bevel = 0.2,
			}
		)
		shape:plate(
			facing(v3(0, -3, -1.65), v3(0, 0, -1)),
			P(-0.75, 1.5, 0.75, 1.5, 0.95, 0, 0.5, -1.9, -0.5, -1.9, -0.95, 0),
			0.4,
			{ color = Palette.orange }
		)
		for i = 0, 2 do
			shape:plate(
				facing(v3(0, -2.2 - i * 0.75, -1.92), v3(0, 0, -1)),
				P(-0.5, 0.25, 0, -0.02, 0.5, 0.25, 0.5, 0, 0, -0.28, -0.5, 0),
				0.16,
				{ glow = true }
			)
		end
		shape:scale(v3(1.2, 1, 1.22))
	end)

	rig:add("HandL", "ForearmL", CFrame.new(0, -5.9, 0) * angles(rad(8), 0, rad(6)), function(shape)
		shape:loft(CFrame.identity, {
			{ y = 0.2, w = 1.1, d = 1.4 },
			{ y = -0.5, w = 1.3, d = 2.3 },
			{ y = -1.7, w = 1.2, d = 2.5 },
			{ y = -2, w = 0.8, d = 2 },
		}, { color = Palette.iron })
		shape:plate(
			facing(v3(-0.72, -0.9, 0), v3(-1, 0.05, 0)),
			P(-1, 0.8, 1, 0.8, 1.2, -0.3, 0, -1.3, -1.2, -0.3),
			0.35,
			{ color = Palette.orange }
		)
		shape:scale(v3(1.2, 1, 1.15))
	end)
	for i, finger in
		{
			{ z = -0.95, y = -1.8, spread = 14, curl = 0 },
			{ z = 0, y = -2, spread = 0, curl = 5 },
			{ z = 0.95, y = -1.8, spread = -14, curl = 10 },
			{ z = -1.15, y = -0.6, spread = 34, curl = -14 },
		}
	do
		-- The hand hangs down with its palm to the leg, so the fingers bend towards +X.
		local joint = CFrame.new(0, finger.y, finger.z) * angles(rad(finger.spread), 0, rad(-14 + finger.curl))
		rig:add("FingerL" .. i, "HandL", joint, function(shape)
			shape:lathe(along(v3(0, 0, 0), Vector3.zAxis), P(0.36, -0.34, 0.36, 0.34), 8, { color = Palette.steel })
			shape:loft(CFrame.identity, {
				{ y = -0.1, w = 0.6, d = 0.6 },
				{ y = -0.9, w = 0.72, d = 0.74 },
				{ y = -1.4, w = 0.5, d = 0.55 },
			}, { color = Palette.navy })
		end)
		rig:add("ClawL" .. i, "FingerL" .. i, CFrame.new(0, -1.45, 0) * angles(0, 0, rad(34)), function(shape)
			shape:lathe(along(v3(0, 0, 0), Vector3.zAxis), P(0.3, -0.36, 0.3, 0.36), 8, { color = Palette.iron })
			shape:tube(
				CFrame.identity,
				{ v3(-0.05, 0, 0), v3(-0.12, -0.9, 0), v3(0.1, -1.8, 0), v3(0.65, -2.7, 0) },
				{ v2(0.3, 0.34), v2(0.33, 0.4), v2(0.22, 0.28), v2(0, 0) },
				Vector3.xAxis,
				{ color = Palette.steel }
			)
		end)
	end
end
