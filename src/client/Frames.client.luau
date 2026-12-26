--!strict
-- Chooses how much of the look is drawn (shared/Mech/Detail): a phone begins without what nobody can see on it, and a device that is
-- too slow in a fight gets less, step by step. It never goes back up: then it would be slow again.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Mech = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Mech")
local Detail = require(Mech:WaitForChild("Detail"))
local Helm = require(Mech:WaitForChild("Helm"))

-- A screen that is lower than this is one of a phone (in the pixels of the user interface).
local PHONE = 600
-- Slow: fewer frames than this for a second, on average over so many seconds of a fight. The first seconds don't count, everything
-- is new then, and neither do very long frames, like after a call.
local FEWEST, WATCHES, SKIPS, LONGEST = 40, 5, 6, 0.25
local MOST = 2

local camera = workspace.CurrentCamera

local function start()
	local small = math.min(camera.ViewportSize.X, camera.ViewportSize.Y) < PHONE
	if UserInputService.PreferredInput == Enum.PreferredInput.Touch and small then
		Detail.set(math.max(Detail.level, 1))
	end
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(start)
start()

local since, time, frames = 0, 0, 0
RunService.PreRender:Connect(function(dt)
	if Detail.level >= MOST then
		return
	elseif Helm.choosing or not (Helm.model or Helm.watching) then
		since, time, frames = 0, 0, 0
		return
	end
	since += dt
	if since < SKIPS or dt > LONGEST then
		return
	end
	time += dt
	frames += 1
	if time >= WATCHES then
		if frames / time < FEWEST then
			Detail.set(Detail.level + 1)
			since = 0
		end
		time, frames = 0, 0
	end
end)
