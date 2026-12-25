--!strict
-- What the player of this client has reached, as the server said it last (server/Progress). Only for looking at: the server
-- checks every wish again.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Mech = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Mech")
local Points = require(Mech:WaitForChild("Points"))
local Robots = require(Mech:WaitForChild("Robots"))

local Mine = {
	-- nil until the server has loaded it.
	save = nil :: Points.Save?,
	changed = Instance.new("BindableEvent"),
	-- Fires with the gain of a fight.
	gained = Instance.new("BindableEvent"),
}

(ReplicatedStorage:WaitForChild("MechProgress") :: RemoteEvent).OnClientEvent:Connect(function(save, gain)
	Mine.save = save
	Mine.changed:Fire()
	if gain then
		Mine.gained:Fire(gain)
	end
end)

-- Whether the player has enough points for the next paint of the robot they fought with last.
function Mine.canUnlock(): boolean
	local save = Mine.save
	local goal = if save and Robots.byId[save.Robot] then Points.goal(save, save.Robot) else nil
	return goal ~= nil and not goal.wins and goal.missing == 0
end

return Mine
