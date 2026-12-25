--!strict
-- Short thick legs in wide iron boots.

local Mech = script.Parent.Parent.Parent
local Palette = require(Mech.Palette).Magma
local Rig = require(Mech.Rig)
local Shape = require(Mech.Shape)
local Rock = require(script.Parent.Rock)

local P, facing, along = Shape.P, Shape.facing, Shape.along
local v2, v3 = Vector2.new, Vector3.new
local angles, rad = CFrame.Angles, math.rad

return function(rig: Rig.Rig)
	rig:pair("Thigh", "Hips", CFrame.new(4.7, -0.9, 0) * angles(rad(5), rad(-12), rad(12)), function(shape)
		shape:loft(CFrame.identity, {
			{ y = 1.2, w = 2.2, d = 2.6 },
			{ y = 0, w = 3.8, d = 4.2 },
			{ y = -2.1, w = 4.7, d = 4.9 },
			{ y = -4.3, w = 4.1, d = 4.3 },
			{ y = -5.5, w = 2.8, d = 3 },
		}, { color = Rock.RED, sides = { [5] = Palette.deep, [7] = Palette.deep } })
		Rock.plate(
			shape,
			facing(v3(0.1, -2.9, -2.4), v3(0.05, -0.05, -1)),
			P(-1.5, 1.7, 1.5, 1.7, 1.9, 0, 1.2, -1.7, -1.2, -1.7, -1.9, 0),
			0.7,
			{ { -1.7, -0.9, 1.6, 1 }, { 0, 0, 0.8, -1.7 } }
		)
		shape:plate(
			facing(v3(2.35, -2.6, 0), v3(1, 0.05, 0)),
			P(-1.5, 1.4, 1.5, 1.4, 1.7, -0.4, 0.8, -1.9, -0.8, -1.9, -1.7, -0.4),
			0.5,
			{ color = Palette.iron }
		)
		shape:plate(
			facing(v3(2.62, -2.6, 0), v3(1, 0.05, 0)),
			P(-0.9, 0.2, 0.9, 0.2, 0.7, -0.2, -0.7, -0.2),
			0.24,
			{ glow = true }
		)
	end)

	rig:pair("Shin", "Thigh*", CFrame.new(0, -5.8, 0) * angles(rad(-7), rad(2), rad(-7)), function(shape)
		Rock.hub(shape, Vector3.zero, 1.45, 3.7)
		-- A boot that gets wider towards the ground.
		shape:loft(CFrame.identity, {
			{ y = 0.4, w = 2.2, d = 2.4 },
			{ y = -0.9, w = 3.6, d = 3.9, z = 0.2 },
			{ y = -2.9, w = 4.5, d = 4.8, z = 0.35 },
			{ y = -4.7, w = 5, d = 5.3, z = 0.3 },
			{ y = -5.5, w = 4.2, d = 4.4, z = 0.2 },
		}, { color = Rock.RED, sides = { [5] = Palette.deep } })
		shape:loft(CFrame.identity, {
			{ y = -5.3, w = 5.2, d = 5.5, z = 0.3 },
			{ y = -5.1, w = 5.5, d = 5.8, z = 0.3 },
			{ y = -4.5, w = 5.4, d = 5.7, z = 0.3 },
			{ y = -4.3, w = 5, d = 5.3, z = 0.3 },
		}, { color = Palette.iron, bands = { [1] = Palette.steel, [3] = Palette.steel } })
		-- The knee: a boulder with a hot middle.
		local knee = facing(v3(0, 0.25, -1.95), v3(0, 0.16, -1))
		shape:plate(
			knee,
			P(-1.5, 0.9, -0.8, 1.7, 0.8, 1.7, 1.5, 0.9, 1.5, -0.7, 0.7, -1.6, -0.7, -1.6, -1.5, -0.7),
			0.9,
			{
				color = Rock.BLACK,
				bevel = 0.35,
			}
		)
		shape:lathe(knee * CFrame.new(0, 0.05, -0.45) * angles(rad(-90), 0, 0), P(0.75, -0.1, 0.75, 0.12), 8, {
			glow = true,
		})
		shape:lathe(
			knee * CFrame.new(0, 0.05, -0.45) * angles(rad(-90), 0, 0),
			P(0.45, 0, 0.45, 0.3, 0.2, 0.45, 0, 0.45),
			6,
			{ color = Palette.steel, line = 0.05 }
		)
		Rock.plate(
			shape,
			facing(v3(0, -3.05, -2.35), v3(0, 0.1, -1)),
			P(-1.5, 1.3, 1.5, 1.3, 2, -0.6, 1.8, -1.35, -1.8, -1.35, -2, -0.6),
			0.8,
			{ { -1.3, 1.2, 0.7, -1.4 }, { -0.2, 0, 1.8, 0.4 } },
			Rock.RED
		)
		Rock.plate(
			shape,
			facing(v3(2.45, -2.9, 0.3), v3(1, 0.14, 0)),
			P(-1.6, 1.5, 1.4, 1.6, 2, -0.6, 1.7, -1.3, -1.7, -1.3, -2, -0.6),
			0.6,
			{ { -1.8, -0.5, 1.6, 0.8 } }
		)
		-- A pipe up the calf.
		shape:tube(
			CFrame.identity,
			{ v3(0, -4.2, 2.8), v3(0, -3.2, 3.5), v3(0, -1.4, 3.3), v3(0, -0.1, 3.1) },
			{ v2(0.55, 0.55), v2(0.55, 0.55), v2(0.55, 0.55), v2(0.72, 0.72) },
			Vector3.xAxis,
			{ color = Palette.steel, bands = { [1] = Palette.iron, [3] = Palette.iron } },
			P(-0.4, 1, 0.4, 1, 1, 0.4, 1, -0.4, 0.4, -1, -0.4, -1, -1, -0.4, -1, 0.4)
		)
		shape:lathe(along(v3(0, -0.12, 3.1), v3(0, 1, -0.15)), P(0.45, 0, 0.45, 0.12), 8, { glow = true })
	end)

	rig:pair("Foot", "Shin*", CFrame.new(0, -5.7, 0) * angles(rad(3), 0, rad(-2)), function(shape)
		Rock.hub(shape, Vector3.zero, 1.1, 3)
		-- Along the foot: +Y of this frame is forward, +Z is up.
		local forward = angles(rad(-90), 0, 0)
		shape:loft(forward, {
			{ y = -3, w = 3.2, d = 1.7, z = -1.6 },
			{ y = -1.7, w = 4.4, d = 2.8, z = -1.1 },
			{ y = 1.3, w = 4.8, d = 2.7, z = -1.15 },
			{ y = 3.1, w = 4.7, d = 1.7, z = -1.65 },
		}, { color = Rock.RED })
		-- The sole.
		shape:loft(CFrame.identity, {
			{ y = -2.85, w = 4.8, d = 7, z = -0.2, c = 1 },
			{ y = -2.35, w = 5.2, d = 7.4, z = -0.2, c = 1 },
			{ y = -2.1, w = 4.9, d = 7, z = -0.2, c = 1 },
		}, { color = Palette.iron })
		Rock.plate(
			shape,
			facing(v3(0, -0.15, -2.1), v3(0, 1, -0.5)),
			P(-1.7, -1.4, 1.7, -1.4, 2, 0.2, 1.4, 1.4, -1.4, 1.4, -2, 0.2),
			0.6,
			{ { -1.8, 0.6, 1.8, -0.6 } }
		)
		-- A cap of steel, split in two like a hoof.
		for _, i in { -1, 1 } do
			shape:loft(CFrame.new(i * 1.32, -1.65, 0) * angles(0, rad(-5 * i), 0) * forward, {
				{ y = 2.2, w = 2.4, d = 2.5, c = 0.3 },
				{ y = 3.7, w = 2.5, d = 2.4, c = 0.3 },
				{ y = 4.1, w = 2.5, d = 2.2, z = -0.1, c = 0.3 },
				{ y = 5.6, w = 2.1, d = 0.9, z = -0.75, c = 0.2 },
			}, { color = Palette.iron, bands = { [2] = Palette.steel } })
		end
		shape:both(function(side)
			side:plate(
				facing(v3(2.4, -1.1, 0), v3(1, 0.3, 0)),
				P(-1.7, -0.7, 1.9, -0.7, 1.5, 0.7, -1.1, 0.8),
				0.5,
				{ color = Rock.BLACK }
			)
		end)
	end)
end
