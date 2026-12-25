--!strict
-- The right forearm: square armour around the cannon and a war hammer in front, a block cut into four quarters with light
-- in the cuts.

local Mech = script.Parent.Parent.Parent
local Palette = require(Mech.Palette).Colossus
local Rig = require(Mech.Rig)
local Shape = require(Mech.Shape)
local Cannon = require(script.Parent.Parent.Cannon)
local Parts = require(script.Parent.Parts)

local facing = Shape.facing
local v2, v3 = Vector2.new, Vector3.new
local angles, rad = CFrame.Angles, math.rad

local LOOK: Cannon.Look = {
	colors = Palette,
	thick = 1.12,
	elbow = CFrame.new(0, -5.2, 0) * angles(rad(10), 0, rad(-5)),
}

-- Half of the hammer to the sides and to the front (its two faces), and how long it is.
local SIDE, FACE, LENGTH = 3.9, 5.6, 6.5
-- Half of the cut between two quarters.
local CUT = 0.17

-- One corner of a block: a slice of it at each of `heights`, `grow` studs smaller all around.
local function corner(
	shape: Shape.Shape,
	x: number,
	z: number,
	cut: number,
	slices: { { y: number, less: number } },
	options: Shape.Options
)
	local rings = {}
	for i, slice in slices do
		local a, b = x - slice.less, z - slice.less
		local c = math.min(x, z) * 0.2
		rings[i] = {
			v3(cut, slice.y, -cut),
			v3(cut, slice.y, -b),
			v3(a - c, slice.y, -b),
			v3(a, slice.y, -b + c),
			v3(a, slice.y, -cut),
		}
	end
	shape:rings(CFrame.identity, rings, options)
end

local function quarter(shape: Shape.Shape, index: number)
	-- Each quarter looks another way, so the long side changes from one to the next.
	local x, z = SIDE, FACE
	local long = index % 2 == 1
	if not long then
		x, z = FACE, SIDE
	end
	-- The neck, then the block between two brass bands.
	corner(shape, 3.1, 3.1, CUT, { { y = 0, less = 0.4 }, { y = -0.3, less = 0 }, { y = -0.9, less = 0 } }, {
		color = Palette.iron,
	})
	corner(shape, x, z, CUT, {
		{ y = -0.6, less = 0.55 },
		{ y = -1, less = 0.15 },
		{ y = 0.4 - LENGTH, less = 0.15 },
		{ y = -LENGTH, less = 0.55 },
	}, { color = Palette.iron, bands = { [1] = Palette.steel, [3] = Palette.steel } })
	for _, y in { -1.15, 1.15 - LENGTH } do
		corner(shape, x, z, CUT, {
			{ y = y, less = 0.2 },
			{ y = y - 0.12, less = -0.12 },
			{ y = y - 0.48, less = -0.12 },
			{ y = y - 0.6, less = 0.2 },
		}, { color = Palette.orange, line = 0.07 })
	end
	-- The light in the cuts: lines on both inner sides, close to the edge, so that they shine through the closed hammer.
	for _, side in
		{
			{ frame = facing(v3(CUT, 0, 0), -Vector3.xAxis), far = -z },
			{ frame = facing(v3(0, 0, -CUT), Vector3.zAxis), far = x },
		}
	do
		local function line(x1: number, y1: number, x2: number, y2: number)
			-- The corners of the hammer lie to the left on one side and to the right on the other one.
			local turn = if side.far < 0 then 1 else -1
			local a, b = math.min(x1 * turn, x2 * turn), math.max(x1 * turn, x2 * turn)
			shape:plate(side.frame, Shape.P(a, y2, b, y2, b, y1, a, y1), CUT * 1.6, { glow = true, bevel = 0 })
		end
		local far = math.abs(side.far)
		line(far - 0.75, 0.55 - LENGTH, far - 0.2, -1.05)
		line(1.6, 0.05 - LENGTH, far - 0.75, 0.55 - LENGTH)
		line(2.6, -LENGTH / 2 - 0.2, far - 0.75, -LENGTH / 2 + 0.1)
	end

	-- The face that strikes: a thick plate of steel. The other side gets a green one.
	local face = if long
		then CFrame.new(SIDE / 2 + 0.05, -LENGTH / 2 - 0.1, -FACE - 0.05)
		else CFrame.new(FACE + 0.05, -LENGTH / 2 - 0.1, -SIDE / 2 - 0.05) * angles(0, rad(-90), 0)
	Parts.slab(shape, face, SIDE / 2 - 0.3, 1.4, 1.5, {
		color = Palette.steel,
		edge = Palette.snow,
		cut = 0.35,
		inside = 0.2,
		bolt = 0,
	})
	local flank = if long
		then CFrame.new(SIDE - 0.1, -LENGTH / 2 - 0.1, -FACE / 2 - 0.1) * angles(0, rad(-90), 0)
		else CFrame.new(FACE / 2 + 0.1, -LENGTH / 2 - 0.1, -SIDE + 0.1)
	Parts.slab(shape, flank, FACE / 2 - 0.55, 1.3, 0.5, { cut = 0.35, inside = 0.2, bolt = 0.2 })
	-- A stud under each quarter.
	shape:lathe(
		CFrame.new(x * 0.42, -LENGTH + 0.1, -z * 0.42) * angles(rad(180), 0, 0),
		Shape.P(1, 0, 0.9, 0.45, 0, 1),
		4,
		{ color = Palette.orange, turn = 0.5 }
	)
end

-- Seen along the arm the armour is a square: every plate is one of its corners.
local function plate(shape: Shape.Shape, frame: CFrame, _: number, k: number)
	local half = 2.72 + (k - 1) * 0.08
	local function ring(y: number, less: number): { Vector3 }
		local size = half - less
		-- The middle of the side lies 45 degrees away from the corner.
		local side, tip = size * math.sqrt(0.5) - 0.06, 0.62
		local far = size * math.sqrt(2) - tip
		local deep = 2.5 * math.sqrt(0.5)
		return {
			v3(-side, y, -size * math.sqrt(0.5) - 0.06),
			v3(-tip, y, -far),
			v3(tip, y, -far),
			v3(side, y, -size * math.sqrt(0.5) - 0.06),
			v3(deep - 0.1, y, -deep - 0.02),
			v3(0, y, -2.5 * math.sqrt(2)),
			v3(-deep + 0.1, y, -deep - 0.02),
		}
	end
	shape:rings(frame, { ring(-0.05, 0.3), ring(-0.35, 0), ring(-3.4, 0), ring(-3.7, 0.3) }, {
		color = if k == 2 then Palette.navy else Parts.GREEN,
		bands = { [1] = Palette.orange, [3] = Palette.orange },
	})
	for _, s in { -1, 1 } do
		-- On both sides of the corner: a window with light, and bolts.
		local face = frame * angles(0, rad(-45 * s), 0) * CFrame.new(-0.92 * s, -1.85, -half)
		if k == 2 then
			Parts.bar(shape, face * CFrame.new(0.1 * s, 0, 0.02), 0.17, 1.05)
		else
			Parts.bolts(shape, face, 0, 0.19, { v2(-0.3 * s, 0.95), v2(-0.3 * s, -0.95) })
		end
	end
end

return function(rig: Rig.Rig)
	Cannon.draw(rig, LOOK)
	Cannon.plates(rig, LOOK, plate)
	Cannon.weapon(rig, LOOK, quarter)
end
