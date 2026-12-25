--!strict
-- What all of the fortress is made of: thick slabs with cut corners, held by bolts.

local Mech = script.Parent.Parent.Parent
local Palette = require(Mech.Palette).Colossus
local Shape = require(Mech.Shape)

local P = Shape.P
local v2 = Vector2.new
local angles, rad = CFrame.Angles, math.rad

local Parts = {}

-- A lighter, yellower army green for the plates in front, so that they stand out from the body behind them.
Parts.GREEN = Palette.navy:Lerp(Color3.fromRGB(196, 196, 96), 0.3)

-- A rectangle with cut corners; `w` and `h` are half of its size.
function Parts.cut(w: number, h: number, c: number): { Vector2 }
	return P(-w + c, h, w - c, h, w, h - c, w, -h + c, w - c, -h, -w + c, -h, -w, -h + c, -w, h - c)
end

-- Bolts on the front of a plate whose face lies `out` studs in front of `frame`.
function Parts.bolts(shape: Shape.Shape, frame: CFrame, out: number, radius: number, places: { Vector2 })
	for _, p in places do
		shape:lathe(
			frame * CFrame.new(p.X, p.Y, -out) * angles(rad(-90), 0, 0),
			P(radius, -0.05, radius * 0.75, radius * 0.75, 0, radius * 0.75),
			6,
			{ color = Palette.steel, line = 0 }
		)
	end
end

-- An armour slab with a brass edge and a bolt in every corner.
function Parts.slab(
	shape: Shape.Shape,
	frame: CFrame,
	w: number,
	h: number,
	thickness: number,
	options: { color: Color3?, edge: Color3?, cut: number?, bevel: number?, bolt: number?, inside: number? }?
)
	local set = options or {}
	local bevel = set.bevel or 0.24
	shape:plate(frame, Parts.cut(w, h, set.cut or math.min(w, h) * 0.32), thickness, {
		color = set.color or Parts.GREEN,
		edge = set.edge or Palette.orange,
		side = Palette.navy:Lerp(Color3.new(0, 0, 0), 0.25),
		bevel = bevel,
	})
	local bolt = set.bolt or 0.2
	if bolt > 0 then
		local x, y = w - bevel - (set.inside or 0.55), h - bevel - (set.inside or 0.55)
		Parts.bolts(shape, frame, thickness / 2, bolt, { v2(x, y), v2(-x, y), v2(x, -y), v2(-x, -y) })
	end
end

-- A bar of light on the front of a plate.
function Parts.bar(shape: Shape.Shape, frame: CFrame, w: number, h: number)
	shape:plate(frame, P(-w, h, w, h, w, -h, -w, -h), 0.3, { glow = true, bevel = 0 })
end

-- A round joint along X with rings of steel and light at both ends.
function Parts.axle(shape: Shape.Shape, position: Vector3, radius: number, width: number)
	local w = width / 2
	local frame = Shape.along(position, Vector3.xAxis)
	shape:lathe(frame, P(radius * 0.8, -w, radius, -w + 0.25, radius, w - 0.25, radius * 0.8, w), 10, {
		color = Palette.iron,
		bands = { [1] = Palette.steel, [3] = Palette.steel },
	})
	for _, s in { -1, 1 } do
		local face = Shape.along(position + Vector3.xAxis * (w * s), Vector3.xAxis * s)
		shape:lathe(face, P(radius * 0.62, -0.1, radius * 0.62, 0.06), 10, { glow = true })
		shape:lathe(face, P(radius * 0.42, 0, radius * 0.42, 0.16, 0, 0.24), 6, { color = Palette.orange, line = 0.05 })
	end
end

return Parts
