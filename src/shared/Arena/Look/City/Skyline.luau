--!strict
-- The city far behind the arena: dark towers with thin lines of light, and the ground under them. Two pieces of an eighth of
-- the circle each, repeated in turns.

local Look = script.Parent.Parent
local Kit = require(Look.Kit)
local Shape = require(Look.Parent.Parent.Mech.Shape)

local rgb, v2, v3 = Color3.fromRGB, Vector2.new, Vector3.new
local UP = Vector3.yAxis

local SECTOR = 45
local GROUND = rgb(16, 18, 34)
-- The ground lies above the baseplate of the place, far enough not to flicker with it.
local LEVEL, NEAR, FAR = 1.6, 185, 1010
-- Rows of towers: distance, how many in a piece, heights and widths.
local ROWS = {
	{ radius = 360, count = 7, low = 60, high = 130, wide = 26 },
	{ radius = 480, count = 8, low = 90, high = 215, wide = 34 },
	{ radius = 650, count = 8, low = 130, high = 330, wide = 48 },
}
local TONES = { rgb(30, 34, 60), rgb(36, 36, 70), rgb(26, 32, 54) }

type Tower = { at: CFrame, wide: number, deep: number, high: number, kind: number, tone: Color3, step: number }

local function plan(seed: number): { Tower }
	local random = Random.new(seed)
	local towers = {}
	for _, row in ROWS do
		for i = 1, row.count do
			local angle = ((i - 0.5) / row.count - 0.5) * SECTOR + random:NextNumber(-1.4, 1.4)
			local radius = row.radius + random:NextNumber(-34, 34)
			table.insert(towers, {
				at = CFrame.Angles(0, math.rad(angle), 0) * CFrame.new(0, 0, radius),
				wide = row.wide * random:NextNumber(0.7, 1.35),
				deep = row.wide * random:NextNumber(0.6, 1),
				high = row.low + (row.high - row.low) * random:NextNumber() ^ 1.6,
				kind = random:NextInteger(1, 4),
				tone = TONES[random:NextInteger(1, #TONES)],
				step = random:NextNumber(0.5, 0.78),
			})
		end
	end
	return towers
end

local function towers(seed: number): (Shape.Shape) -> ()
	return function(shape)
		local outer, inner = {}, {}
		for i = 0, 3 do
			local a = math.rad((i / 3 - 0.5) * SECTOR)
			table.insert(outer, v3(math.sin(a) * FAR, LEVEL, math.cos(a) * FAR))
			table.insert(inner, v3(math.sin(a) * NEAR, LEVEL, math.cos(a) * NEAR))
		end
		Kit.ribbon(shape, outer, inner, UP, GROUND)
		for _, t in plan(seed) do
			local w, d, h = t.wide, t.deep, t.high
			local base = t.at * CFrame.new(0, LEVEL, 0)
			if t.kind == 1 then
				-- One needle, wide below.
				Kit.peg(shape, base, v2(w, d), v2(w * 0.5, d * 0.5), h, t.tone)
				Kit.peg(shape, base * CFrame.new(0, h, 0), v2(w * 0.12, w * 0.12), v2(0.8, 0.8), h * 0.22, t.tone)
			elseif t.kind == 2 then
				-- Two steps, the upper one to one side.
				local low = h * t.step
				Kit.peg(shape, base, v2(w, d), v2(w, d), low, t.tone)
				Kit.peg(
					shape,
					base * CFrame.new(-w * 0.18, low, 0),
					v2(w * 0.56, d * 0.8),
					v2(w * 0.5, d * 0.6),
					h - low,
					t.tone
				)
			elseif t.kind == 3 then
				-- A slab whose roof is slanted.
				local points = { v3(-w / 2, h, 0), v3(w / 2, h * 0.86, 0), v3(w / 2, 0, 0), v3(-w / 2, 0, 0) }
				local front, back = {}, {}
				for i, p in points do
					front[i], back[i] = base * (p - v3(0, 0, d / 2)), base * (p + v3(0, 0, d / 2))
				end
				local facing = base:VectorToWorldSpace(v3(0, 0, -1))
				Kit.face(shape, front, facing, t.tone)
				Kit.face(shape, { front[1], front[2], back[2], back[1] }, UP, t.tone)
				Kit.face(shape, { front[1], front[4], back[4], back[1] }, -base.RightVector, t.tone)
				Kit.face(shape, { front[2], front[3], back[3], back[2] }, base.RightVector, t.tone)
			else
				Kit.peg(shape, base, v2(w * 0.8, d), v2(w * 0.94, d), h, t.tone)
			end
		end
	end
end

local function lights(seed: number): (Shape.Shape) -> ()
	return function(shape)
		local random = Random.new(seed + 100)
		for _, t in plan(seed) do
			local base = t.at * CFrame.new(0, LEVEL, 0)
			local facing = base:VectorToWorldSpace(v3(0, 0, -1))
			local thin = 0.7 + t.at.Position.Magnitude / 520
			local function line(x1: number, y1: number, x2: number, y2: number, out: number)
				Kit.line(shape, base * v3(x1, y1, -out), base * v3(x2, y2, -out), thin, facing)
			end
			local w, h, out = t.wide, t.high, t.deep / 2 + 0.6
			if t.kind == 1 then
				line(0, h * 0.35, 0, h * 0.97, out)
			elseif t.kind == 2 then
				local low = h * t.step
				line(-w * 0.44, low - 2, w * 0.44, low - 2, out)
				if random:NextNumber() < 0.6 then
					line(w * 0.36, low * 0.4, w * 0.36, low - 8, out)
				end
			elseif t.kind == 3 then
				line(-w * 0.42, h * 0.5, -w * 0.42, h * 0.95, out)
			else
				for i = 1, random:NextInteger(1, 3) do
					line(-w * 0.34, h * (1 - i * 0.055), w * 0.34, h * (1 - i * 0.055), out)
				end
			end
		end
	end
end

local LIGHT = rgb(74, 98, 168)
local first, second = { 0, 90, 180, 270 }, { 45, 135, 225, 315 }

return {
	{ folder = "City", name = "BlockA", draw = towers(3), angles = first },
	{ folder = "City", name = "BlockALight", draw = lights(3), angles = first, light = LIGHT },
	{ folder = "City", name = "BlockB", draw = towers(11), angles = second },
	{ folder = "City", name = "BlockBLight", draw = lights(11), angles = second, light = LIGHT },
} :: { Kit.Item }
