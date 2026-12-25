--!strict
-- The finished robots that the server has built (`ReplicatedStorage.MechRobots`), as soon as all of their pieces have arrived
-- here. Everything that shows a robot copies it from these.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Mech = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Mech")
local Pose = require(Mech:WaitForChild("Pose"))
local Robots = require(Mech:WaitForChild("Robots"))
local FOLDER = (require(Mech) :: any).FOLDER

local Models = {
	-- By id, only complete ones.
	ready = {} :: { [string]: Model },
	-- Fires with the id of the next one.
	arrived = Instance.new("BindableEvent"),
}

for _, robot in Robots.list do
	task.spawn(function()
		local folder = ReplicatedStorage:WaitForChild(FOLDER, math.huge)
		local model = folder:WaitForChild(robot.id, math.huge) :: Model
		-- The pieces may come after the model. A copy must have them all.
		Pose.bind(model)
		local count
		repeat
			count = #model:GetDescendants()
			task.wait(0.3)
		until #model:GetDescendants() == count
		Models.ready[robot.id] = model
		Models.arrived:Fire(robot.id)
	end)
end

-- Yields until this robot is there.
function Models.get(id: string): Model
	while not Models.ready[id] do
		Models.arrived.Event:Wait()
	end
	return Models.ready[id]
end

return Models
