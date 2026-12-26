--!strict
-- One side of the wall of the city: armour plates on a dark body, in the frame of Rail. Repeated on every side but the two gates.

local Look = script.Parent.Parent
local Kit = require(Look.Kit)
local Rail = require(Look.Rail)
local Shape = require(Look.Parent.Parent.Mech.Shape)
local Plan = require(Look.Parent.Plan)

local P = Shape.P
local v3 = Vector3.new
local IN = Vector3.new(0, 0, -1)
-- The inner face, and the front of the body behind the plates.
local FACE = Plan.WALL
local BODY = FACE + 1.5
local LINE = 0.16

local function side(shape: Shape.Shape)
	Kit.arc(shape, {
		{ y = 0, from = BODY, to = FACE + 7 },
		{ y = 14.4, from = BODY, to = FACE + 7 },
	}, { color = Kit.DARK, line = 0 })
	-- Kick plate below, with a slanted edge.
	Kit.arc(shape, {
		{ y = 0, from = FACE, to = BODY + 0.5, away = 2 },
		{ y = 1.3, from = FACE, to = BODY + 0.5, away = 2 },
		{ y = 2.1, from = FACE + 0.9, to = BODY + 0.5, away = 2 },
	}, { color = Kit.STEEL, line = LINE })
	Rail.coping(shape)

	-- The big plate, folded along the middle.
	shape:plate(
		CFrame.new(0, 7.4, BODY - 0.35),
		P(-7.4, 4.6, 7.4, 4.6, 9.8, 1.6, 7.6, -4.6, -7.6, -4.6, -9.8, 1.6),
		0.8,
		{
			color = Kit.PLATE,
			edge = Kit.PALE,
			bevel = 0.34,
			line = LINE,
			ridge = { v3(-6.6, 1.1, 0.75), v3(6.6, 1.1, 0.75) },
		}
	)
	shape:both(function(right)
		-- Beside it: a slanted plate with a slot of light.
		right:plate(CFrame.new(12.4, 7.4, BODY - 0.25), P(-3.6, 4.6, 2.6, 4.6, 2.6, -4.6, -5.6, -4.6, -3.2, 1.6), 0.7, {
			color = Kit.STEEL,
			edge = Kit.PLATE,
			bevel = 0.3,
			line = LINE,
		})
	end)
end

local function sideLight(shape: Shape.Shape)
	local z = BODY - 0.05
	shape:both(function(right)
		for i = 0, 1 do
			local x = 12.1 + i * 1.5
			Kit.line(right, v3(x - 1.1, 4.4, z - 0.62), v3(x + 0.5, 10.2, z - 0.62), 0.5, IN)
		end
	end)
end

local around = Kit.sides()

return {
	{
		folder = "Wall",
		name = "Side",
		draw = function(shape)
			side(shape)
			Rail.post(shape)
		end,
		angles = around,
		shadow = true,
	},
	{
		folder = "Wall",
		name = "SideLight",
		draw = function(shape)
			sideLight(shape)
			Rail.light(shape)
		end,
		angles = around,
		team = true,
	},
} :: { Kit.Item }
