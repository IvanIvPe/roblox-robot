--!strict
-- Small meshes made once on the server and copied by the clients, for the effects.

local Meshes = require(script.Parent.Meshes)
local Palette = require(script.Parent.Palette).Frost
local Robots = require(script.Parent.Robots)
local Shape = require(script.Parent.Shape)

local P = Shape.P

local Templates = {}

Templates.FOLDER = "MechTemplates"

local function ball(
	shape: Shape.Shape,
	frame: CFrame,
	radius: number,
	sides: number,
	rows: number,
	options: Shape.Options
)
	local profile = {}
	for i = 0, rows do
		local angle = (i / rows - 0.5) * math.pi
		local ring = if i == 0 or i == rows then 0 else math.cos(angle) * radius
		profile[i + 1] = Vector2.new(ring, math.sin(angle) * radius)
	end
	shape:lathe(frame, profile, sides, options)
end

local draw: { [string]: (Shape.Shape) -> () } = {
	-- All of the snow has a radius of about 1; the effects scale it.
	Snowball = function(shape)
		ball(shape, CFrame.identity, 1, 9, 6, { color = Palette.snow, line = 0.05 })
	end,
	-- The shot: a ball of energy that charges, and the bolt that flies along -Z, 1 thick and 1 long.
	Core = function(shape)
		ball(shape, CFrame.identity, 1, 12, 8, { glow = true })
	end,
	Bolt = function(shape)
		shape:lathe(
			CFrame.Angles(-math.pi / 2, 0, 0),
			P(0, -0.62, 0.35, -0.38, 0.8, 0.05, 1, 0.24, 0.72, 0.33, 0, 0.38),
			10,
			{ glow = true }
		)
	end,
	Chunk = function(shape)
		shape:lathe(CFrame.Angles(0.3, 0, 0.2), P(0, -0.9, 0.85, -0.35, 0.95, 0.3, 0.4, 0.85, 0, 0.95), 5, {
			color = Palette.snow,
			line = 0.07,
		})
	end,
	-- A burnt place on the ground: a flat star with uneven rays.
	Scorch = function(shape)
		local outline = {}
		for i, radius in { 1, 0.55, 0.8, 0.5, 0.95, 0.6, 0.72, 0.48, 1, 0.52, 0.85, 0.58, 0.68, 0.5, 0.92, 0.55 } do
			local angle = i / 16 * 2 * math.pi
			outline[i] = Vector2.new(math.cos(angle), math.sin(angle)) * radius
		end
		shape:plate(CFrame.Angles(math.pi / 2, 0, 0), outline, 0.06, { glow = true, line = 0 })
	end,
	Ring = function(shape)
		shape:lathe(CFrame.identity, P(0.92, -0.5, 1, -0.5, 1, 0.5, 0.92, 0.5), 32, { glow = true, hollow = true })
	end,
}

-- A folder with one Model for each of them. Yields.
function Templates.build(): Folder
	local folder = Instance.new("Folder")
	folder.Name = Templates.FOLDER
	for name, drawing in draw do
		local shape = Shape.new()
		drawing(shape)
		local model = Instance.new("Model")
		model.Name = name
		for i, entry in Meshes.build(shape, Robots.byId.Frost.glow) do
			local part = entry.part
			part.Name = entry.kind
			part.Anchored = true
			part.CFrame = CFrame.new(entry.center)
			part.Parent = model
			if i == 1 then
				model.PrimaryPart = part
			end
		end
		model.WorldPivot = CFrame.identity
		if model.PrimaryPart then
			model.PrimaryPart.PivotOffset = model.PrimaryPart.CFrame:Inverse()
		end
		model.Parent = folder
	end
	return folder
end

return Templates
