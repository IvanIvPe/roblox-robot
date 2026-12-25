--!strict
-- What the whole body of Magma Breaker is made of: broken rock with lava behind the cracks, lines of lava, rivets.

local Mech = script.Parent.Parent.Parent
local Palette = require(Mech.Palette).Magma
local Shape = require(Mech.Shape)

local P = Shape.P
local v2, v3 = Vector2.new, Vector3.new
local angles, rad = CFrame.Angles, math.rad

local Rock = {}

-- Black rock, and the crimson armour under it.
Rock.BLACK, Rock.RED = Palette.orange, Palette.navy

-- A crack: a line from one point to another. It only breaks the piece in which its middle lies.
export type Crack = { number }

local GAP, JAG = 0.28, 0.24

local function area(outline: { Vector2 }): number
	local sum = 0
	for i, p in outline do
		sum += p:Cross(outline[i % #outline + 1])
	end
	return math.abs(sum) / 2
end

local function middle(outline: { Vector2 }): Vector2
	local sum = Vector2.zero
	for _, p in outline do
		sum += p
	end
	return sum / #outline
end

local function contains(outline: { Vector2 }, point: Vector2): boolean
	local inside = false
	for i, p in outline do
		local q = outline[i % #outline + 1]
		if (p.Y > point.Y) ~= (q.Y > point.Y) then
			if point.X < p.X + (point.Y - p.Y) / (q.Y - p.Y) * (q.X - p.X) then
				inside = not inside
			end
		end
	end
	return inside
end

-- What of an outline lies on one side (1 or -1) of a crack. The new edge gets a zigzag.
local function cut(outline: { Vector2 }, from: Vector2, way: Vector2, side: number): { Vector2 }
	local normal = v2(-way.Y, way.X)
	local result, leave = {}, 0
	for i, p in outline do
		local q = outline[i % #outline + 1]
		local a = (p - from):Dot(normal) * side - GAP / 2
		local b = (q - from):Dot(normal) * side - GAP / 2
		if a >= 0 then
			table.insert(result, p)
		end
		if a * b < 0 then
			table.insert(result, p:Lerp(q, a / (a - b)))
			leave = if a > 0 then #result else leave
		end
	end
	if leave > 0 then
		local p, q = result[leave], result[leave % #result + 1]
		local length = (q - p):Dot(way)
		if math.abs(length) > 1.6 then
			local jag = normal * JAG * (if length > 0 then 1 else -1)
			table.insert(result, leave + 1, p:Lerp(q, 0.4) + jag)
			table.insert(result, leave + 2, p:Lerp(q, 0.6) - jag)
		end
	end
	return result
end

-- A plate that is broken into pieces, with lava behind it. `outline` must be convex.
function Rock.plate(
	shape: Shape.Shape,
	frame: CFrame,
	outline: { Vector2 },
	thickness: number,
	cracks: { Crack },
	color: Color3?
)
	local pieces = { outline }
	for _, crack in cracks do
		local a, b = v2(crack[1], crack[2]), v2(crack[3], crack[4])
		local way = (b - a).Unit
		for i, piece in pieces do
			if contains(piece, (a + b) / 2) then
				local one, two = cut(piece, a, way, 1), cut(piece, a, way, -1)
				if area(one) > 0.1 and area(two) > 0.1 then
					pieces[i] = one
					table.insert(pieces, two)
				end
				break
			end
		end
	end

	local center = middle(outline)
	local lava = {}
	for i, p in outline do
		lava[i] = center + (p - center) * 0.88
	end
	shape:plate(frame, lava, thickness * 0.45, { glow = true })
	for i, piece in pieces do
		-- No two pieces stand out equally far.
		local lift = (i * 0.37 % 1) * 0.26
		local top = middle(piece)
		shape:plate(frame * CFrame.new(0, 0, -lift / 2), piece, thickness + lift, {
			color = color or Rock.BLACK,
			bevel = 0.13,
			line = 0.06,
			peak = v3(top.X, top.Y, 0.1 + lift * 0.4),
		})
	end
end

-- A thin line of lava along a zigzag; `frame` lies in the surface and looks out of it.
function Rock.vein(shape: Shape.Shape, frame: CFrame, points: { Vector2 }, width: number)
	local left, right = {}, {}
	for i, p in points do
		local way = (points[math.min(i + 1, #points)] - points[math.max(i - 1, 1)]).Unit
		local half = if i == 1 or i == #points then width * 0.12 else width / 2
		local side = v2(-way.Y, way.X) * half
		left[i] = p + side
		table.insert(right, 1, p - side)
	end
	shape:plate(frame, table.move(right, 1, #right, #left + 1, left), 0.16, { glow = true })
end

function Rock.rivets(shape: Shape.Shape, frame: CFrame, points: { Vector2 }, size: number)
	for _, p in points do
		shape:lathe(
			frame * CFrame.new(p.X, p.Y, 0) * angles(rad(-90), 0, 0),
			P(size, -0.1, size, size * 0.4, size * 0.5, size * 0.85, 0, size * 0.85),
			6,
			{ color = Palette.steel, line = 0.045 }
		)
	end
end

-- A round joint lying on its side, with a glowing ring on the outside.
function Rock.hub(shape: Shape.Shape, position: Vector3, radius: number, width: number)
	local frame = Shape.along(position, Vector3.xAxis)
	local w = width / 2
	shape:lathe(frame, P(radius * 0.8, -w, radius, -w + 0.25, radius, w - 0.25, radius * 0.8, w), 10, {
		color = Palette.iron,
		bands = { [1] = Palette.steel, [3] = Palette.steel },
	})
	shape:lathe(frame, P(radius * 0.6, w - 0.1, radius * 0.6, w + 0.06), 10, { glow = true })
	shape:lathe(frame, P(radius * 0.38, w, radius * 0.38, w + 0.16, 0, w + 0.2), 8, { color = Palette.iron })
end

return Rock
