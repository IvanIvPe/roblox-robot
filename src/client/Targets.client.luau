--!strict
-- A snowman that the server takes away bursts into snow on this client.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Burst = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Mech"):WaitForChild("Burst"))

Burst.prepare()
CollectionService:GetInstanceRemovedSignal("SnowTarget"):Connect(function(target)
	Burst.splash((target :: Model):GetPivot().Position, 0.5)
end)
