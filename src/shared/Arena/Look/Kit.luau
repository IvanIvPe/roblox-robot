--!strict
-- What all parts of the arena share: the colours, a few very cheap solids, and the list of things to build.
--
-- The ring frame: nearly everything is drawn once, as it stands at one angle, and then repeated around the middle. In that
-- frame the middle of the arena is the origin, +Z points outwards (so a point at radius r has z = r), and a plate faces -Z,
-- to the fight, just like the plates of the robots face forward.

local Arena = script.Parent.Parent
local Mech = Arena.Parent.Mech
local Glow = require(Mech.Glow)
local Meshes = require(Mech.Meshes)
local Shape = require(Mech.Shape)
local Plan = require(Arena.Plan)

local rgb, v3 = Color3.fromRGB, Vector3.new
local WHITE = Color3.new(1, 1, 1)

local Kit = {}

-- The steel of the hangar, in steps from the darkest up.
Kit.INK = rgb(9, 11, 20)
Kit.DEEP = rgb(20, 24, 40)
Kit.DARK = rgb(36, 42, 64)
Kit.STEEL = rgb(58, 67, 96)
Kit.PLATE = rgb(88, 101, 138)
Kit.PALE = rgb(146, 160, 194)
-- Light that belongs to nobody, and light that waits for the colour of a robot.
Kit.COLD = rgb(120, 160, 225)
Kit.WAITING = rgb(104, 134, 196)
-- What becomes white in the tinted parts.
Kit.BRIGHTEST = 0.8

-- Half the angle of one side of the wall, and what half of it measures one stud from the middle.
Kit.STEP = 360 / Plan.SIDES
Kit.SLOPE = math.tan(math.rad(Kit.STEP / 2))

-- All sides but the two gates, in degrees around the middle.
function Kit.sides(): { number }
	local result = {}
	for i = 0, Plan.SIDES - 1 do
		if i % (Plan.SIDES / 2) ~= 0 then
			table.insert(result, i * Kit.STEP)
		end
	end
	return result
end

Kit.GATES = { 0, 180 }

-- One flat face, seen only from the side that `toward` points to. Corners in a ring, not dented.
function Kit.face(shape: Shape.Shape, corners: { Vector3 }, toward: Vector3, color: Color3?, glow: boolean?)
	local normal = (corners[2] - corners[1]):Cross(corners[3] - corners[1])
	local triangles = {}
	for i = 2, #corners - 1 do
		local b, c = i, i + 1
		if normal:Dot(toward) < 0 then
			b, c = c, b
		end
		table.insert(triangles, { a = 1, b = b, c = c, color = color or WHITE })
	end
	table.insert(if glow then shape.glow else shape.paint, { points = corners, triangles = triangles, line = 0 })
end

-- A ribbon between two rows of points, seen from one side.
function Kit.ribbon(
	shape: Shape.Shape,
	left: { Vector3 },
	right: { Vector3 },
	toward: Vector3,
	color: Color3?,
	glow: boolean?
)
	for i = 1, #left - 1 do
		Kit.face(shape, { left[i], left[i + 1], right[i + 1], right[i] }, toward, color, glow)
	end
end

-- A straight strip of light of this width, from one point to another, that looks `toward`.
function Kit.line(shape: Shape.Shape, from: Vector3, to: Vector3, width: number, toward: Vector3, color: Color3?)
	local side = (to - from):Cross(toward).Unit * width / 2
	Kit.face(shape, { from - side, from + side, to + side, to - side }, toward, color, color == nil)
end

-- A plain box without bevels.
function Kit.block(shape: Shape.Shape, frame: CFrame, size: Vector3, options: Shape.Options)
	local x, y, z = size.X / 2, size.Y / 2, size.Z / 2
	shape:rings(frame, {
		{ v3(-x, -y, -z), v3(x, -y, -z), v3(x, -y, z), v3(-x, -y, z) },
		{ v3(-x, y, -z), v3(x, y, -z), v3(x, y, z), v3(-x, y, z) },
	}, options)
end

-- A box that gets narrower: four sides and a top, nothing below. `foot` and `head` are width and depth.
function Kit.peg(
	shape: Shape.Shape,
	frame: CFrame,
	foot: Vector2,
	head: Vector2,
	height: number,
	color: Color3,
	top: Color3?
)
	local a, b = foot / 2, head / 2
	local points = {
		frame * v3(-a.X, 0, -a.Y),
		frame * v3(a.X, 0, -a.Y),
		frame * v3(a.X, 0, a.Y),
		frame * v3(-a.X, 0, a.Y),
		frame * v3(-b.X, height, -b.Y),
		frame * v3(b.X, height, -b.Y),
		frame * v3(b.X, height, b.Y),
		frame * v3(-b.X, height, b.Y),
	}
	local triangles = {}
	for i = 1, 4 do
		local j = i % 4 + 1
		table.insert(triangles, { a = i, b = i + 4, c = j + 4, color = color })
		table.insert(triangles, { a = i, b = j + 4, c = j, color = color })
	end
	table.insert(triangles, { a = 5, b = 8, c = 7, color = top or color })
	table.insert(triangles, { a = 5, b = 7, c = 6, color = top or color })
	table.insert(shape.paint, { points = points, triangles = triangles, line = 0 })
end

-- An upright body over the outline `foot` (x and z, a ring). For every level its height, how much of the outline is left there around
-- the middle (0 is a tip), and how far it has moved.
function Kit.prism(
	shape: Shape.Shape,
	frame: CFrame,
	foot: { Vector2 },
	levels: { { y: number, share: number, x: number?, z: number? } },
	options: Shape.Options
)
	local middle = Vector2.zero
	for _, p in foot do
		middle += p / #foot
	end
	local rings = {}
	for i, level in levels do
		local x, z = level.x or 0, level.z or 0
		if level.share <= 0 then
			rings[i] = { v3(middle.X + x, level.y, middle.Y + z) }
			continue
		end
		local ring = {}
		for k, p in foot do
			local q = middle + (p - middle) * level.share
			ring[k] = v3(q.X + x, level.y, q.Y + z)
		end
		rings[i] = ring
	end
	shape:rings(frame, rings, options)
end

-- An irregular outline with `count` corners for a rock, always inside of `radius`.
function Kit.outline(random: Random, count: number, radius: number, rough: number): { Vector2 }
	local points = {}
	local turn = random:NextNumber(0, 6.28)
	for i = 1, count do
		local a = turn + (i + random:NextNumber(-0.25, 0.25) * rough) / count * 2 * math.pi
		points[i] = Vector2.new(math.cos(a), math.sin(a)) * radius * (1 - rough * random:NextNumber(0, 0.5))
	end
	return points
end

-- A block that fills its side of the ring between two radii, from corner to corner. Each level: height, inner and outer
-- radius, and how far it stays away from the corners.
function Kit.arc(
	shape: Shape.Shape,
	levels: { { y: number, from: number, to: number, away: number? } },
	options: Shape.Options
)
	local rings = {}
	for i, level in levels do
		local away = level.away or 0
		local near, far = level.from * Kit.SLOPE - away, level.to * Kit.SLOPE - away
		rings[i] = {
			v3(-near, level.y, level.from),
			v3(near, level.y, level.from),
			v3(far, level.y, level.to),
			v3(-far, level.y, level.to),
		}
	end
	shape:rings(CFrame.identity, rings, options)
end

export type Item = {
	folder: string,
	name: string,
	draw: (Shape.Shape) -> (),
	-- Where it stands, in degrees around the middle.
	angles: { number },
	light: Color3?,
	-- Its lights take the colour of the robot on their half.
	team: boolean?,
	-- Its paint is grey here and takes the tone of the map on the clients (Themes).
	tinted: boolean?,
	-- Audience: all of it takes the colour. The number of the group.
	fans: number?,
	shadow: boolean?,
	-- Of the glowing part.
	transparency: number?,
}
export type Count = { parts: number, triangles: number, meshes: number }

-- The frame of the ring at an angle, in degrees: atan2(z, x) of what stands there.
function Kit.ring(angle: number): CFrame
	return CFrame.Angles(0, math.rad(90 - angle), 0)
end

-- 1 for the half with x > 0, -1 for the other. Exactly between them, one side goes to each: fair, and every light has an
-- owner.
local function teamAt(angle: number): number
	local x = math.cos(math.rad(angle))
	if math.abs(x) < 1e-3 then
		return if math.sin(math.rad(angle)) > 0 then 1 else -1
	end
	return if x > 0 then 1 else -1
end

-- The brightest tone of the steel becomes nearly white, so that a tint can bring back any other colour.
local function neutral(shape: Shape.Shape)
	for _, solid in shape.paint do
		for _, triangle in solid.triangles do
			local color = triangle.color
			local tone = math.min(math.max(color.R, color.G, color.B) / Kit.BRIGHTEST, 1)
			triangle.color = Color3.new(tone, tone, tone)
		end
	end
end

-- Draws every item, makes its meshes and puts copies of them around `at` into folders of `model`. Yields.
function Kit.build(items: { Item }, model: Model, at: CFrame): Count
	local count = { parts = 0, triangles = 0, meshes = 0 }
	local waiting = #items
	local failure: string?
	local folders: { [string]: Folder } = {}

	local function place(item: Item, made: { Meshes.Part })
		local folder = folders[item.folder]
		if not folder then
			folder = Instance.new("Folder")
			folder.Name = item.folder
			folder.Parent = model
			folders[item.folder] = folder
		end
		for _, entry in made do
			local part = entry.part
			part.Name = `{item.name}_{entry.kind}`
			part.Anchored = true
			part.CastShadow = item.shadow == true and entry.kind == "paint"
			if entry.kind == "glow" then
				part.Transparency = item.transparency or 0
			end
			local follows = item.fans ~= nil or (item.team and entry.kind == "glow")
			if follows then
				part.Color = Kit.WAITING
			end
			count.meshes += 1
			for i, angle in item.angles do
				local copy = if i == #item.angles then part else part:Clone()
				copy.CFrame = at * Kit.ring(angle) * CFrame.new(entry.center)
				copy:SetAttribute("Angle", math.atan2(math.sin(math.rad(angle)), math.cos(math.rad(angle))))
				if follows then
					copy:SetAttribute("Team", teamAt(angle))
				end
				if item.tinted and entry.kind == "paint" then
					copy:SetAttribute("Tinted", true)
				end
				if item.fans then
					copy:SetAttribute("Fans", item.fans)
				end
				copy.Parent = folder
				count.parts += 1
				count.triangles += entry.count
			end
		end
	end

	-- Making a mesh waits for the engine, so all of them wait side by side; the drawing goes in slices.
	local since = os.clock()
	for _, item in items do
		task.spawn(function()
			local ok, problem = pcall(function()
				local shape = Shape.new()
				item.draw(shape)
				if item.tinted then
					neutral(shape)
				end
				place(item, (Meshes.build(shape, Glow.arena(item.light or Kit.COLD))))
			end)
			if not ok then
				failure = `{item.name}: {problem}`
			end
			waiting -= 1
		end)
		if os.clock() - since > 0.012 then
			task.wait()
			since = os.clock()
		end
	end
	while waiting > 0 do
		task.wait()
	end
	assert(not failure, failure)
	return count
end

return Kit
