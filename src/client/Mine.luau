--!strict
-- What the player of this client has reached, as the server said it last (server/Progress). Only for looking at: the server
-- checks every wish again.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Points = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Mech"):WaitForChild("Points"))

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

return Mine
