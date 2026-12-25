--!strict
-- The audience: people of a few triangles in the rows of the stands. A section has three groups that stand mixed between
-- each other; each group is one mesh, so that it can jump by itself. The same three groups are repeated in every section.
-- They are painted in greys, because the whole part takes the colour of the robot they cheer for.

local Kit = require(script.Parent.Kit)
local Shape = require(script.Parent.Parent.Parent.Mech.Shape)
local Stands = require(script.Parent.Stands)

local GROUPS = 3
local SPACING = 4.35
local SEED = 7

local v2, v3 = Vector2.new, Vector3.new

local function grey(k: number): Color3
	return Color3.new(k, k, math.min(k * 1.04, 1))
end
-- Clothes, from nearly white to dark; most of them bright, or the stands look empty in the evening.
local CLOTHES = { grey(0.98), grey(0.9), grey(0.8), grey(0.68), grey(0.5), grey(0.3) }
local TROUSERS = { grey(0.26), grey(0.38), grey(0.52) }
local HEADS =
	{ Color3.new(1, 0.96, 0.9), Color3.new(1, 0.9, 0.8), Color3.new(0.86, 0.74, 0.64), Color3.new(0.62, 0.52, 0.45) }

type Person =
	{ at: CFrame, size: number, clothes: Color3, trousers: Color3?, head: Color3, arms: number, stick: boolean }

local groups: { { Person } }?

-- All people of a section, always the same ones.
local function crowd(): { { Person } }
	if groups then
		return groups
	end
	local random = Random.new(SEED)
	local result: { { Person } } = {}
	for i = 1, GROUPS do
		result[i] = {}
	end
	for row = 1, Stands.ROWS do
		local radius, y = Stands.row(row)
		local wide = 2 * (radius * Kit.SLOPE - Stands.STAIRS - 1.6)
		local places = math.floor(wide / SPACING) + 1
		for k = 1, places do
			if random:NextNumber() < 0.05 then
				continue
			end
			local x = -wide / 2 + (k - 0.5) * wide / places + random:NextNumber(-0.7, 0.7)
			local z = radius + random:NextNumber(-0.5, 0.9)
			local arms = random:NextNumber()
			table.insert(result[(k + row) % GROUPS + 1], {
				at = CFrame.new(x, y, z) * CFrame.Angles(0, random:NextNumber(-0.35, 0.35), 0),
				size = random:NextNumber(0.9, 1.08),
				clothes = CLOTHES[random:NextInteger(1, #CLOTHES)],
				trousers = if random:NextNumber() < 0.35 then TROUSERS[random:NextInteger(1, #TROUSERS)] else nil,
				head = HEADS[random:NextInteger(1, #HEADS)],
				-- 0, 1 or 2 arms up.
				arms = if arms < 0.6 then 0 elseif arms < 0.78 then 1 else 2,
				stick = random:NextNumber() < 0.24,
			})
		end
	end
	groups = result
	return result
end

local function arm(shape: Shape.Shape, person: Person, way: number)
	local s = person.size
	Kit.peg(
		shape,
		person.at * CFrame.new(way * 1.15 * s, 3.5 * s, 0) * CFrame.Angles(-0.12, 0, -way * 0.32),
		v2(0.62, 0.62) * s,
		v2(0.46, 0.46) * s,
		2.5 * s,
		person.clothes,
		person.head
	)
end

local function people(group: number): (Shape.Shape) -> ()
	return function(shape)
		for _, person in crowd()[group] do
			local s = person.size
			local low = 0
			local trousers = person.trousers
			if trousers then
				low = 1.9
				Kit.peg(shape, person.at, v2(1.7, 1.1) * s, v2(1.9, 1.2) * s, low * s, trousers)
			end
			local foot = if trousers then v2(1.95, 1.25) else v2(1.7, 1.1)
			Kit.peg(
				shape,
				person.at * CFrame.new(0, low * s, 0),
				foot * s,
				v2(2.7, 1.3) * s,
				(4.2 - low) * s,
				person.clothes
			)
			Kit.peg(
				shape,
				person.at * CFrame.new(0, 4.25 * s, -0.1),
				v2(1.15, 1.15) * s,
				v2(1.3, 1.25) * s,
				1.4 * s,
				person.head
			)
			if person.arms > 0 then
				arm(shape, person, 1)
			end
			if person.arms > 1 then
				arm(shape, person, -1)
			end
		end
	end
end

-- Light sticks: in the raised hand, or held in front of the chest.
local function sticks(group: number): (Shape.Shape) -> ()
	return function(shape)
		for _, person in crowd()[group] do
			if person.stick then
				local s = person.size
				local up = person.arms > 0
				local at = if up then v3(1.95 * s, 5 * s, -0.5) else v3(0.6 * s, 3.2 * s, -1.1)
				local lean = if up then -0.25 else 0.3
				local frame = person.at * CFrame.new(at) * CFrame.Angles(-0.2, 0, lean)
				local w, h = 0.2, if up then 1.6 else 2.1
				-- Only its front, a flat strip wide enough to be seen from the other side of the arena.
				Kit.face(
					shape,
					{ frame * v3(-w, 0, 0), frame * v3(w, 0, 0), frame * v3(w, h, 0), frame * v3(-w, h, 0) },
					frame:VectorToWorldSpace(v3(0, 0, -1)),
					nil,
					true
				)
			end
		end
	end
end

local items: { Kit.Item } = {}
for group = 1, GROUPS do
	table.insert(items, {
		folder = "Fans",
		name = `Fans{group}`,
		draw = people(group),
		angles = Kit.sides(),
		fans = group,
	})
	table.insert(items, {
		folder = "Fans",
		name = `Sticks{group}`,
		draw = sticks(group),
		angles = Kit.sides(),
		fans = group,
	})
end

return items
