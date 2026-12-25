--!strict
-- The right forearm: slim white scales around the cannon and a long sword in front, that splits along its middle.

local Mech = script.Parent.Parent.Parent
local Palette = require(Mech.Palette).Volt
local Rig = require(Mech.Rig)
local Shape = require(Mech.Shape)
local Cannon = require(script.Parent.Parent.Cannon)
local Fin = require(script.Parent.Fin)
local Sword = require(script.Parent.Sword)

local P, facing = Shape.P, Shape.facing
local v2, v3 = Vector2.new, Vector3.new
local angles, rad = CFrame.Angles, math.rad

local LOOK: Cannon.Look = {
	colors = Palette,
	thick = 0.78,
	-- Long needles instead of petals.
	flap = function(shape)
		shape:plate(
			CFrame.new(0, -0.7, -0.1),
			P(-0.38, 0.7, 0.38, 0.7, 0.48, -0.2, 0, -1.9, -0.48, -0.2),
			0.24,
			{ color = Palette.orange, bevel = 0.08, line = 0.07 }
		)
		shape:plate(CFrame.new(0, -0.7, -0.26), P(-0.1, 0.4, 0.1, 0.4, 0.05, -1, -0.05, -1), 0.1, { glow = true })
	end,
}

local LENGTH = 10.6

local function quarter(shape: Shape.Shape, index: number)
	-- A quarter of the round guard that hides the mouth of the cannon.
	local rings = {}
	for i, slice in { { 0.05, 2 }, { -0.5, 2.2 }, { -1.6, 1.6 }, { -2.7, 0.75 } } do
		local ring = { v3(0, slice[1], 0) }
		for k = 0, 3 do
			local angle = rad(30 * k)
			table.insert(ring, v3(math.sin(angle) * slice[2], slice[1], -math.cos(angle) * slice[2]))
		end
		rings[i] = ring
	end
	shape:rings(CFrame.identity, rings, {
		color = Palette.iron,
		bands = { [1] = Palette.steel, [2] = Palette.navy },
		line = 0.06,
	})

	-- From here +X is the middle of the quarter.
	local out = angles(0, rad(45), 0)
	if index % 2 == 1 then
		Sword.half(shape, out * CFrame.new(0, -0.3, 0), LENGTH - 0.3, 1.75)
	else
		local way = out.RightVector
		local guard = facing(way * 1.5 - Vector3.yAxis * 1.9, way - Vector3.yAxis * 0.42)
		shape:plate(guard, P(-0.8, 1.9, 0.8, 1.9, 1.25, 0.5, 0.55, -1, 0, -3, -0.55, -1, -1.25, 0.5), 0.45, {
			color = Palette.orange,
			ridge = { v3(0, 1, 0.2), v3(0, -1.4, 0.3) },
		})
		shape:plate(guard * CFrame.new(0, 0.2, -0.42), P(-0.12, 0.9, 0.12, 0.9, 0.08, -1, -0.08, -1), 0.22, {
			glow = true,
		})
	end
end

local function plate(shape: Shape.Shape, frame: CFrame, row: number, k: number)
	-- The last scales are shorter, so that they stay behind the collar.
	local tail = if k == 3 then 0.3 else 1
	shape:shell(frame, -39, 39, 3, {
		{ y = 0, r = 2.6, point = -0.4 },
		{ y = -0.5, r = 2.95, point = -0.4 },
		{ y = -3.3, r = 3.02, point = -tail },
		{ y = -3.75, r = 2.8, point = -tail },
	}, 0.35, { color = Palette.navy, bands = { [1] = Palette.steel } })
	-- A white scale with its point to the front, and a line of light down its fold.
	shape:shell(frame, -25, 25, 2, {
		{ y = -0.5, r = 3, point = 0.55 },
		{ y = -0.9, r = 3.3, point = 0.45 },
		{ y = -2.7, r = 3.3, point = -1.4 * tail },
		{ y = -3, r = 3.05, point = -1.7 * tail },
	}, 0.45, { color = if row == 3 then Palette.rust else Palette.orange })
	shape:plate(frame * CFrame.new(0, -2, -3.3), P(-0.16, 1.1, 0.16, 1.1, 0.11, -1.3, -0.11, -1.3), 0.3, {
		glow = true,
	})
	if k == 1 and row <= 2 then
		-- Fins at the elbow that point back.
		Fin(shape, frame * CFrame.new(0, -1, -3.1) * angles(0, rad(90), 0), {
			{ -0.2, -1.5, -0.3, 0.6 },
			{ 0.9, -0.6, 0.2, 1.3 },
			{ 1.8, 1.4, 0.95, 2.2, 0.8 },
		}, v2(2.8, 5), { thick = 0.28 })
	end
end

return function(rig: Rig.Rig)
	Cannon.draw(rig, LOOK)
	Cannon.plates(rig, LOOK, plate)
	Cannon.weapon(rig, LOOK, quarter)
end
