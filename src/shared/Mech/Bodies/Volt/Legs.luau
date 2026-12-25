--!strict
-- Long thin legs that stand on a pointed toe and a heel like a needle, with a wing on each calf.

local Mech = script.Parent.Parent.Parent
local Palette = require(Mech.Palette).Volt
local Rig = require(Mech.Rig)
local Shape = require(Mech.Shape)
local Fin = require(script.Parent.Fin)

local P, facing, along = Shape.P, Shape.facing, Shape.along
local v2, v3 = Vector2.new, Vector3.new
local angles, rad = CFrame.Angles, math.rad

local BONE = 7.3

local function hub(shape: Shape.Shape, radius: number, width: number)
	local frame = along(Vector3.zero, Vector3.xAxis)
	local w = width / 2
	shape:lathe(frame, P(radius * 0.8, -w, radius, -w + 0.2, radius, w - 0.2, radius * 0.8, w), 10, {
		color = Palette.iron,
		bands = { [1] = Palette.steel, [3] = Palette.steel },
	})
	shape:lathe(frame, P(radius * 0.62, w - 0.1, radius * 0.62, w + 0.07), 10, { glow = true })
	shape:lathe(frame, P(radius * 0.4, w, radius * 0.4, w + 0.14, 0, w + 0.24), 8, { color = Palette.steel })
end

return function(rig: Rig.Rig)
	rig:pair("Thigh", "Hips", CFrame.new(2.8, -0.8, 0) * angles(rad(5), rad(-12), rad(10)), function(shape)
		shape:loft(CFrame.identity, {
			{ y = 1.1, w = 1.4, d = 1.7 },
			{ y = 0, w = 2.4, d = 2.7 },
			{ y = -2.3, w = 2.8, d = 3.2 },
			{ y = -5.3, w = 2, d = 2.4 },
			{ y = -6.7, w = 1.4, d = 1.7 },
		}, { color = Palette.navy, sides = { [5] = Palette.deep, [7] = Palette.deep } })
		shape:plate(
			facing(v3(0, -3.5, -1.42), v3(0.05, -0.1, -1)),
			P(-0.7, 1.7, 0.7, 1.7, 1.05, 0.5, 0.5, -1.4, 0, -2.2, -0.5, -1.4, -1.05, 0.5),
			0.5,
			{ color = Palette.orange, ridge = { v3(0, 1, 0.2), v3(0, -1.2, 0.35) } }
		)
		shape:plate(
			facing(v3(1.35, -3, 0.15), v3(1, -0.02, 0)),
			P(-0.9, 1.7, 0.7, 1.9, 1.3, -0.2, 0.9, -2.7, -0.5, -1.4),
			0.4,
			{ color = Palette.rust }
		)
		shape:plate(
			facing(v3(1.6, -3, 0.1), v3(1, -0.02, 0)),
			P(-0.3, 1.2, -0.05, 1.25, 0.5, -1.6, 0.3, -1.5),
			0.22,
			{ glow = true }
		)
	end)

	rig:pair("Shin", "Thigh*", CFrame.new(0, -BONE, 0) * angles(rad(-7), rad(2), rad(-7)), function(shape)
		hub(shape, 0.95, 2.3)
		shape:loft(CFrame.identity, {
			{ y = 0.3, w = 1.2, d = 1.4 },
			{ y = -0.8, w = 1.9, d = 2.2, z = 0.1 },
			{ y = -2.7, w = 2.3, d = 3, z = 0.45 },
			{ y = -5.2, w = 1.5, d = 1.9, z = 0.2 },
			{ y = -7, w = 1, d = 1.2 },
		}, { color = Palette.navy, sides = { [5] = Palette.deep, [7] = Palette.deep } })
		-- The knee ends in a needle.
		shape:plate(
			facing(v3(0, 0.1, -1.4), v3(0, -0.22, -1)),
			P(-0.85, 0.3, -0.4, 1.2, 0, 3.3, 0.4, 1.2, 0.85, 0.3, 0.55, -1, 0, -1.7, -0.55, -1),
			0.6,
			{ color = Palette.orange, ridge = { v3(0, 2.2, 0.15), v3(0, -0.8, 0.55) } }
		)
		-- One long blade down the shin.
		shape:plate(
			facing(v3(0, -4, -1.35), v3(0, 0.1, -1)),
			P(-1.1, 2.5, -0.4, 1.7, 0, 1, 0.4, 1.7, 1.1, 2.5, 0.95, -0.6, 0.45, -2.5, 0, -3.7, -0.45, -2.5, -0.95, -0.6),
			0.55,
			{ color = Palette.orange, ridge = { v3(0, 0.7, 0.6), v3(0, -3, 0.25) } }
		)
		for _, s in { -1, 1 } do
			shape:plate(
				facing(v3(1.12 * s, -3.1, 0.1), v3(s, -0.06, 0)),
				P(-0.13, 1.2, 0.13, 1.2, 0.13, -1.5, -0.13, -1.5),
				0.3,
				{ glow = true }
			)
		end
		-- The wing on the calf.
		Fin(shape, facing(v3(0, -2.6, 1.7), Vector3.xAxis), {
			{ -0.3, -3.4, -0.4, -2.6, 0.5 },
			{ 1.4, -1, -0.3, -0.6 },
			{ 2.3, 1.3, 0.4, 1.9, 0.9 },
		}, v2(4, 5.4), { thick = 0.34, heart = { 1.4, 3.6 } })
	end)

	rig:pair("Foot", "Shin*", CFrame.new(0, -BONE, 0) * angles(rad(3), 0, rad(-2)), function(shape)
		hub(shape, 0.72, 1.7)
		-- From the ankle down to the ball of the foot; +Y of this frame is forward and down.
		shape:loft(along(v3(0, -0.55, 0.3), v3(0, -0.66, -1)), {
			{ y = -0.7, w = 1, d = 1.2 },
			{ y = 0.7, w = 1.7, d = 1.7 },
			{ y = 2.3, w = 1.9, d = 1.3 },
			{ y = 3.5, w = 1.6, d = 0.8 },
		}, { color = Palette.navy })
		shape:tube(
			CFrame.identity,
			{ v3(0, -2.55, -1.9), v3(0, -2.65, -3.2), v3(0, -3, -5.6) },
			{ v2(0.85, 0.5), v2(0.72, 0.42), v2(0, 0) },
			Vector3.yAxis,
			{ color = Palette.steel }
		)
		shape:plate(
			facing(v3(0, -1.1, -1.75), v3(0, 1, -0.72)),
			P(-0.75, -1.5, 0, -1.1, 0.75, -1.5, 1, 0, 0.55, 1.4, 0, 3.1, -0.55, 1.4, -1, 0),
			0.5,
			{ color = Palette.orange, ridge = { v3(0, -0.6, 0.3), v3(0, 1.7, 0.3) } }
		)
		for _, s in { -1, 1 } do
			shape:tube(
				CFrame.identity,
				{ v3(0.75 * s, -2.55, -1.8), v3(1.05 * s, -2.6, -2.8), v3(1.35 * s, -3, -4) },
				{ v2(0.3, 0.42), v2(0.26, 0.36), v2(0, 0) },
				Vector3.yAxis,
				{ color = Palette.steel }
			)
		end
		-- The heel.
		shape:tube(
			CFrame.identity,
			{ v3(0, -0.3, 0.7), v3(0, -1, 1.5), v3(0, -3.05, 1.9) },
			{ v2(0.45, 0.5), v2(0.34, 0.42), v2(0, 0) },
			v3(0, 0.4, 1),
			{ color = Palette.steel }
		)
	end)
end
