--!strict
-- The head: a small pointed helmet with one slit of light and a tall crest that sweeps back.

local Mech = script.Parent.Parent.Parent
local Palette = require(Mech.Palette).Volt
local Rig = require(Mech.Rig)
local Shape = require(Mech.Shape)
local Fin = require(script.Parent.Fin)

local P, facing = Shape.P, Shape.facing
local v2, v3 = Vector2.new, Vector3.new
local angles, rad = CFrame.Angles, math.rad

return function(rig: Rig.Rig)
	rig:add("Head", "Chest", CFrame.new(0, 8.7, -0.6) * angles(rad(-2), 0, 0), function(shape)
		shape:loft(CFrame.identity, {
			{ y = 0.1, w = 1.2, d = 1.5 },
			{ y = 1.1, w = 1.8, d = 2.3 },
			{ y = 2.3, w = 1.95, d = 2.6 },
			{ y = 3.1, w = 1.3, d = 2.1, z = 0.1 },
			{ y = 3.5, w = 0.5, d = 1.2, z = 0.2 },
		}, { color = Palette.navy })
		-- The dark band behind the slit.
		shape:plate(
			CFrame.new(0, 1.95, -1.15),
			P(-1.05, 0.7, 1.05, 0.7, 0.95, -0.6, -0.95, -0.6),
			0.5,
			{ color = Palette.deep, bevel = 0 }
		)
		shape:both(function(side)
			side:plate(
				facing(v3(0.55, 1.98, -1.42), v3(0.55, 0, -1)),
				P(-0.63, -0.3, 0.95, 0.12, 1.02, 0.5, -0.63, 0.1),
				0.24,
				{ glow = true }
			)
			-- Mask: two planes that meet in a sharp edge and end in a pointed chin.
			side:plate(
				facing(v3(0.5, 1.05, -1.42), v3(0.62, -0.12, -1)),
				P(-0.6, 0.45, 0.95, 0.75, 0.9, -0.1, 0.3, -0.9, -0.6, -1.55),
				0.35,
				{ color = Palette.orange, edge = Palette.snow }
			)
			side:plate(
				facing(v3(0.53, 2.72, -1.2), v3(0.5, 0.6, -1)),
				P(-0.62, -0.4, 1.15, 0.15, 1.25, 0.75, 0.2, 1.05, -0.62, 0.9),
				0.35,
				{ color = Palette.orange }
			)
			side:plate(
				facing(v3(1.05, 1.5, 0.1), v3(1, 0, -0.12)),
				P(-1, 0.6, 0.8, 1, 1.5, 0.4, 0.5, -0.6, -0.6, -0.9),
				0.35,
				{ color = Palette.rust }
			)
			-- Fins beside the crest.
			side:tube(
				CFrame.identity,
				{ v3(1, 1.9, 0.1), v3(1.45, 2.5, 1.1), v3(1.8, 3.6, 2.7), v3(1.95, 5.3, 4.6) },
				{ v2(0.2, 0.5), v2(0.2, 0.5), v2(0.14, 0.34), v2(0, 0) },
				v3(0, 1, -0.6),
				{ color = Palette.orange }
			)
		end)

		-- The crest: a white blade with a dark heart.
		Fin(shape, CFrame.new(0, 3, 0) * angles(0, rad(-90), 0), {
			{ -1.7, -0.6, 1.5, -0.6, 0.9 },
			{ -1.45, 0.5, 1.8, 0.1 },
			{ -0.2, 2.4, 2.5, 1.5, 0.9 },
			{ 2.4, 5.1, 3.9, 3.9, 0.6 },
		}, v2(6.2, 7.8), { thick = 0.42, heart = { 1.6, 4.4 }, light = { 1.9, 4 } })
		shape:scale(v3(1.2, 1.15, 1.2))
	end)
end
