--!strict
-- Every model with the tag of the mechs comes alive on this client.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Mech = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Mech")
local Puppet = require(Mech:WaitForChild("Puppet"))

local TAG = (require(Mech) :: any).TAG
local release: { [Instance]: () -> () } = {}

local function add(model: Instance)
	local letGo = Puppet.attach(model :: Model)
	if CollectionService:HasTag(model, TAG) and model:IsDescendantOf(workspace) then
		release[model] = letGo
	else
		letGo()
	end
end

CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(model)
	local letGo = release[model]
	if letGo then
		release[model] = nil
		letGo()
	end
end)
for _, model in CollectionService:GetTagged(TAG) do
	task.spawn(add, model)
end
