--!strict
-- The head: low and wide, sunk between the shoulders, with the grille of a furnace for a mouth and the horns of a bull.

local Mech = script.Parent.Parent.Parent
local Palette = require(Mech.Palette).Magma
local Rig = require(Mech.Rig)
local Shape = require(Mech.Shape)
local Rock = require(script.Parent.Rock)

local P, facing = Shape.P, Shape.facing
local v2, v3 = Vector2.new, Vector3.new

-- A round slice for the horns.
local ROUND = P(0, 1, 0.8, 0.6, 1, -0.3, 0.5, -1, -0.5, -1, -1, -0.3, -0.8, 0.6)

return function(rig: Rig.Rig)
	rig:add("Head", "Chest", CFrame.new(0, 7.8, -3.3) * CFrame.Angles(math.rad(9), 0, 0), function(shape)
		shape:loft(CFrame.identity, {
			{ y = -0.5, w = 2.6, d = 2.4 },
			{ y = 0.4, w = 3.9, d = 3.4 },
			{ y = 1.9, w = 4.3, d = 3.7 },
			{ y = 2.8, w = 3.5, d = 3, z = 0.15 },
			{ y = 3.2, w = 2, d = 1.8, z = 0.3 },
		}, { color = Rock.RED })

		-- The dark hollow of the eyes.
		shape:plate(CFrame.new(0, 1.85, -1.75), P(-1.85, 0.5, 1.85, 0.5, 1.7, -0.45, -1.7, -0.45), 0.5, {
			color = Palette.deep:Lerp(Color3.new(0, 0, 0), 0.6),
			bevel = 0,
		})
		-- The mouth: fire behind teeth of iron.
		local mouth = facing(v3(0, 0.45, -1.8), v3(0, -0.08, -1))
		shape:plate(mouth, P(-1.55, 0.6, 1.55, 0.6, 1.15, -0.75, -1.15, -0.75), 0.5, { glow = true })
		for i = -2, 2 do
			shape:plate(
				mouth * CFrame.new(i * 0.56, -0.05, -0.28),
				P(-0.13, 0.7, 0.13, 0.7, 0.1, -0.75, -0.1, -0.75),
				0.32,
				{ color = Palette.steel, bevel = 0.06, line = 0.05 }
			)
		end
		shape:plate(mouth * CFrame.new(0, -1.05, -0.2), P(-1.6, 0.42, 1.6, 0.42, 1.05, -0.5, -1.05, -0.5), 0.75, {
			color = Rock.BLACK,
			ridge = { v3(-0.6, 0, 0.2), v3(0.6, 0, 0.2) },
		})

		shape:both(function(side)
			side:plate(
				facing(v3(0.98, 1.82, -2.05), v3(0.22, 0, -1)),
				P(-0.62, -0.2, 0.72, 0.36, 0.78, 0, 0.4, -0.24, -0.5, -0.36),
				0.2,
				{ glow = true }
			)
			-- One heavy brow, low over the nose.
			side:plate(
				facing(v3(1.15, 2.5, -1.75), v3(0.25, 0.35, -1)),
				P(-1.2, -0.62, 1.35, 0.1, 1.3, 0.85, -1.2, 0.75),
				0.8,
				{ color = Rock.BLACK, ridge = { v3(-1, 0, 0.15), v3(0.9, 0.45, 0.25) } }
			)
			-- Cheeks around the grille.
			side:plate(
				facing(v3(1.85, 0.5, -1.35), v3(0.75, -0.05, -1)),
				P(-0.6, 0.85, 0.9, 1.1, 1.1, -0.1, 0.3, -1.2, -0.75, -1),
				0.55,
				{ color = Rock.BLACK }
			)
			side:plate(
				facing(v3(2.2, 1.3, 0.2), Vector3.xAxis),
				P(-1.1, 1, 1.1, 0.9, 1.2, -0.7, -0.8, -1.1),
				0.4,
				{ color = Palette.iron }
			)
			-- Horns: out of the temples, then forward.
			side:tube(
				CFrame.identity,
				{
					v3(1.8, 2.1, 0.2),
					v3(2.6, 2.4, 0.4),
					v3(3.7, 2.8, 0.3),
					v3(4.7, 3.6, -0.6),
					v3(5, 4.7, -2),
					v3(4.6, 5.7, -3.5),
				},
				{
					v2(0.95, 0.95),
					v2(0.95, 0.95),
					v2(0.82, 0.82),
					v2(0.66, 0.66),
					v2(0.42, 0.42),
					v2(0, 0),
				},
				v3(0, 1, 0.2),
				{
					color = Palette.snow,
					bands = { [1] = Palette.iron, [2] = Palette.steel, [3] = Palette.steel },
				},
				ROUND
			)
		end)
		-- A crack across the forehead.
		Rock.vein(
			shape,
			facing(v3(0, 2.98, -1.02), v3(0, 0.85, -0.5)),
			{ v2(-0.7, 0.3), v2(-0.2, -0.15), v2(0.2, 0.25), v2(0.6, -0.25) },
			0.2
		)
		shape:scale(v3(1.12, 1.12, 1.12))
	end)
end
