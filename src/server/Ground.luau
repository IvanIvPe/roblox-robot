--!strict
-- How high the ground is. Covers and characters are not ground.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Field = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Mech.Field)

local Ground = {}

function Ground.under(position: Vector3): number
	local ignore: { Instance } = CollectionService:GetTagged(Field.TAG)
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(Vector3.new(position.X, 200, position.Z), Vector3.yAxis * -500, params)
	return if hit then hit.Position.Y else 0
end

-- `frame` put down on the ground, upright.
function Ground.stand(frame: CFrame): CFrame
	local look = (frame.LookVector * Vector3.new(1, 0, 1)).Unit
	return CFrame.lookAlong(Vector3.new(frame.X, Ground.under(frame.Position), frame.Z), look)
end

return Ground
