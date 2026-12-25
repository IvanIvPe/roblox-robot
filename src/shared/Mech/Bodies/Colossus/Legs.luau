--!strict
-- Legs like the pillars of a bridge, and blocks of a bunker for feet.

local Mech = script.Parent.Parent.Parent
local Palette = require(Mech.Palette).Colossus
local Rig = require(Mech.Rig)
local Shape = require(Mech.Shape)
local Parts = require(script.Parent.Parts)

local P, facing, along = Shape.P, Shape.facing, Shape.along
local v2, v3 = Vector2.new, Vector3.new
local angles, rad = CFrame.Angles, math.rad

return function(rig: Rig.Rig)
	rig:pair("Thigh", "Hips", CFrame.new(4.5, -0.8, 0) * angles(rad(4), rad(-8), rad(5)), function(shape)
		shape:loft(CFrame.identity, {
			{ y = 1.3, w = 2.4, d = 2.8 },
			{ y = 0.2, w = 4.1, d = 4.4 },
			{ y = -1.4, w = 4.9, d = 5.1 },
			{ y = -4, w = 4.9, d = 4.9 },
			{ y = -5.2, w = 3.2, d = 3.4 },
		}, { color = Palette.navy, bands = { [4] = Palette.deep } })
		Parts.slab(shape, CFrame.new(0, -3, -2.65), 1.6, 1.4, 0.6, { color = Palette.iron, edge = Palette.steel })
		local outside = facing(v3(2.6, -3.1, 0), Vector3.xAxis)
		Parts.slab(shape, outside, 1.75, 1.45, 0.6, { color = Palette.iron, edge = Palette.steel, bolt = 0 })
		Parts.bar(shape, outside * CFrame.new(0, 0, -0.25), 1, 0.16)
	end)

	rig:pair("Shin", "Thigh*", CFrame.new(0, -5.6, 0) * angles(rad(-6), rad(2), rad(-4)), function(shape)
		Parts.axle(shape, Vector3.zero, 1.8, 4.9)
		shape:loft(CFrame.identity, {
			{ y = 0.2, w = 2.8, d = 3.2 },
			{ y = -1, w = 4.8, d = 4.8 },
			{ y = -2.2, w = 5.6, d = 5.4 },
			{ y = -4.6, w = 6, d = 5.8 },
			{ y = -5.7, w = 4, d = 4.2 },
		}, { color = Palette.navy, bands = { [4] = Palette.deep } })
		-- The knee: a brass block that takes the blow.
		local knee = facing(v3(0, 0.25, -2.2), v3(0, 0.1, -1))
		shape:plate(
			knee,
			P(-1.6, 1.6, 1.6, 1.6, 2.2, 0.8, 2.2, -0.9, 1.4, -1.7, -1.4, -1.7, -2.2, -0.9, -2.2, 0.8),
			1.1,
			{
				color = Palette.orange,
				bevel = 0.3,
			}
		)
		Parts.bolts(shape, knee, 0.55, 0.24, { v2(-1.25, 0.75), v2(1.25, 0.75), v2(-1.1, -0.85), v2(1.1, -0.85) })
		-- The front of the pillar, with a line of light on both edges.
		local front = facing(v3(0, -3.55, -2.85), v3(0, 0.05, -1))
		Parts.slab(shape, front, 2.3, 1.75, 0.8, { bevel = 0.28, cut = 0.5 })
		shape:both(function(side)
			Parts.bar(side, facing(v3(2.7, -3.4, -2.35), v3(1, 0, -1)), 0.15, 1.2)
		end)
		local outside = facing(v3(3.05, -3.3, 0.1), v3(1, 0.07, 0))
		Parts.slab(shape, outside, 1.7, 1.6, 0.6, { bevel = 0.24, cut = 0.45 })
		-- The base of the pillar.
		shape:loft(CFrame.new(0, -5, 0), {
			{ y = -0.5, w = 6, d = 5.8, c = 0.9 },
			{ y = -0.3, w = 6.6, d = 6.4, c = 1 },
			{ y = 0.25, w = 6.6, d = 6.4, c = 1 },
			{ y = 0.45, w = 6, d = 5.8, c = 0.9 },
		}, { color = Palette.orange, bands = { [1] = Palette.rust, [3] = Palette.rust } })
		-- Two pistons behind.
		for _, x in { -1.2, 1.2 } do
			local rod = along(v3(x, -4.4, 3.1), v3(0, 1, -0.12))
			shape:lathe(rod, P(0.5, 0, 0.5, 2), 8, { color = Palette.iron })
			shape:lathe(rod, P(0.28, 2, 0.28, 3.7), 8, { color = Palette.steel })
		end
	end)

	rig:pair("Foot", "Shin*", CFrame.new(0, -5.6, 0) * angles(rad(2), 0, rad(-2)), function(shape)
		Parts.axle(shape, v3(0, -0.1, 0), 1.2, 3.6)
		-- Along the foot: +Y of this frame is forward, +Z is up.
		local forward = angles(rad(-90), 0, 0)
		shape:loft(forward, {
			{ y = -3.4, w = 5.2, d = 1.5, z = -1.8, c = 0.4 },
			{ y = -2.6, w = 6.4, d = 2, z = -1.55, c = 0.5 },
			{ y = 1.2, w = 6.8, d = 2.1, z = -1.5, c = 0.5 },
			{ y = 3.2, w = 6.8, d = 1.1, z = -2, c = 0.35 },
			{ y = 3.8, w = 6, d = 0.7, z = -2.15, c = 0.2 },
		}, { color = Palette.navy })
		-- The slope in front, with a slit like in a bunker.
		local slope = facing(v3(0, -0.95, -2.15), v3(0, 1, -0.5))
		shape:plate(slope, P(-2.4, -1.3, 2.4, -1.3, 2.9, 0.3, 2.6, 1.2, -2.6, 1.2, -2.9, 0.3), 0.6, {
			color = Parts.GREEN,
			edge = Palette.orange,
			bevel = 0.26,
		})
		Parts.bar(shape, slope * CFrame.new(0, 0.1, -0.26), 1.3, 0.16)
		Parts.bolts(shape, slope, 0.3, 0.2, { v2(-1.85, 0.6), v2(1.85, 0.6) })
		-- One wide block of brass in front, with a steel edge on the ground.
		shape:loft(CFrame.new(0, -1.95, -4), {
			{ y = -0.6, w = 6.6, d = 2.6, c = 0.7 },
			{ y = 0.05, w = 6.6, d = 2.6, c = 0.7 },
			{ y = 0.65, w = 5.8, d = 1.5, z = 0.45, c = 0.4 },
		}, { color = Palette.orange, bands = { [1] = Palette.steel } })
		for _, x in { -1.3, 1.3 } do
			shape:box(CFrame.new(x, -1.75, -5.05), v3(0.9, 1.1, 0.6), { color = Palette.iron, line = 0.07 })
		end
		shape:both(function(side)
			local wall = facing(v3(3.35, -1.55, -0.6), v3(1, 0.1, 0))
			Parts.slab(side, wall, 2.3, 0.75, 0.5, { cut = 0.35, bevel = 0.18, inside = 0.3, bolt = 0.16 })
		end)
		shape:box(CFrame.new(0, -1.7, 3.5), v3(3.4, 1.5, 0.9), { color = Palette.steel })
	end)
end
