--!strict
-- The finished robots that the server has built (`ReplicatedStorage.MechRobots`), as soon as all of their pieces have arrived
-- here, everything that shows a robot copies it from these. And the same for the maps (`ReplicatedStorage.MechMaps`) and the stadium.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maps = require(Shared:WaitForChild("Arena"):WaitForChild("Maps"))
local Mech = Shared:WaitForChild("Mech")
local Pose = require(Mech:WaitForChild("Pose"))
local Robots = require(Mech:WaitForChild("Robots"))
local FOLDER = (require(Mech) :: any).FOLDER
local whole = require(script.Parent:WaitForChild("Arena"):WaitForChild("whole"))

local STADIUM = "Stadium"

local Models = {
	-- By id, only complete ones.
	ready = {} :: { [string]: Model },
	-- Fires with the id of the next one.
	arrived = Instance.new("BindableEvent"),
	STADIUM = STADIUM,
	-- The maps by id, and the stadium around them all. Only complete ones.
	arena = {} :: { [string]: Model },
	-- The cover of each map: taken out of its model, or it would stand in the arena itself.
	covers = {} :: { [string]: Model },
	-- Fires with the id when there is one more.
	arenaArrived = Instance.new("BindableEvent"),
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

-- The map that is shown leaves the folder and comes back (Arena/Map).
local function take(model: Instance)
	local id = model.Name
	if not (Maps.byId[id] or id == STADIUM) or Models.arena[id] then
		return
	end
	whole(model)
	if Models.arena[id] then
		return
	end
	local cover = model:FindFirstChild("Cover") :: Model?
	if cover then
		cover.Parent = nil
		Models.covers[id] = cover
	end
	Models.arena[id] = model :: Model
	Models.arenaArrived:Fire(id)
end

local function watch(parent: Instance)
	parent.ChildAdded:Connect(take)
	for _, model in parent:GetChildren() do
		task.spawn(take, model)
	end
end
task.spawn(function()
	watch(workspace:WaitForChild("Arena", math.huge))
end)
task.spawn(function()
	watch(ReplicatedStorage:WaitForChild("MechMaps", math.huge))
end)

-- Yields until this robot is there.
function Models.get(id: string): Model
	while not Models.ready[id] do
		Models.arrived.Event:Wait()
	end
	return Models.ready[id]
end

-- Yields until this map, or the stadium, is there.
function Models.place(id: string): Model
	while not Models.arena[id] do
		Models.arenaArrived.Event:Wait()
	end
	return Models.arena[id]
end

return Models
