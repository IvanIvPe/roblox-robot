--!strict
-- Thin arms, shoulders that end in a point with one long fin each, the shield of light and the sword on the left arm.

local Mech = script.Parent.Parent.Parent
local Palette = require(Mech.Palette).Volt
local Rig = require(Mech.Rig)
local Shape = require(Mech.Shape)
local Fin = require(script.Parent.Fin)
local Sword = require(script.Parent.Sword)

local P, facing, along = Shape.P, Shape.facing, Shape.along
local v2, v3 = Vector2.new, Vector3.new
local angles, rad = CFrame.Angles, math.rad

local function upperArm(shape: Shape.Shape)
	shape:lathe(along(v3(-0.5, 0, 0), Vector3.xAxis), P(0.85, -0.5, 1.15, -0.2, 1.15, 0.9, 0.85, 1.25), 10, {
		color = Palette.iron,
		bands = { [2] = Palette.steel },
	})
	shape:loft(CFrame.identity, {
		{ y = -0.5, w = 1.3, d = 1.4 },
		{ y = -1.6, w = 1.8, d = 1.9 },
		{ y = -3.5, w = 1.6, d = 1.8 },
		{ y = -4.7, w = 1.1, d = 1.3 },
	}, { color = Palette.navy })
	shape:plate(
		facing(v3(0.1, -2.8, -0.95), v3(0.1, 0, -1)),
		P(-0.6, 1.4, 0.6, 1.4, 0.75, 0.2, 0, -2, -0.75, 0.2),
		0.35,
		{ color = Palette.orange, ridge = { v3(0, 0.8, 0.15), v3(0, -1, 0.25) } }
	)
	shape:lathe(along(v3(0, -5.2, 0), Vector3.xAxis), P(0.6, -0.95, 0.8, -0.75, 0.8, 0.75, 0.6, 0.95), 10, {
		color = Palette.iron,
		bands = { [1] = Palette.steel, [3] = Palette.steel },
	})
	for _, s in { -1, 1 } do
		local elbow = along(v3(s * 0.95, -5.2, 0), v3(s, 0, 0))
		shape:lathe(elbow, P(0.5, -0.05, 0.5, 0.07), 10, { glow = true })
		shape:lathe(elbow, P(0.34, 0, 0.34, 0.17, 0, 0.26), 8, { color = Palette.steel })
	end
end

-- The point of the shoulder, seen on the right side.
local function pauldron(shape: Shape.Shape)
	shape:loft(CFrame.identity, {
		{ y = -0.7, w = 1.3, d = 2 },
		{ y = 0.2, w = 2.2, d = 2.8 },
		{ y = 0.9, w = 1.4, d = 2 },
	}, { color = Palette.deep })
	shape:loft(along(v3(-0.9, 0.75, 0), v3(1, 0.1, 0)), {
		{ y = 0, w = 1.1, d = 2.4 },
		{ y = 1.3, w = 1.9, d = 3.5 },
		{ y = 2.7, w = 1.5, d = 2.9 },
		{ y = 4.9, w = 0, d = 0 },
	}, { color = Palette.orange, bands = { [1] = Palette.rust } })
	shape:plate(
		facing(v3(0.8, 1.9, 0), v3(0.12, 1, 0), Vector3.xAxis),
		P(-0.14, 1.1, 0.14, 1.1, 0.14, -0.9, -0.14, -0.9),
		0.24,
		{ glow = true }
	)
end

-- A long fin that stands on the shoulder and leans out and back.
local FIN = CFrame.new(-0.1, 1.3, 0.6) * angles(0, rad(-30), 0) * angles(0, 0, rad(46))
local function fin(shape: Shape.Shape)
	Fin(shape, CFrame.identity, {
		{ -0.5, 0.55, -0.5, -0.55 },
		{ 1.6, 0.95, 1.8, -0.7 },
		{ 4.4, 0.75, 4.8, -0.35, 0.8 },
	}, v2(8.6, 1.5), { thick = 0.3, heart = { 1.3, 3.5 }, light = { 1.6, 3.2 }, lightWidth = 0.1 })
end

return function(rig: Rig.Rig)
	rig:add("ShoulderR", "Chest", CFrame.new(4.7, 6.8, 0) * angles(0, 0, rad(-4)), pauldron)
	rig:add("ScaleR1", "ShoulderR", FIN, fin)
	rig:add("ScaleR2", "ShoulderR", CFrame.new(2.1, 0.2, 0) * angles(0, 0, rad(10)), function(shape)
		-- A slim guard that hangs over the upper arm.
		shape:plate(
			facing(v3(0.1, -1.2, 0), v3(1, 0.06, 0)),
			P(-1.2, 1.1, 1.2, 1.1, 1.35, -0.4, 0.6, -2, 0, -3.4, -0.6, -2, -1.35, -0.4),
			0.45,
			{
				color = Palette.navy,
				edge = Palette.orange,
				bevel = 0.24,
				ridge = { v3(0, 0.6, 0.2), v3(0, -1.9, 0.35) },
			}
		)
	end)

	rig:add("ShoulderL", "Chest", CFrame.new(-4.7, 6.8, 0) * angles(0, 0, rad(4)), function(shape)
		local right = Shape.new()
		pauldron(right)
		local blade = Shape.new()
		fin(blade)
		right:merge(blade, FIN)
		shape:merge(right:mirrored())
	end)
	rig:add("Plough", "ShoulderL", CFrame.new(-0.9, 0.4, 0) * angles(0, 0, rad(4)), function(shape)
		-- Seen from outside: +X of this frame is forward.
		local face = facing(v3(-2.7, -0.9, 0), -Vector3.xAxis)
		shape:plate(
			face,
			P(0, 4.2, 1.3, 5.6, 2, 3.2, 2.9, 1, 2.2, -2.6, 0, -6.6, -2.2, -2.6, -2.9, 1, -2, 3.2, -1.3, 5.6),
			0.45,
			{ color = Palette.orange, bevel = 0.14 }
		)
		shape:plate(
			face,
			P(0, 3.5, 1.1, 4.4, 1.65, 2.8, 2.4, 0.95, 1.8, -2.3, 0, -5.5, -1.8, -2.3, -2.4, 0.95, -1.65, 2.8, -1.1, 4.4),
			0.75,
			{ color = Palette.deep, bevel = 0.1, line = 0.05 }
		)
		-- Panels of light on both sides, held by a spine.
		for _, turn in { 0, math.pi } do
			local side = face * angles(0, turn, 0) * CFrame.new(0, 0, -0.4)
			for _, s in { -1, 1 } do
				local function panel(...: number)
					local outline = P(...)
					for i, p in outline do
						outline[i] = v2(p.X * s, p.Y)
					end
					shape:plate(side, outline, 0.2, { glow = true })
				end
				panel(0.5, 3.4, 1.05, 3.9, 1.45, 2.6, 1.75, 1.75, 0.5, 1.2)
				panel(0.5, 0.75, 1.9, 1.35, 2.05, 0.9, 1.75, -0.75, 0.5, -1.35)
				panel(0.5, -1.8, 1.65, -1.25, 1.5, -2.25, 0.5, -4.1)
			end
			shape:plate(
				side * CFrame.new(0, 0, -0.05),
				P(-0.3, 2.8, 0, 3.4, 0.3, 2.8, 0.34, 0, 0, -5, -0.34, 0),
				0.34,
				{ color = Palette.orange, bevel = 0.1, line = 0.06 }
			)
		end
		-- The arm that carries it on the shoulder.
		shape:lathe(along(v3(-0.4, 0.4, 0), v3(-1, -0.1, 0)), P(0.55, 0, 0.55, 0.4, 0.3, 0.6, 0.3, 2), 8, {
			color = Palette.steel,
		})
	end)

	rig:add("UpperArmR", "Chest", CFrame.new(5.3, 6.1, 0) * angles(rad(-4), 0, rad(13)), upperArm)
	rig:add("UpperArmL", "Chest", CFrame.new(-5.3, 6.1, 0) * angles(rad(-6), 0, rad(-12)), function(shape)
		local right = Shape.new()
		upperArm(right)
		shape:merge(right:mirrored())
	end)

	rig:add("ForearmL", "UpperArmL", CFrame.new(0, -5.2, 0) * angles(rad(22), rad(8), rad(9)), function(shape)
		shape:loft(CFrame.identity, {
			{ y = 0.4, w = 1, d = 1.2 },
			{ y = -0.9, w = 1.7, d = 2 },
			{ y = -2.8, w = 1.9, d = 2.1 },
			{ y = -5, w = 1.3, d = 1.5 },
			{ y = -5.8, w = 0.9, d = 1.1 },
		}, { color = Palette.navy, sides = { [3] = Palette.deep } })
		shape:plate(
			facing(v3(0, -2.7, -1.05), v3(0, 0, -1)),
			P(-0.55, 1.8, 0.55, 1.8, 0.8, 0.4, 0.35, -2.2, -0.35, -2.2, -0.8, 0.4),
			0.35,
			{ color = Palette.orange, ridge = { v3(0, 1, 0.15), v3(0, -1.4, 0.25) } }
		)
		-- The bracket of the sword.
		shape:lathe(along(v3(-0.7, -3.1, 0), -Vector3.xAxis), P(0.75, 0, 0.75, 0.4, 0.5, 0.6, 0.5, 0.95), 8, {
			color = Palette.steel,
		})
	end)
	-- The joint is on the bracket, so that the blade can fold back along the arm.
	rig:add("BladeL", "ForearmL", CFrame.new(-1.95, -3.1, 0) * angles(rad(4), rad(90), 0), function(shape)
		for _, turn in { 0, math.pi } do
			Sword.half(shape, CFrame.new(0, 0.9, 0) * angles(0, turn, 0), 14, 1.35)
			shape:plate(
				angles(0, turn, 0) * CFrame.new(0, -0.1, -0.42),
				P(-0.55, 1.6, 0.55, 1.6, 1, 0.3, 0.45, -1.2, 0, -2.6, -0.45, -1.2, -1, 0.3),
				0.4,
				{ color = Palette.orange, ridge = { v3(0, 0.8, 0.12), v3(0, -1.2, 0.2) } }
			)
		end
	end)

	rig:add("HandL", "ForearmL", CFrame.new(0, -5.9, 0) * angles(rad(6), 0, rad(5)), function(shape)
		shape:loft(CFrame.identity, {
			{ y = 0.2, w = 0.8, d = 1 },
			{ y = -0.5, w = 1, d = 1.7 },
			{ y = -1.5, w = 0.9, d = 1.8 },
			{ y = -1.8, w = 0.6, d = 1.5 },
		}, { color = Palette.iron })
		shape:plate(
			facing(v3(-0.52, -0.8, 0), v3(-1, 0.05, 0)),
			P(-0.7, 0.7, 0.7, 0.7, 0.85, -0.2, 0, -1.1, -0.85, -0.2),
			0.28,
			{ color = Palette.orange }
		)
	end)
	for i, finger in
		{
			{ z = -0.68, y = -1.65, spread = 10, curl = 0 },
			{ z = 0, y = -1.75, spread = 0, curl = 5 },
			{ z = 0.68, y = -1.65, spread = -10, curl = 10 },
			{ z = -0.85, y = -0.5, spread = 32, curl = -12 },
		}
	do
		-- The palm looks at the leg, so the fingers bend towards +X.
		local joint = CFrame.new(0, finger.y, finger.z) * angles(rad(finger.spread), 0, rad(-10 + finger.curl))
		rig:add("FingerL" .. i, "HandL", joint, function(shape)
			shape:loft(CFrame.identity, {
				{ y = 0.15, w = 0.42, d = 0.46 },
				{ y = -0.8, w = 0.5, d = 0.52 },
				{ y = -1.3, w = 0.36, d = 0.4 },
			}, { color = Palette.navy, line = 0.07 })
		end)
		rig:add("ClawL" .. i, "FingerL" .. i, CFrame.new(0, -1.25, 0) * angles(0, 0, rad(26)), function(shape)
			shape:tube(
				CFrame.identity,
				{ v3(0, 0.15, 0), v3(-0.03, -0.8, 0), v3(0.35, -2.1, 0) },
				{ v2(0.22, 0.24), v2(0.24, 0.27), v2(0, 0) },
				Vector3.xAxis,
				{ color = Palette.steel, line = 0.07 }
			)
		end)
	end
end
