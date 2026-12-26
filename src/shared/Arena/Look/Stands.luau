--!strict
-- The stands behind the wall: steps, stairs with a rail of light on both sides, a ring of light along the top, and above
-- each gate a slope with arrows of light. All of it stays under Plan.free, where the cameras hang.

local Kit = require(script.Parent.Kit)
local Shape = require(script.Parent.Parent.Parent.Mech.Shape)
local Plan = require(script.Parent.Parent.Plan)

local rgb, v3 = Color3.fromRGB, Vector3.new
local IN, UP = Vector3.new(0, 0, -1), Vector3.yAxis

local Stands = {}

Stands.ROWS = 12
Stands.DEEP = 4.8
Stands.STAIRS = 2.6
-- The middle of the first row, and how far a head reaches above its step.
local FIRST = Plan.WALL + 12.6
local PERSON = 7.6

local TREAD, RISER, STAIR = rgb(30, 35, 56), rgb(46, 54, 82), rgb(74, 85, 118)

-- The middle of a row: its radius and the height of its step.
function Stands.row(i: number): (number, number)
	local radius = FIRST + (i - 1) * Stands.DEEP
	return radius, Plan.free(radius) - PERSON
end

local TOP = FIRST + (Stands.ROWS - 0.5) * Stands.DEEP

-- A flat strip across the side from one radius (and height) to another; `from` and `to` are measured from the stairs.
local function across(shape: Shape.Shape, z1: number, y1: number, z2: number, y2: number, seats: Color3, stairs: Color3)
	local a, b = z1 * Kit.SLOPE, z2 * Kit.SLOPE
	local s = Stands.STAIRS
	local toward = IN + UP
	Kit.face(shape, { v3(-a + s, y1, z1), v3(a - s, y1, z1), v3(b - s, y2, z2), v3(-b + s, y2, z2) }, toward, seats)
	for _, way in { -1, 1 } do
		Kit.face(shape, {
			v3(way * a, y1, z1),
			v3(way * (a - s), y1, z1),
			v3(way * (b - s), y2, z2),
			v3(way * b, y2, z2),
		}, toward, stairs)
	end
end

local function steps(shape: Shape.Shape)
	local _, first = Stands.row(1)
	-- The way behind the wall.
	across(shape, Plan.WALL + 6, first - 1.4, FIRST - Stands.DEEP / 2, first - 1.4, TREAD, TREAD)
	local before = first - 1.4
	for i = 1, Stands.ROWS do
		local radius, y = Stands.row(i)
		local z1, z2 = radius - Stands.DEEP / 2, radius + Stands.DEEP / 2
		across(shape, z1, before, z1, y, RISER, STAIR)
		across(shape, z1, y, z2, y, TREAD, Kit.STEEL)
		before = y
	end
	-- The rim: a parapet that leans in, and the outside down to the ground.
	Kit.arc(shape, {
		{ y = before, from = TOP, to = TOP + 5 },
		{ y = Plan.free(TOP) - 3.4, from = TOP, to = TOP + 5 },
		{ y = Plan.free(TOP) - 2.4, from = TOP - 0.8, to = TOP + 6 },
		{ y = Plan.free(TOP) - 0.6, from = TOP - 0.8, to = TOP + 6 },
	}, { color = Kit.STEEL, line = 0, bands = { [1] = Kit.DARK, [3] = Kit.PLATE } })
	across(shape, TOP + 5, before, TOP + 9, 0, Kit.DEEP, Kit.DEEP)
end

local function lights(shape: Shape.Shape)
	-- Two steps with a line of light along the edge.
	for _, i in { 5, 9 } do
		local radius, y = Stands.row(i)
		local z = radius - Stands.DEEP / 2 - 0.05
		local x = z * Kit.SLOPE - Stands.STAIRS
		Kit.line(shape, v3(-x, y - 0.35, z), v3(x, y - 0.35, z), 0.5, IN)
	end
	-- The ring along the top.
	local z = TOP - 0.86
	local x = z * Kit.SLOPE
	Kit.line(shape, v3(-x, Plan.free(TOP) - 1.5, z), v3(x, Plan.free(TOP) - 1.5, z), 0.9, IN)
	-- The rails beside the stairs.
	local r1, y1 = Stands.row(1)
	local r2, y2 = Stands.row(Stands.ROWS)
	for _, way in { -1, 1 } do
		local a = v3(way * (r1 * Kit.SLOPE - Stands.STAIRS + 0.2), y1 + 2.4, r1)
		local b = v3(way * (r2 * Kit.SLOPE - Stands.STAIRS + 0.2), y2 + 2.4, r2)
		Kit.line(shape, a, b, 0.4, IN + UP)
	end
end

-- Above the gate: a slope of plates instead of people.
local function ramp(shape: Shape.Shape)
	local from, to = Plan.WALL + 7, TOP + 5
	local plates = 6
	for i = 1, plates do
		local z1 = from + (to - from) * (i - 1) / plates
		local z2 = from + (to - from) * i / plates - 0.7
		local y1, y2 = Plan.free(z1) - 2.4, Plan.free(z2) - 2.4
		across(shape, z1, y1, z2, y2, if i % 2 == 0 then Kit.STEEL else Kit.DARK, Kit.PLATE)
		across(shape, z2, y2 - 0.4, z2 + 0.7, y2 - 0.1, Kit.INK, Kit.INK)
	end
	local y = Plan.free(to) - 2.4
	across(shape, to, y, to + 4, 0, Kit.DEEP, Kit.DEEP)
	-- Its sides, down to the steps of the neighbours.
	for _, way in { -1, 1 } do
		Kit.face(shape, {
			v3(way * from * Kit.SLOPE, Plan.free(from) - 2.4, from),
			v3(way * to * Kit.SLOPE, y, to),
			v3(way * to * Kit.SLOPE, y - 12, to),
			v3(way * from * Kit.SLOPE, 0, from),
		}, v3(way, 0, 0), Kit.DARK)
	end
end

local function rampLight(shape: Shape.Shape)
	for i = 0, 4 do
		local z = Plan.WALL + 16 + i * 11
		local wide = 8 + i * 1.6
		local function at(x: number, r: number): Vector3
			return v3(x, Plan.free(r) - 2.2, r)
		end
		for _, way in { -1, 1 } do
			Kit.face(shape, {
				at(0, z),
				at(0, z + 2.2),
				at(way * wide, z + 2.2 + wide * 0.6),
				at(way * wide, z + wide * 0.6),
			}, IN + UP, nil, true)
		end
	end
end

local around = Kit.sides()

Stands.items = {
	{ folder = "Stands", name = "Steps", draw = steps, angles = around, tinted = true },
	{ folder = "Stands", name = "StepsLight", draw = lights, angles = around, team = true },
	{ folder = "Stands", name = "Ramp", draw = ramp, angles = Kit.GATES, tinted = true },
	{ folder = "Stands", name = "RampLight", draw = rampLight, angles = Kit.GATES, team = true },
} :: { Kit.Item }

return Stands
