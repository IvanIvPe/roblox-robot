--!strict
-- The camera of the arena for players who don't fight: it stands beside the two mechs, goes with them, and looks over the
-- covers. It starts by itself for whoever waits in the line; the button "Watch" starts and stops it (`Helm.watch`).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Plan = require(Shared:WaitForChild("Arena"):WaitForChild("Plan"))
local Mech = Shared:WaitForChild("Mech")
local Helm = require(Mech:WaitForChild("Helm"))
local Puppet = require(Mech:WaitForChild("Puppet"))

local player = Players.LocalPlayer

local FLAT = Vector3.new(1, 0, 1)
local VIEW = 55
-- How far it stands from the middle between them: at least NEAR, more when they are far apart.
local NEAR, FAR, SPREAD = 62, 125, 0.62
-- It looks at their chests from this height, higher when it is far away: over the covers.
local CHEST, HEIGHT, RISE = 19, 24, 0.24
-- How quickly it follows them, turns beside them and changes the distance (a share for each second).
local FOLLOWS, TURNS, ZOOMS = 2.2, 0.7, 1.2
-- It never stands quite still.
local SWAY, SWAY_SPEED = math.rad(16), 0.13
-- Air between it and what is solid.
local AIR = 4

local middle, angle, far = Vector3.zero, 0, FAR
local since = 0
local before = 70

local function hold()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		player:Move(Vector3.zero)
		humanoid.Jump = false
	end
end

local function blend(rate: number, dt: number): number
	return 1 - math.exp(-rate * dt)
end

-- Where the two are: the middle between them, and the way from one to the other.
local function pair(): (Vector3?, Vector3)
	local first: Vector3?, second: Vector3?
	for model, pilot in Puppet.mechs do
		if model:GetAttribute("Side") == -1 then
			first = pilot.position
		else
			second = pilot.position
		end
	end
	if not first or not second then
		return nil, Vector3.zero
	end
	return (first + second) / 2, (second - first) * FLAT
end

local function place(center: Vector3): CFrame
	local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
	local eye = middle + out * far
	local height = HEIGHT + far * RISE
	-- Over the stands when they fight at the wall.
	local beyond = ((eye - center) * FLAT).Magnitude
	if beyond > Plan.WALL - AIR then
		height = math.max(height, Plan.free(math.max(beyond, Plan.WALL + 6)) + AIR)
	end
	return CFrame.lookAt(eye + Vector3.yAxis * height, middle + Vector3.yAxis * CHEST)
end

local function stop()
	if not Helm.watching then
		return
	end
	Helm.watching = false
	RunService:UnbindFromRenderStep("MechWatchHold")
	RunService:UnbindFromRenderStep("MechWatch")
	local camera = workspace.CurrentCamera
	camera.FieldOfView = before
	-- The choice screen has taken it over already.
	if not Helm.choosing then
		camera.CameraType = Enum.CameraType.Custom
	end
end

local function step(dt: number)
	local arena = workspace:FindFirstChild("Arena")
	if Helm.model or Helm.choosing or ReplicatedStorage:GetAttribute("MechFight") == "off" or not arena then
		stop()
		return
	end
	local at, way = pair()
	if at then
		-- Between two rounds the mechs are new: a cut, not a flight.
		local jump = since == 0 or (at - middle).Magnitude > 45
		local beside = math.atan2(way.Z, way.X) + math.pi / 2 + SWAY * math.sin(since * SWAY_SPEED * 2 * math.pi)
		-- Of the two sides the one it is on.
		local turn = (beside - angle + math.pi / 2) % math.pi - math.pi / 2
		local wide = math.clamp(NEAR + way.Magnitude * SPREAD, NEAR, FAR)
		middle = middle:Lerp(at, if jump then 1 else blend(FOLLOWS, dt))
		angle += turn * (if jump then 1 else blend(TURNS, dt))
		far += (wide - far) * (if jump then 1 else blend(ZOOMS, dt))
		since += dt
	end
	local camera = workspace.CurrentCamera
	-- A new character gives the camera back to the default scripts.
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = VIEW
	camera.CFrame = place((arena:GetAttribute("At") :: CFrame).Position)
	camera.Focus = CFrame.new(middle)
end

local function start()
	if Helm.watching or Helm.model or Helm.choosing or ReplicatedStorage:GetAttribute("MechFight") == "off" then
		return
	end
	Helm.watching = true
	since = 0
	before = workspace.CurrentCamera.FieldOfView
	RunService:BindToRenderStep("MechWatchHold", Enum.RenderPriority.Input.Value + 1, hold)
	RunService:BindToRenderStep("MechWatch", Enum.RenderPriority.Camera.Value, step)
end

Helm.watch.Event:Connect(function()
	if Helm.watching then
		stop()
	else
		start()
	end
end)
local waits = false
player:GetAttributeChangedSignal("MechPlace"):Connect(function()
	local now = player:GetAttribute("MechPlace") ~= nil
	if now and not waits then
		-- The choice screen, or the mech this player has lost with, is gone in a moment.
		local began = os.clock()
		while (Helm.choosing or Helm.model) and os.clock() - began < 3 do
			task.wait()
		end
		start()
	end
	waits = now
end)
