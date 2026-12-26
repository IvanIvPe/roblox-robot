--!strict
-- The arena in the test place: what mechs and players can't walk through (at once), and its models (they take some seconds). The
-- numbers are in shared/Arena/Plan, the look in shared/Arena/Look.
-- There is one circle for all fights, with the stadium around it. The maps wait in ReplicatedStorage.MechMaps; every client puts the
-- one of its fight into the arena, with the covers (client/Arena/Map).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maps = require(Shared.Arena.Maps)
local Plan = require(Shared.Arena.Plan)

local Arena = {}
Arena.__index = Arena

-- Over the ground of the place, so that the two never lie in the same plane.
local LIFT = 0.5
-- The invisible walls hold players in; nobody jumps over them.
local WALL_HEIGHT, WALL_THICK = 70, 6
-- A plain floor just under the plates. Once the mesh of the plates never arrived at one client, and there was the grey
-- ground of the place instead.
local PLAIN, PLAIN_DEPTH, PLAIN_HEIGHT = Color3.fromRGB(51, 56, 73), 0.3, 0.12

type Data = {
	at: CFrame,
	model: Model,
	-- The finished maps, by their id.
	maps: Folder,
}
export type Arena = typeof(setmetatable({} :: Data, Arena))

local function solid(size: Vector3, frame: CFrame, parent: Instance, shape: Enum.PartType?): Part
	local part = Instance.new("Part")
	part.Name = "Solid"
	part.Anchored = true
	part.CanTouch = false
	part.Transparency = 1
	part.CastShadow = false
	part.Shape = shape or Enum.PartType.Block
	part.Size = size
	part.CFrame = frame
	part.Parent = parent
	return part
end

-- An upright cylinder: its axis is the X of the part.
local function column(radius: number, height: number, bottom: CFrame, parent: Instance): Part
	local frame = bottom * CFrame.new(0, height / 2, 0) * CFrame.Angles(0, 0, math.pi / 2)
	return solid(Vector3.new(height, 2 * radius, 2 * radius), frame, parent, Enum.PartType.Cylinder)
end

-- `ground` lies in the middle, on the ground of the place; the first mech starts on its -X.
function Arena.new(ground: CFrame): Arena
	local at = ground + Vector3.yAxis * LIFT
	local model = Instance.new("Model")
	model.Name = "Arena"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model:SetAttribute("At", at)
	column(Plan.WALL + 8, 4, at * CFrame.new(0, -4, 0), model)
	local plain = column(Plan.WALL + 2, PLAIN_HEIGHT, at * CFrame.new(0, -PLAIN_DEPTH - PLAIN_HEIGHT, 0), model)
	plain.Name = "Plain"
	plain.CanCollide, plain.CanQuery = false, false
	plain.Material = Enum.Material.SmoothPlastic
	plain.Color, plain.Transparency = PLAIN, 0
	local wide = 2 * (Plan.WALL + WALL_THICK) * math.tan(math.pi / Plan.SIDES)
	for i = 1, Plan.SIDES do
		local side = at
			* CFrame.Angles(0, 2 * math.pi * i / Plan.SIDES, 0)
			* CFrame.new(Plan.WALL + WALL_THICK / 2, WALL_HEIGHT / 2, 0)
		-- What a player points at lies in the ring, also when the camera is outside of it.
		solid(Vector3.new(WALL_THICK, WALL_HEIGHT, wide), side, model).CanQuery = false
	end

	CollectionService:AddTag(model, Plan.TAG)
	model.Parent = workspace
	local maps = Instance.new("Folder")
	maps.Name = "MechMaps"
	maps.Parent = ReplicatedStorage

	return setmetatable({ at = at, model = model, maps = maps } :: Data, Arena)
end

-- The clients wait until all parts of a model have arrived.
local function count(look: Model)
	local parts = 0
	for _, part in look:GetDescendants() do
		parts += if part:IsA("BasePart") then 1 else 0
	end
	look:SetAttribute("Parts", parts)
end

-- Builds the stadium and the first map; yields for some seconds.
function Arena.draw(self: Arena)
	local Look = require(Shared.Arena.Look) :: any
	local stadium = Look.stadium(self.at) :: Model
	count(stadium)
	stadium.Parent = self.model
	self:add(Maps.usual)
end

-- Builds the map `map`; it can be played on as soon as it lies in `maps`. Yields.
function Arena.add(self: Arena, map: Maps.Map)
	local Look = require(Shared.Arena.Look) :: any
	local look = Look.map(map.id, self.at) :: Model
	count(look)
	look.Parent = self.maps
end

return Arena
