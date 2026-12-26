--!strict
-- The fight that this player sees, one of many on the server (attribute `MechRoom` of the player). The server only sends
-- numbers (server/Room); here they become the mechs, and the covers of the arena look as they do in that fight. Everybody
-- else on this client only knows this one fight: the attributes of the room are on ReplicatedStorage, the mechs are models
-- in the workspace with the tag of the mechs. All of that is only on this client.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Models = require(script.Parent:WaitForChild("Models"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Detail = require(Shared:WaitForChild("Mech"):WaitForChild("Detail"))
local Field = require(Shared:WaitForChild("Mech"):WaitForChild("Field"))
local mech = require(Shared:WaitForChild("Mech")) :: any

local player = Players.LocalPlayer
local rooms = ReplicatedStorage:WaitForChild("MechRooms", math.huge)

-- In this order when a room opens: who hears of the state of the fight reads the others.
local WORDS = { "MechMap", "MechGame", "MechPlace", "MechLevel", "MechTitle", "MechStart", "MechWave" }
local STATE = "MechFight"

-- What was connected for this room, and its mechs by the folder of the server.
local open: { RBXScriptConnection } = {}
local shown: { [Instance]: Model } = {}
local current: Instance?

local function remove(state: Instance)
	local model = shown[state]
	if model then
		shown[state] = nil
		model:Destroy()
	end
end

local function add(state: Instance)
	local template = Models.get(state:GetAttribute("Robot") :: string)
	-- Waiting for it, the round may be over.
	if state.Parent ~= current or shown[state] then
		return
	end
	local model = template:Clone()
	Detail.trim(model, state:GetAttribute("Driver") == player.UserId)
	for name, value in state:GetAttributes() do
		model:SetAttribute(name, value)
	end
	mech.paint(model, state:GetAttribute("Paint"))
	model:PivotTo((state:GetAttribute("Root") :: CFrame) * template:GetPivot())
	shown[state] = model
	table.insert(
		open,
		state.AttributeChanged:Connect(function(name)
			model:SetAttribute(name, state:GetAttribute(name))
		end)
	)
	CollectionService:AddTag(model, mech.TAG)
	model.Parent = workspace
end

Detail.changed.Event:Connect(function()
	for state, model in shown do
		Detail.trim(model, state:GetAttribute("Driver") == player.UserId)
	end
end)

-- The cover `model` stands on the map (client/Arena/Covers); `state` says how it is in this fight.
local function cover(state: Instance, model: any)
	local function copy(name: string)
		model:SetAttribute(name, state:GetAttribute(name))
		if name == "Standing" then
			local solid = model:FindFirstChild("Solid")
			if solid then
				solid.CanCollide, solid.CanQuery = state:GetAttribute(name), state:GetAttribute(name)
			end
		end
	end
	-- Another fight, nothing has just happened here.
	model:SetAttribute("Quiet", os.clock())
	for _, name in { "From", "Health", "Standing" } do
		copy(name)
	end
	table.insert(open, state.AttributeChanged:Connect(copy))
end

local function enter(room: Instance)
	current = room
	for _, name in WORDS do
		ReplicatedStorage:SetAttribute(name, room:GetAttribute(name))
	end
	local covers = room:WaitForChild("Covers", 10)
	if current ~= room or not covers then
		return
	end
	for _, model in CollectionService:GetTagged(Field.TAG) do
		local state = covers:FindFirstChild((string.gsub(model.Name, "Cover", "")))
		if state then
			cover(state, model)
		end
	end
	table.insert(open, room.ChildRemoved:Connect(remove))
	table.insert(
		open,
		room.ChildAdded:Connect(function(child)
			if child.Name == "Mech" then
				add(child)
			end
		end)
	)
	for _, child in room:GetChildren() do
		if child.Name == "Mech" then
			task.spawn(add, child)
		end
	end
	table.insert(
		open,
		room.AttributeChanged:Connect(function(name)
			ReplicatedStorage:SetAttribute(name, room:GetAttribute(name))
		end)
	)
	ReplicatedStorage:SetAttribute(STATE, room:GetAttribute(STATE))
end

local function leave()
	current = nil
	for _, connection in open do
		connection:Disconnect()
	end
	table.clear(open)
	for state in shown do
		remove(state)
	end
end

local function look()
	local id = player:GetAttribute("MechRoom") :: string?
	local room = if id then rooms:FindFirstChild(id) else nil
	if room and room ~= current then
		leave()
		enter(room)
	end
end

(ReplicatedStorage:WaitForChild("MechTell") :: RemoteEvent).OnClientEvent:Connect(function(state, event, ...)
	local model: any = state and shown[state]
	if model then
		model[event]:Fire(...)
	end
end)
player:GetAttributeChangedSignal("MechRoom"):Connect(look)
-- The folder of a room can come after the news of it.
rooms.ChildAdded:Connect(look)
rooms.ChildRemoved:Connect(function(room)
	if room == current then
		leave()
	end
end)
-- Covers of another map, or that came late.
CollectionService:GetInstanceAddedSignal(Field.TAG):Connect(function(model)
	local covers = current and current:FindFirstChild("Covers")
	local state = covers and covers:FindFirstChild((string.gsub(model.Name, "Cover", "")))
	if state then
		cover(state, model)
	end
end)
look()

-- Players who fight somewhere else are not here: neither they nor their names. In a mech or while watching one sees nobody
-- who walks around on foot either.
local Helm = require(Shared:WaitForChild("Mech"):WaitForChild("Helm"))
local hidden: { [Humanoid]: Enum.HumanoidDisplayDistanceType } = {}
local FIGHTS = { computer = true, duel = true }

local function onFoot(): boolean
	return Helm.model == nil and not Helm.watching
end

local function people()
	local drives = {}
	for _, model in shown do
		drives[model:GetAttribute("Driver") or 0] = true
	end
	for _, other in Players:GetPlayers() do
		local character = other ~= player and other.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not character or not humanoid then
			continue
		end
		local fights = FIGHTS[other:GetAttribute("MechDoing") :: string] == true
		local here = if fights
			then other:GetAttribute("MechRoom") == player:GetAttribute("MechRoom")
				-- In a cup one also stands around and waits.
				and (drives[other.UserId] == true or onFoot())
			else onFoot()
		if not here and not hidden[humanoid] then
			hidden[humanoid] = humanoid.DisplayDistanceType
			humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		elseif here and hidden[humanoid] then
			humanoid.DisplayDistanceType = hidden[humanoid]
			hidden[humanoid] = nil
		elseif here then
			continue
		end
		-- Again and again: a hat can come late.
		for _, thing in character:GetDescendants() do
			if thing:IsA("BasePart") or thing:IsA("Decal") then
				(thing :: any).LocalTransparencyModifier = if here then 0 else 1
			end
		end
	end
	for humanoid in hidden do
		if not humanoid:IsDescendantOf(game) then
			hidden[humanoid] = nil
		end
	end
end
while true do
	people()
	task.wait(0.25)
end
