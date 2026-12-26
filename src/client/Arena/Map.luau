--!strict
-- Puts the map of the fight that this client sees into the arena: `MechMap` on ReplicatedStorage (client/Seen) says which one. The covers
-- change at once, because the rules need them; the models, the light, the tone of the stadium and the weather together, when all
-- parts of the map have arrived. The map before goes back to the others in ReplicatedStorage.MechMaps.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Arena")
local Light = require(Rules:WaitForChild("Light"))
local Maps = require(Rules:WaitForChild("Maps"))
local Themes = require(Rules:WaitForChild("Themes"))
local Covers = require(script.Parent:WaitForChild("Covers"))
local Crowd = require(script.Parent:WaitForChild("Crowd"))
local Weather = require(script.Parent:WaitForChild("Weather"))
local Models = require(script.Parent.Parent:WaitForChild("Models"))

local Map = {}

local WORD = "MechMap"

-- `arena` is the model with the colliders; `at` its frame. Yields until the stadium is there, and returns it.
function Map.start(arena: Instance, at: CFrame)
	local folder = ReplicatedStorage:WaitForChild("MechMaps", math.huge)
	local wanted, shown = "", nil :: Model?
	local stadium: Instance?
	-- Parts of the stands that this map leaves out.
	local hidden: { [Instance]: Instance } = {}

	-- The tone of the stadium and its stands.
	local function dress(id: string)
		local theme = Themes[id]
		local plain = arena:FindFirstChild("Plain")
		if plain then
			(plain :: Part).Color = theme.plain
		end
		if not stadium then
			return
		end
		for part, parent in hidden do
			part.Parent = parent
		end
		table.clear(hidden)
		for _, part in stadium:GetDescendants() do
			if not part:IsA("BasePart") then
				continue
			end
			if part:GetAttribute("Tinted") then
				part.Color = theme.steel
			end
			local parent = part.Parent :: Instance
			-- The slopes above the gates always stay.
			if
				(parent.Name == "Fans" or string.find(part.Name, "^Steps"))
				and math.abs(math.sin(part:GetAttribute("Angle") :: number)) < theme.stands
			then
				hidden[part] = parent
			end
		end
		for part in hidden do
			part.Parent = nil
		end
	end

	local function show()
		local id = ReplicatedStorage:GetAttribute(WORD) :: string? or Maps.usual.id
		if id == wanted then
			return
		end
		wanted = id
		Covers.map(Maps.byId[id], at)
		local model = Models.place(id)
		-- Meanwhile it may be another fight.
		if wanted ~= id or model == shown then
			return
		end
		if shown then
			shown.Parent = folder
		end
		shown = model
		model.Parent = arena
		Covers.look(id, Models.covers[id])
		Light.map(id)
		Weather.set(Themes[id].weather)
		dress(id)
		Crowd.watch(arena)
	end

	ReplicatedStorage:GetAttributeChangedSignal(WORD):Connect(show)
	task.spawn(show)

	-- The server draws it in the first seconds of the game.
	local late = Models.place(Models.STADIUM)
	stadium = late
	dress(if shown then shown.Name else Maps.usual.id)
	Crowd.watch(arena)
	return late
end

return Map
