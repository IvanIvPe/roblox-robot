--!strict
-- The right forearm: a thick drum of armour around the cannon, with a drill in front.

local Mech = script.Parent.Parent.Parent
local Palette = require(Mech.Palette).Frost
local Rig = require(Mech.Rig)
local Shape = require(Mech.Shape)
local Cannon = require(script.Parent.Parent.Cannon)

local P = Shape.P
local v3 = Vector3.new
local angles, rad = CFrame.Angles, math.rad

local LOOK: Cannon.Look = { colors = Palette, thick = 1 }

local function drillQuarter(shape: Shape.Shape)
	-- A quarter of a twisted cone. The radius grows towards one end of each slice: that step is the cutting edge.
	local steps, corners = 9, 5
	local length, radius = 7.2, 2.6
	local rings = {}
	for i = 0, steps - 1 do
		local t = i / steps
		local size = radius * (1 - t) ^ 0.95
		local ring = { v3(0, -t * length, 0) }
		for k = 0, corners - 1 do
			local s = k / (corners - 1)
			local angle = rad(90 * s + 150 * t)
			local r = size * (0.72 + 0.28 * s ^ 1.6)
			table.insert(ring, v3(math.sin(angle) * r, -t * length, -math.cos(angle) * r))
		end
		table.insert(rings, ring)
	end
	table.insert(rings, { v3(0, -length, 0) })
	shape:rings(CFrame.identity, rings, {
		color = Palette.steel,
		sides = { [4] = Palette.steel, [6] = Palette.orange, [5] = Palette.orange, [2] = Palette.iron },
		line = 0.06,
	})
end

local function plate(shape: Shape.Shape, frame: CFrame, row: number, k: number)
	local grow = (k - 1) * 0.1
	shape:shell(
		frame,
		-40,
		40,
		4,
		{
			{ y = 0, r = 2.62 + grow, point = -0.5 },
			{ y = -0.5, r = 2.98 + grow, point = -0.5 },
			{ y = -3.3, r = 3.12 + grow, point = -1 },
			{ y = -3.75, r = 2.85 + grow, point = -1 },
		},
		0.35,
		{
			color = Palette.navy,
			bands = { [1] = Palette.steel },
		}
	)
	-- The spine: orange, ending in a pick that points back.
	shape:shell(frame, -15, 15, 2, {
		{ y = -0.3, r = 3.12 + grow, point = 0.5 },
		{ y = -0.8, r = 3.4 + grow, point = 0.3 },
		{ y = -3.5, r = 3.5 + grow, point = -0.9 },
		{ y = -3.9, r = 3.2 + grow, point = -1 },
	}, 0.5, { color = Palette.orange })
	if row == 1 or row == 4 or k == 1 then
		shape:plate(
			frame * CFrame.new(0, -1.5, -3.3 - grow) * angles(0, rad(90), 0),
			P(-0.2, -1.3, 0.35, -1.1, 1.5, 1.3, 0.35, 0.5, -0.2, 0.7),
			0.36,
			{ color = Palette.rust, bevel = 0.08 }
		)
	end
	-- Two slanted bars of light on each side of the spine.
	local function out(angle: number, radius: number, y: number): Vector3
		return v3(math.sin(rad(angle)) * radius, y, -math.cos(rad(angle)) * radius)
	end
	for _, s in { -1, 1 } do
		for bar = 0, 1 do
			local y = -1.35 - bar * 0.62
			local rings = {}
			for i, radius in { v3(3.22, 3.18) + v3(grow, grow), v3(2.8, 2.8) } do
				rings[i] = {
					out(s * 20, radius.X, y),
					out(s * 34, radius.Y, y + 0.5),
					out(s * 34, radius.Y, y + 0.24),
					out(s * 20, radius.X, y - 0.26),
				}
			end
			shape:rings(frame, rings, { glow = true })
		end
	end
end

return function(rig: Rig.Rig)
	Cannon.draw(rig, LOOK)
	Cannon.plates(rig, LOOK, plate)
	Cannon.weapon(rig, LOOK, drillQuarter)
end
