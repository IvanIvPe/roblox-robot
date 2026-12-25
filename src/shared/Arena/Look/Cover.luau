--!strict
-- A pillar that stops shots until it breaks: a column of energy in a cage, behind six plates that fall off one by one, on a
-- socket that stays in the floor. Six sides, one plate on each.

local Kit = require(script.Parent.Kit)
local Mech = script.Parent.Parent.Parent.Mech
local Glow = require(Mech.Glow)
local Meshes = require(Mech.Meshes)
local Shape = require(Mech.Shape)
local Plan = require(script.Parent.Parent.Plan)

local P, v3 = Shape.P, Vector3.new
local OUT = Vector3.new(0, 0, -1)
local LINE = 0.14
local LIGHT = Color3.fromRGB(150, 186, 240)
-- Lighter than the wall, so that one sees at once where to hide.
local SHELL = Color3.fromRGB(118, 132, 170)

local R, H = Plan.COVER_RADIUS, Plan.COVER_HEIGHT
local SIDES = Plan.COVER_PLATES
-- From the axis to the back of a plate.
local BACK = R * 0.8

local function base(shape: Shape.Shape)
	shape:lathe(CFrame.identity, P(R + 2.2, 0, R + 2.2, 0.3, R + 1.3, 0.86, 0, 0.86), SIDES, {
		color = Kit.PLATE,
		edge = Kit.PALE,
		bands = { [3] = Kit.DARK },
		line = LINE,
	})
	-- A line of light on the slanted edge, and the hole where the energy came from: seen when the pillar is gone.
	for i = 0, SIDES - 1 do
		local turn = CFrame.Angles(0, math.rad(360 / SIDES * i), 0)
		local flat = math.cos(math.rad(180 / SIDES))
		local z, y = (R + 1.75) * flat, 0.62
		Kit.line(shape, turn * v3(-4.6, y, -z), turn * v3(4.6, y, -z), 0.34, turn * (OUT + Vector3.yAxis * 1.5))
	end
	local hole = {}
	for i = 0, SIDES - 1 do
		local a = math.rad(360 / SIDES * (i + 0.5))
		hole[i + 1] = v3(math.sin(a) * 3.4, 0.96, math.cos(a) * 3.4)
	end
	Kit.face(shape, hole, Vector3.yAxis, nil, true)
end

local function core(shape: Shape.Shape)
	local top = H - 1.5
	shape:lathe(CFrame.identity, P(0, 0.9, R * 0.86, 0.9, R * 0.86, 2.4, R * 0.62, 3.6, 0, 3.6), SIDES, {
		color = Kit.STEEL,
		line = LINE,
	})
	-- The cap reaches over the plates.
	shape:lathe(
		CFrame.identity,
		P(
			0,
			top - 2.4,
			R * 0.62,
			top - 2.4,
			R * 0.86,
			top - 1,
			R * 0.86,
			top,
			R * 1.12,
			top + 0.1,
			R * 1.12,
			top + 0.7,
			R * 0.98,
			H,
			0,
			H
		),
		SIDES,
		{ color = Kit.PLATE, line = LINE, bands = { [6] = Kit.PALE, [8] = Kit.STEEL } }
	)
	for i = 0, SIDES - 1 do
		local turn = CFrame.Angles(0, math.rad(360 / SIDES * (i + 0.5)), 0)
		-- The bars of the cage stand behind the joints of the plates.
		Kit.block(shape, turn * CFrame.new(0, H / 2, -R * 0.7), v3(0.9, H - 7, 0.9), { color = Kit.STEEL, line = 0.1 })
	end
	for _, y in { H * 0.36, H * 0.64 } do
		shape:lathe(
			CFrame.identity,
			P(R * 0.56, y - 0.5, R * 0.72, y - 0.5, R * 0.72, y + 0.5, R * 0.56, y + 0.5),
			SIDES,
			{ color = Kit.PLATE, hollow = true, line = 0.1 }
		)
	end
	-- The energy, thinner at the rings of the cage.
	local thick, thin = R * 0.52, R * 0.4
	shape:lathe(
		CFrame.identity,
		P(
			thin,
			3.5,
			thick,
			5.5,
			thick,
			H * 0.31,
			thin,
			H * 0.36,
			thick,
			H * 0.41,
			thick,
			H * 0.59,
			thin,
			H * 0.64,
			thick,
			H * 0.69,
			thick,
			top - 4,
			thin,
			top - 2.3
		),
		8,
		{ glow = true }
	)
	-- On the cap, seen by the drivers from above.
	local outer, inner = {}, {}
	for i = 0, SIDES do
		local a = math.rad(360 / SIDES * (i + 0.5))
		local way = v3(math.sin(a), 0, math.cos(a))
		outer[i + 1] = way * R * 0.62 + v3(0, H + 0.05, 0)
		inner[i + 1] = way * R * 0.46 + v3(0, H + 0.05, 0)
	end
	Kit.ribbon(shape, outer, inner, Vector3.yAxis, nil, true)
end

-- A plate on the front side. Two kinds take turns around the pillar.
local function plate(second: boolean): (Shape.Shape) -> ()
	return function(shape)
		local low, high = 1.1, H - 1.75
		local middle, half = (low + high) / 2, (high - low) / 2
		local thick = 1
		local face = CFrame.new(0, middle, -BACK - thick / 2)
		local w = 3.95
		shape:plate(
			face,
			P(
				-w + 0.8,
				half,
				w - 0.8,
				half,
				w,
				half - 1.4,
				w,
				-half + 1.4,
				w - 0.8,
				-half,
				-w + 0.8,
				-half,
				-w,
				-half + 1.4,
				-w,
				half - 1.4
			),
			thick,
			{
				color = if second then Kit.PLATE else SHELL,
				edge = Kit.PALE,
				bevel = 0.36,
				line = LINE,
			}
		)
		-- A folded shield over its middle, higher or lower in turns.
		local up = if second then 2.6 else -2.6
		shape:plate(
			face * CFrame.new(0, up, -thick / 2 - 0.1),
			P(-2.7, 5.4, 2.7, 5.4, 3.2, 3.6, 3.2, -3.2, 0, -6, -3.2, -3.2, -3.2, 3.6),
			0.6,
			{
				color = if second then SHELL else Kit.PALE,
				edge = Kit.PALE,
				bevel = 0.3,
				line = LINE,
				ridge = { v3(0, 3.6, 0.55), v3(0, -3, 0.55) },
			}
		)
		-- Bars of light on the free end.
		local z = -BACK - thick - 0.06
		for i = 0, 2 do
			local y = middle + (if second then -(4.6 + i * 1.7) else 4.6 + i * 1.7)
			local wide = 2.4 - i * 0.55
			Kit.line(shape, v3(-wide, y, z), v3(wide, y, z), 0.6, OUT)
		end
	end
end

local Cover = {}

-- One pillar on y = 0 around the Y axis, and its number of triangles. Yields.
function Cover.build(): (Model, number)
	local model = Instance.new("Model")
	model.Name = "Cover"
	local triangles, waiting = 0, 4
	local failure: string?

	local function add(draw: (Shape.Shape) -> (), names: { [string]: CFrame })
		task.spawn(function()
			local ok, problem = pcall(function()
				local shape = Shape.new()
				draw(shape)
				for _, entry in (Meshes.build(shape, Glow.arena(LIGHT))) do
					for name, turn in names do
						local part = entry.part:Clone()
						part.Name = `{name}_{entry.kind}`
						part.Anchored = true
						part.CastShadow = entry.kind == "paint"
						part.CFrame = turn * CFrame.new(entry.center)
						part.Parent = model
						triangles += entry.count
					end
					entry.part:Destroy()
				end
			end)
			if not ok then
				failure = tostring(problem)
			end
			waiting -= 1
		end)
	end

	local odd, even = {}, {}
	for i = 1, SIDES do
		local turn = CFrame.Angles(0, math.rad(360 / SIDES * (i - 1)), 0)
		if i % 2 == 1 then
			odd[`plate{i}`] = turn
		else
			even[`plate{i}`] = turn
		end
	end
	add(base, { base = CFrame.identity })
	add(core, { core = CFrame.identity })
	add(plate(false), odd)
	add(plate(true), even)
	while waiting > 0 do
		task.wait()
	end
	assert(not failure, failure)

	-- The pivot is the middle of the foot.
	local root = model:FindFirstChild("base_paint") :: MeshPart
	model.PrimaryPart = root
	root.PivotOffset = root.CFrame:Inverse()
	return model, triangles
end

return Cover
