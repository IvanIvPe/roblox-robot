--!strict
-- The right forearm: a drum of broken rock around the cannon, with a claw of four talons that close into a beak.

local Mech = script.Parent.Parent.Parent
local Palette = require(Mech.Palette).Magma
local Rig = require(Mech.Rig)
local Shape = require(Mech.Shape)
local Cannon = require(script.Parent.Parent.Cannon)
local Rock = require(script.Parent.Rock)

local P = Shape.P
local v2, v3 = Vector2.new, Vector3.new

local LOOK: Cannon.Look = { colors = Palette, thick = 1.1 }

-- The middle of a quarter.
local OUT = v3(math.sqrt(0.5), 0, -math.sqrt(0.5))
local ACROSS = v3(0, 1, 0):Cross(OUT)

local function talon(shape: Shape.Shape)
	local path, inside = {}, {}
	for i, p in { v2(2.1, 0.2), v2(3.1, -1.2), v2(3.4, -2.9), v2(2.85, -4.7), v2(1.6, -6.2), v2(0.2, -7.2) } do
		path[i] = OUT * p.X + v3(0, p.Y, 0)
		inside[i] = OUT * math.max(p.X - 1.05, 0.12) + v3(0, p.Y + 0.35, 0)
	end
	-- Thick at the root, a sharp edge inside, a flat back.
	shape:tube(
		CFrame.identity,
		path,
		{ v2(0.95, 0.8), v2(1.15, 1), v2(1.1, 1), v2(0.85, 0.85), v2(0.55, 0.55), v2(0, 0) },
		OUT,
		{
			color = Palette.steel,
			bands = { [1] = Palette.iron, [2] = Rock.BLACK, [3] = Rock.BLACK, [5] = Palette.snow },
		},
		P(-0.6, 0.8, 0.6, 0.8, 1, 0, 0.3, -1, -0.3, -1, -1, 0)
	)
	-- Lava along the inside: it shines out between the talons.
	shape:tube(
		CFrame.identity,
		{ inside[1], inside[2], inside[3], inside[4], inside[5] },
		{ v2(0.5, 0.45), v2(0.75, 0.5), v2(0.7, 0.5), v2(0.45, 0.4), v2(0, 0) },
		OUT,
		{ glow = true }
	)
	-- The knuckle that holds it.
	shape:lathe(
		CFrame.fromMatrix(OUT * 2.5 + v3(0, -0.35, 0), OUT, ACROSS, OUT:Cross(ACROSS)),
		P(0.85, -1.5, 0.95, -1.3, 0.95, 1.3, 0.85, 1.5),
		8,
		{ color = Palette.iron, bands = { [1] = Palette.steel, [3] = Palette.steel } }
	)
end

-- A bent piece of rock between two edges, which are lists of (angle, height).
local function slab(shape: Shape.Shape, frame: CFrame, radius: number, top: { Vector2 }, bottom: { Vector2 })
	local rings = {}
	for i, slice in
		{
			{ edge = top, y = 0, r = radius - 0.2 },
			{ edge = top, y = -0.22, r = radius },
			{ edge = bottom, y = 0.22, r = radius + 0.06 },
			{ edge = bottom, y = 0, r = radius - 0.18 },
		}
	do
		local outer, inner = {}, {}
		for k, p in slice.edge do
			local angle = math.rad(p.X)
			local way = v3(math.sin(angle), 0, -math.cos(angle))
			outer[k] = way * slice.r + v3(0, p.Y + slice.y, 0)
			inner[#slice.edge + 1 - k] = way * (radius - 0.7) + v3(0, p.Y + slice.y, 0)
		end
		rings[i] = table.move(inner, 1, #inner, #outer + 1, outer)
	end
	shape:rings(frame, rings, { color = Rock.BLACK, line = 0.06 })
end

local function plate(shape: Shape.Shape, frame: CFrame, row: number, k: number)
	local grow = (k - 1) * 0.1
	shape:shell(frame, -41, 41, 4, {
		{ y = 0, r = 2.62 + grow },
		{ y = -0.4, r = 2.92 + grow },
		{ y = -3.4, r = 2.98 + grow },
		{ y = -3.75, r = 2.8 + grow },
	}, 0.35, { color = Rock.RED, bands = { [1] = Palette.steel } })
	shape:shell(frame, -29, 29, 2, {
		{ y = -0.75, r = 3.1 + grow },
		{ y = -3.2, r = 3.14 + grow },
	}, 0.4, { glow = true })
	-- Three loose pieces over the lava. On every other plate the crack runs the other way.
	local function edge(points: { Vector2 }): { Vector2 }
		if (row + k) % 2 == 0 then
			return points
		end
		local mirrored = {}
		for i, p in points do
			mirrored[#points + 1 - i] = v2(-p.X, p.Y)
		end
		return mirrored
	end
	slab(
		shape,
		frame,
		3.42 + grow,
		edge(P(-34, -0.35, -11, -0.35, 9, -0.35, 34, -0.35)),
		edge(P(-34, -1.05, -11, -2.15, 7, -1.4, 34, -2.25))
	)
	slab(shape, frame, 3.34 + grow, edge(P(-34, -1.4, -11, -2.5, 3, -1.95)), edge(P(-34, -3.6, -17, -3.6, -4, -3.6)))
	slab(shape, frame, 3.5 + grow, edge(P(9, -1.8, 20, -2.15, 34, -2.6)), edge(P(2, -3.6, 18, -3.6, 34, -3.6)))
end

return function(rig: Rig.Rig)
	Cannon.draw(rig, LOOK)
	Cannon.plates(rig, LOOK, plate)
	Cannon.weapon(rig, LOOK, talon)
end
