--!strict
-- Hard-edged armour made of points: every solid is a closed set of flat triangles, so it can be lit facet by facet and
-- get a dark cartoon line around it. Pure geometry, no instances: Meshes.luau turns a Shape into MeshParts.
--
-- Axes are the robot's own: +X its right, +Y up, -Z forward. A plate faces -Z of its CFrame.

local Shape = {}
Shape.__index = Shape

export type Triangle = { a: number, b: number, c: number, color: Color3 }
export type Solid = { points: { Vector3 }, triangles: { Triangle }, line: number }
type Data = { paint: { Solid }, glow: { Solid } }
export type Shape = typeof(setmetatable({} :: Data, Shape))

type Ring = { Vector3 }
type Painter = (band: number, side: number) -> Color3

export type Options = {
	color: Color3?,
	-- The bevel around a plate. Lighter than the face when left out.
	edge: Color3?,
	-- The sides and the back of a plate.
	side: Color3?,
	bevel: number?,
	-- Raises the front of a plate to one point: x, y on the plate and the height above it.
	peak: Vector3?,
	-- Raises it to a crease between two such points instead: the sharp fold of a car body.
	ridge: { Vector3 }?,
	glow: boolean?,
	-- Width of the dark line; 0 for none.
	line: number?,
	-- Colour of single bands (along the length) or sides (around it).
	bands: { [number]: Color3 }?,
	sides: { [number]: Color3 }?,
	-- A lathe whose profile is a loop: a pipe or a ring.
	hollow: boolean?,
	-- Turns the rings of a lathe, so that a flat side or an edge looks forward.
	turn: number?,
}

export type Section = { y: number, w: number, d: number, c: number?, x: number?, z: number? }

local LINE = 0.1
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)

-- Corners from a flat list of numbers: P(x1, y1, x2, y2, ...)
function Shape.P(...: number): { Vector2 }
	local numbers = { ... }
	local points = {}
	for i = 1, #numbers, 2 do
		table.insert(points, Vector2.new(numbers[i], numbers[i + 1]))
	end
	return points
end

-- A frame at `position` whose front looks along `direction`.
function Shape.facing(position: Vector3, direction: Vector3, up: Vector3?): CFrame
	return CFrame.lookAt(position, position + direction, up or Vector3.yAxis)
end

-- A frame whose +Y runs along `direction`: for lofts and lathes that don't stand upright.
function Shape.along(position: Vector3, direction: Vector3, front: Vector3?): CFrame
	local y = direction.Unit
	local hint = front or Vector3.new(0, 0, -1)
	if math.abs(hint.Unit:Dot(y)) > 0.99 then
		hint = Vector3.yAxis
	end
	local x = y:Cross(-hint).Unit
	return CFrame.fromMatrix(position, x, y, x:Cross(y))
end

local function signedArea(points: { Vector2 }): number
	local area = 0
	for i, p in points do
		local q = points[i % #points + 1]
		area += p.X * q.Y - q.X * p.Y
	end
	return area / 2
end

local function inset(points: { Vector2 }, amount: number): { Vector2 }
	local turn = if signedArea(points) > 0 then 1 else -1
	local result = {}
	local n = #points
	for i, p in points do
		local before = (p - points[(i - 2) % n + 1]).Unit
		local after = (points[i % n + 1] - p).Unit
		local n1 = Vector2.new(-before.Y, before.X) * turn
		local n2 = Vector2.new(-after.Y, after.X) * turn
		result[i] = p + (n1 + n2) * (amount / math.max(1 + n1:Dot(n2), 0.35))
	end
	return result
end

local function insideTriangle(p: Vector2, a: Vector2, b: Vector2, c: Vector2): boolean
	return (b - a):Cross(p - a) > 1e-7 and (c - b):Cross(p - b) > 1e-7 and (a - c):Cross(p - c) > 1e-7
end

-- Ear clipping. Returns index triples in the order of the ring.
local function triangulate(ring: Ring): { { number } }
	local normal = Vector3.zero
	for i, p in ring do
		normal += p:Cross(ring[i % #ring + 1])
	end
	if normal.Magnitude < 1e-9 then
		return {}
	end
	normal = normal.Unit
	local u = (if math.abs(normal.Y) < 0.9 then Vector3.yAxis else Vector3.xAxis):Cross(normal).Unit
	local v = normal:Cross(u)

	local flat: { Vector2 } = {}
	local left: { number } = {}
	for i, p in ring do
		flat[i] = Vector2.new(p:Dot(u), p:Dot(v))
		left[i] = i
	end

	local result = {}
	while #left > 3 do
		local cut = 1
		for i, index in left do
			local before = left[(i - 2) % #left + 1]
			local after = left[i % #left + 1]
			local a, b, c = flat[before], flat[index], flat[after]
			local isEar = (b - a):Cross(c - b) > 1e-9
			if isEar then
				for _, other in left do
					if other ~= before and other ~= index and other ~= after then
						if insideTriangle(flat[other], a, b, c) then
							isEar = false
							break
						end
					end
				end
			end
			if isEar then
				cut = i
				break
			end
		end
		table.insert(result, { left[(cut - 2) % #left + 1], left[cut], left[cut % #left + 1] })
		table.remove(left, cut)
	end
	table.insert(result, { left[1], left[2], left[3] })
	return result
end

function Shape.new(): Shape
	return setmetatable({ paint = {}, glow = {} } :: Data, Shape)
end

-- Skins a row of rings. Rings have the same number of points; a ring of one point is a tip.
local function addRings(
	self: Shape,
	frame: CFrame,
	rings: { Ring },
	paint: Painter,
	options: Options,
	closed: boolean?,
	ridge: { Vector3 }?
)
	local points: { Vector3 } = {}
	local triangles: { Triangle } = {}
	local first: { number } = {}
	for r, ring in rings do
		first[r] = #points
		for _, p in ring do
			table.insert(points, frame * p)
		end
	end

	local function add(a: number, b: number, c: number, color: Color3)
		local cross = (points[b] - points[a]):Cross(points[c] - points[a])
		if cross.Magnitude > 1e-6 then
			table.insert(triangles, { a = a, b = b, c = c, color = color })
		end
	end

	for band = 1, if closed then #rings else #rings - 1 do
		local nextBand = band % #rings + 1
		local n, m = #rings[band], #rings[nextBand]
		local from, to = first[band], first[nextBand]
		for i = 1, math.max(n, m) do
			local j = i % math.max(n, m) + 1
			local color = paint(band, i)
			if m == 1 then
				add(from + i, from + j, to + 1, color)
			elseif n == 1 then
				add(from + 1, to + j, to + i, color)
			else
				add(from + i, from + j, to + j, color)
				add(from + i, to + j, to + i, color)
			end
		end
	end

	if not closed then
		local last = #rings
		if #rings[1] > 2 then
			for _, t in triangulate(rings[1]) do
				add(first[1] + t[3], first[1] + t[2], first[1] + t[1], paint(0, 0))
			end
		end
		if ridge then
			-- Every corner of the front goes to the nearer end of the crease.
			local ends = #points
			table.insert(points, frame * ridge[1])
			table.insert(points, frame * ridge[2])
			local ring = rings[last]
			local function nearest(p: Vector3): number
				return if (p - ridge[1]).Magnitude <= (p - ridge[2]).Magnitude then ends + 1 else ends + 2
			end
			for i, p in ring do
				local j = i % #ring + 1
				local a, b = nearest(p), nearest(ring[j])
				add(first[last] + i, first[last] + j, b, paint(last, i))
				if a ~= b then
					add(first[last] + i, b, a, paint(last, i))
				end
			end
		elseif #rings[last] > 2 then
			for _, t in triangulate(rings[last]) do
				add(first[last] + t[1], first[last] + t[2], first[last] + t[3], paint(last, 0))
			end
		end
	end
	-- The order of the corners decides which side of a triangle is drawn: turn an inside-out solid around.
	local volume = 0
	for _, t in triangles do
		volume += points[t.a]:Dot(points[t.b]:Cross(points[t.c]))
	end
	if volume < 0 then
		for _, t in triangles do
			t.b, t.c = t.c, t.b
		end
	end

	table.insert(if options.glow then self.glow else self.paint, {
		points = points,
		triangles = triangles,
		line = if options.glow then 0 else options.line or LINE,
	})
end

local function painter(options: Options): Painter
	local color = options.color or WHITE
	local bands, sides = options.bands, options.sides
	return function(band, side)
		return (bands and bands[band]) or (sides and sides[side]) or color
	end
end

-- An armour plate: a flat outline with a bevelled front, optionally raised to a point.
function Shape.plate(self: Shape, frame: CFrame, outline: { Vector2 }, thickness: number, options: Options): Shape
	local color = options.color or WHITE
	local bevel = if options.glow then 0 else options.bevel or 0.16
	local side = options.side or color:Lerp(BLACK, 0.3)
	local edge = options.edge or color:Lerp(WHITE, 0.22)
	local back, front = thickness / 2, -thickness / 2

	local function ring(points: { Vector2 }, z: number): Ring
		local result = {}
		for i, p in points do
			result[i] = Vector3.new(p.X, p.Y, z)
		end
		return result
	end

	local rings = { ring(outline, back) }
	local colors = { [0] = side }
	if bevel > 0 then
		table.insert(rings, ring(outline, front + math.min(bevel, thickness * 0.7)))
		table.insert(rings, ring(inset(outline, bevel), front))
		colors[1], colors[2] = side, edge
	else
		table.insert(rings, ring(outline, front))
		colors[1] = side
	end
	local peak = options.peak
	if peak then
		colors[#rings] = color
		table.insert(rings, { Vector3.new(peak.X, peak.Y, front - peak.Z) })
	end

	local ridge = options.ridge
	if ridge then
		ridge = {
			Vector3.new(ridge[1].X, ridge[1].Y, front - ridge[1].Z),
			Vector3.new(ridge[2].X, ridge[2].Y, front - ridge[2].Z),
		}
	end

	local sides = options.sides
	addRings(self, frame, rings, function(band, i)
		return (sides and band > 0 and sides[i]) or colors[band] or color
	end, options, false, ridge)
	return self
end

-- A body part along Y: eight-sided slices with cut corners. A slice with w = 0 is a tip.
-- Sides, for `options.sides`: 1 front, 2 front right, 3 right, 4 back right, 5 back, 6 back left, 7 left, 8 front left.
function Shape.loft(self: Shape, frame: CFrame, sections: { Section }, options: Options): Shape
	local rings = {}
	for i, s in sections do
		local x, z, w, d = s.x or 0, s.z or 0, s.w / 2, s.d / 2
		if s.w == 0 then
			rings[i] = { Vector3.new(x, s.y, z) }
		else
			local c = s.c or math.min(s.w, s.d) * 0.26
			rings[i] = {
				Vector3.new(x - w + c, s.y, z - d),
				Vector3.new(x + w - c, s.y, z - d),
				Vector3.new(x + w, s.y, z - d + c),
				Vector3.new(x + w, s.y, z + d - c),
				Vector3.new(x + w - c, s.y, z + d),
				Vector3.new(x - w + c, s.y, z + d),
				Vector3.new(x - w, s.y, z + d - c),
				Vector3.new(x - w, s.y, z - d + c),
			}
		end
	end
	addRings(self, frame, rings, painter(options), options)
	return self
end

function Shape.box(self: Shape, frame: CFrame, size: Vector3, options: Options): Shape
	local b = math.min(options.bevel or 0.12, size.X * 0.4, size.Y * 0.4, size.Z * 0.4)
	local h = size.Y / 2
	return self:loft(frame, {
		{ y = -h, w = size.X - 2 * b, d = size.Z - 2 * b, c = b * 0.5 },
		{ y = -h + b, w = size.X, d = size.Z, c = b },
		{ y = h - b, w = size.X, d = size.Z, c = b },
		{ y = h, w = size.X - 2 * b, d = size.Z - 2 * b, c = b * 0.5 },
	}, options)
end

-- A turned part around Y. The profile is a list of radius, height.
function Shape.lathe(self: Shape, frame: CFrame, profile: { Vector2 }, count: number, options: Options): Shape
	local rings = {}
	local turn = options.turn or 0.5
	for i, p in profile do
		if p.X <= 0 then
			rings[i] = { Vector3.new(0, p.Y, 0) }
		else
			local ring = {}
			for k = 1, count do
				local angle = (k - 1 + turn) / count * 2 * math.pi
				ring[k] = Vector3.new(math.sin(angle) * p.X, p.Y, -math.cos(angle) * p.X)
			end
			rings[i] = ring
		end
	end
	addRings(self, frame, rings, painter(options), options, options.hollow)
	return self
end

-- A horn, claw or pipe along a path. `sizes` holds half width and half height at each point; zero is a tip.
-- `section` is the outline of the slice, a diamond when left out.
function Shape.tube(
	self: Shape,
	frame: CFrame,
	path: { Vector3 },
	sizes: { Vector2 },
	up: Vector3,
	options: Options,
	section: { Vector2 }?
): Shape
	local outline = section or Shape.P(0, 1, 1, 0, 0, -1, -1, 0)
	local rings = {}
	for i, p in path do
		local size = sizes[i]
		if size.X <= 0 then
			rings[i] = { p }
		else
			local tangent = (path[math.min(i + 1, #path)] - path[math.max(i - 1, 1)]).Unit
			local right = tangent:Cross(up).Unit
			local top = right:Cross(tangent)
			local ring = {}
			for k, o in outline do
				ring[k] = p + right * (o.X * size.X) + top * (o.Y * size.Y)
			end
			rings[i] = ring
		end
	end
	addRings(self, frame, rings, painter(options), options)
	return self
end

-- A bent plate around the Y axis, from one angle to another in degrees (0 is the front, 90 the right).
-- Each slice has a height, a radius and how far its middle runs ahead of its sides, which gives arrow-shaped ends.
function Shape.shell(
	self: Shape,
	frame: CFrame,
	from: number,
	to: number,
	count: number,
	slices: { { y: number, r: number, point: number? } },
	thickness: number,
	options: Options
): Shape
	local rings = {}
	for i, slice in slices do
		local outer, inner = {}, {}
		for k = 0, count do
			local t = k / count
			local angle = math.rad(from + (to - from) * t)
			local y = slice.y + (slice.point or 0) * (1 - math.abs(2 * t - 1))
			local direction = Vector3.new(math.sin(angle), 0, -math.cos(angle))
			outer[k + 1] = direction * slice.r + Vector3.new(0, y, 0)
			inner[count + 1 - k] = direction * (slice.r - thickness) + Vector3.new(0, y, 0)
		end
		rings[i] = table.move(inner, 1, #inner, #outer + 1, outer)
	end
	addRings(self, frame, rings, painter(options), options)
	return self
end

-- Free rings, for the drill and other odd bodies.
function Shape.rings(self: Shape, frame: CFrame, rings: { { Vector3 } }, options: Options): Shape
	addRings(self, frame, rings, painter(options), options)
	return self
end

function Shape.merge(self: Shape, other: Shape, frame: CFrame?): Shape
	local function copy(from: { Solid }, to: { Solid })
		for _, solid in from do
			local points = {}
			for i, p in solid.points do
				points[i] = if frame then frame * p else p
			end
			table.insert(to, { points = points, triangles = solid.triangles, line = solid.line })
		end
	end
	copy(other.paint, self.paint)
	copy(other.glow, self.glow)
	return self
end

-- Makes everything drawn so far bigger, away from the joint.
function Shape.scale(self: Shape, by: Vector3): Shape
	for _, list in { self.paint, self.glow } do
		for _, solid in list do
			for i, p in solid.points do
				solid.points[i] = p * by
			end
		end
	end
	return self
end

-- The same shape on the other side of the body.
function Shape.mirrored(self: Shape): Shape
	local result = Shape.new()
	local function flip(from: { Solid }, to: { Solid })
		for _, solid in from do
			local points, triangles = {}, {}
			for i, p in solid.points do
				points[i] = Vector3.new(-p.X, p.Y, p.Z)
			end
			for i, t in solid.triangles do
				triangles[i] = { a = t.a, b = t.c, c = t.b, color = t.color }
			end
			table.insert(to, { points = points, triangles = triangles, line = solid.line })
		end
	end
	flip(self.paint, result.paint)
	flip(self.glow, result.glow)
	return result
end

-- Draws something once on the right and once, mirrored, on the left.
function Shape.both(self: Shape, draw: (side: Shape) -> ()): Shape
	local right = Shape.new()
	draw(right)
	return self:merge(right):merge(right:mirrored())
end

return Shape
