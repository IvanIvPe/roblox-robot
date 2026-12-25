--!strict
-- Small meshes made once on the server and copied by the clients: the snow of the effects and the snowmen to shoot at.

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

local function snowman(shape: Shape.Shape)
	local snow = { color = Palette.snow }
	ball(shape, CFrame.new(0, 2.6, 0), 3, 9, 6, snow)
	ball(shape, CFrame.new(0, 6.4, 0) * CFrame.Angles(0, 0.4, 0), 2.2, 9, 6, snow)
	ball(shape, CFrame.new(0, 9.3, 0), 1.6, 9, 6, snow)
	-- Scarf, hat and carrot in the colours of the mech.
	shape:lathe(CFrame.new(0, 8.05, 0), P(1.1, -0.35, 1.75, -0.3, 1.75, 0.3, 1.1, 0.35), 10, {
		color = Palette.rust,
		hollow = true,
	})
	shape:plate(CFrame.new(0.9, 7, -2) * CFrame.Angles(0.15, 0, 0.12), P(-0.4, 1, 0.4, 1, 0.45, -1, -0.45, -1), 0.3, {
		color = Palette.rust,
	})
	shape:lathe(
		CFrame.new(0, 10.5, 0) * CFrame.Angles(0, 0, 0.12),
		P(0, 0, 2, 0, 2, 0.3, 1.25, 0.35, 1.35, 2.1, 0, 2.1),
		9,
		{
			color = Palette.navy,
			bands = { [4] = Palette.deep },
		}
	)
	shape:lathe(Shape.along(Vector3.new(0, 9.3, -1.4), Vector3.new(0, -0.12, -1)), P(0, 0, 0.36, 0, 0, 2), 6, {
		color = Palette.orange,
	})
	for _, x in { -0.55, 0.55 } do
		ball(shape, CFrame.new(x, 9.85, -1.4), 0.24, 6, 4, { color = Palette.deep, line = 0 })
	end
	for i = 0, 2 do
		ball(shape, CFrame.new(0, 7.2 - i * 0.9, -2.1 - 0.06 * i), 0.24, 6, 4, { color = Palette.deep, line = 0 })
	end
	for _, side in { -1, 1 } do
		shape:lathe(
			Shape.along(Vector3.new(1.8 * side, 6.8, 0), Vector3.new(side, 0.55, -0.1)),
			P(0.2, 0, 0.13, 2.6, 0, 2.9),
			5,
			{ color = Palette.iron }
		)
	end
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
	Mound = function(shape)
		shape:lathe(CFrame.identity, P(1, 0, 0.93, 0.05, 0.7, 0.09, 0, 0.13), 13, { color = Palette.snow, line = 0 })
	end,
	Ring = function(shape)
		shape:lathe(CFrame.identity, P(0.92, -0.5, 1, -0.5, 1, 0.5, 0.92, 0.5), 32, { glow = true, hollow = true })
	end,
	Snowman = snowman,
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
