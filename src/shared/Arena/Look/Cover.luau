--!strict
-- Builds a cover of any map: what stops shots until it breaks. Every map draws the pieces: `base` stays in the floor, `core` blows up
-- with the last hit, and around it stand Plan.COVER_PLATES plates that fall off one by one.

local Mech = script.Parent.Parent.Parent.Mech
local Glow = require(Mech.Glow)
local Meshes = require(Mech.Meshes)
local Shape = require(Mech.Shape)
local Plan = require(script.Parent.Parent.Plan)

local SIDES = Plan.COVER_PLATES

export type Design = {
	light: Color3,
	base: (Shape.Shape) -> (),
	core: (Shape.Shape) -> (),
	-- A plate on the front side, -Z. Two kinds take turns around the core.
	plate: (second: boolean) -> (Shape.Shape) -> (),
}

local Cover = {}

-- One pillar on y = 0 around the Y axis, and its number of triangles. Yields.
function Cover.build(design: Design): (Model, number)
	local model = Instance.new("Model")
	model.Name = "Cover"
	local triangles, waiting = 0, 4
	local failure: string?

	local function add(draw: (Shape.Shape) -> (), names: { [string]: CFrame })
		task.spawn(function()
			local ok, problem = pcall(function()
				local shape = Shape.new()
				draw(shape)
				for _, entry in (Meshes.build(shape, Glow.arena(design.light))) do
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
	add(design.base, { base = CFrame.identity })
	add(design.core, { core = CFrame.identity })
	add(design.plate(false), odd)
	add(design.plate(true), even)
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
