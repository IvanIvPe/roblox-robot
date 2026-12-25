--!strict
-- Driving on this client: camera behind the mech, crosshair, and the wishes of the driver sent to the server.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Mech = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Mech")
local Fight = require(Mech:WaitForChild("Fight"))
local Helm = require(Mech:WaitForChild("Helm"))
local Puppet = require(Mech:WaitForChild("Puppet"))
local Robots = require(Mech:WaitForChild("Robots"))
local TAG = (require(Mech) :: any).TAG
local remote = ReplicatedStorage:WaitForChild("MechHelm") :: UnreliableRemoteEvent

local player = Players.LocalPlayer
local ICE, ORANGE = Color3.fromRGB(150, 230, 255), Color3.fromRGB(255, 150, 60)
local RED = Color3.fromRGB(255, 60, 50)

local SEND_EVERY = 1 / 20
local FARTHEST = 1000
-- The point the camera turns around: over the head and past the right shoulder, so that the mech does not hide the target.
local UP, RIGHT = 35, 9
local ZOOM, NEAREST_ZOOM, FARTHEST_ZOOM = 46, 30, 75
-- Back on foot.
local WALK_ZOOM = 14
-- Degrees up: behind the mech, and in front of it after getting out.
local DRIVE_LOOK, OUT_LOOK = -14, 12

local focus = Instance.new("Part")
focus.Name = "HelmFocus"
focus.Anchored = true
focus.CanCollide, focus.CanTouch, focus.CanQuery = false, false, false
focus.Transparency = 1
focus.Size = Vector3.one

local gui = Instance.new("ScreenGui")
gui.Name = "Crosshair"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Enabled = false
local function dot(size: number, filled: boolean): (Frame, UIStroke)
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.one / 2
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromOffset(size, size)
	frame.BackgroundTransparency = if filled then 0 else 1
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = frame
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = if filled then 1 else 2.5
	stroke.Color = if filled then Color3.fromRGB(15, 22, 45) else ICE
	stroke.Parent = frame
	frame.Parent = gui
	return frame, stroke
end
local ring, ringLine = dot(34, false)
local center = dot(6, true)
gui.Parent = player:WaitForChild("PlayerGui")

local camera = workspace.CurrentCamera
-- Read once: right after getting out the zoom is still held.
local walkZoom = { player.CameraMinZoomDistance, player.CameraMaxZoomDistance }

local function zoom(low: number, high: number)
	-- In this order the lowest is never above the highest.
	player.CameraMinZoomDistance = 0.5
	player.CameraMaxZoomDistance = high
	player.CameraMinZoomDistance = low
end

local function humanoidOf(): Humanoid?
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

-- The camera scripts go on from where the camera looks now.
local function look(frame: CFrame, up: number)
	local _, yaw = frame:ToOrientation()
	camera.CFrame = CFrame.new(camera.CFrame.Position) * CFrame.fromOrientation(math.rad(up), yaw, 0)
end

local sinceSent = 0
local sentGuard = false
-- Of the robot it drives.
local size = 1

-- Before the camera moves.
local function steer()
	local humanoid = humanoidOf()
	-- Keys, thumbstick or gamepad, already turned the way the camera looks.
	Helm.move = if humanoid and not Helm.held() then humanoid.MoveDirection * Vector3.new(1, 0, 1) else Vector3.zero
	focus.CFrame = CFrame.new(Helm.root.Position + (Vector3.yAxis * UP + camera.CFrame.RightVector * RIGHT) * size)
	if camera.CameraSubject ~= focus then
		camera.CameraSubject = focus
	end
end

-- After the camera has moved.
local function aim(dt: number)
	UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter

	local params = RaycastParams.new()
	params.FilterDescendantsInstances = Helm.people()
	local from, way = camera.CFrame.Position, camera.CFrame.LookVector
	local hit = workspace:Raycast(from, way * FARTHEST, params)
	Helm.aim = if hit then hit.Position else from + way * FARTHEST
	-- On the body of another mech: the ground it stands on, not the ground far behind it.
	local nearest = if hit then hit.Distance else FARTHEST
	local onEnemy = false
	for model, pilot in Puppet.mechs do
		local distance = if model ~= Helm.model then Fight.along(pilot.robot, from, way, pilot.position) else nil
		if distance and distance < nearest then
			nearest, onEnemy = distance, true
			Helm.aim = pilot.position
		end
	end

	ringLine.Color = if onEnemy then RED elseif Helm.ready then ORANGE else ICE
	center.BackgroundColor3 = ringLine.Color
	local wide = if Helm.ready then 26 else 34
	ring.Size = ring.Size:Lerp(UDim2.fromOffset(wide, wide), 1 - math.exp(-14 * dt))

	sinceSent += dt
	-- A shield must not wait for its turn.
	if sinceSent >= SEND_EVERY or Helm.guard ~= sentGuard then
		sinceSent, sentGuard = 0, Helm.guard
		remote:FireServer(workspace:GetServerTimeNow(), Helm.move, Helm.aim, Helm.guard)
	end
end

local function stop()
	Helm.model = nil
	-- At the mech: its prompt only shows while it is on the screen.
	look(Helm.root * CFrame.Angles(0, math.pi, 0), OUT_LOOK)
	RunService:UnbindFromRenderStep("MechSteer")
	RunService:UnbindFromRenderStep("MechAim")
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	gui.Enabled = false
	focus.Parent = nil
	local humanoid = humanoidOf()
	if humanoid then
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
		camera.CameraSubject = humanoid
	end
	zoom(WALK_ZOOM, WALK_ZOOM)
	task.delay(0.3, function()
		if not Helm.model then
			zoom(walkZoom[1], walkZoom[2])
		end
	end)
end

local function start(model: Model)
	-- Every round between players has new mechs.
	if Helm.model then
		stop()
	end
	Helm.model = model
	Helm.move, Helm.aim, Helm.ready, Helm.guard = Vector3.zero, nil, false, false
	Helm.root = model:GetAttribute("Root") :: CFrame
	size = Robots.of(model).scale
	focus.Parent = workspace
	look(Helm.root, DRIVE_LOOK)
	zoom(ZOOM, ZOOM)
	task.delay(0.6, function()
		if Helm.model == model then
			zoom(NEAREST_ZOOM, FARTHEST_ZOOM)
		end
	end)
	local humanoid = humanoidOf()
	if humanoid then
		-- The jump key would still make the sound of a jump.
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	end
	gui.Enabled = true
	RunService:BindToRenderStep("MechSteer", Enum.RenderPriority.Input.Value + 1, steer)
	RunService:BindToRenderStep("MechAim", Enum.RenderPriority.Camera.Value + 5, aim)
end

local function follow(model: Instance)
	local function refresh()
		local mine = model:GetAttribute("Driver") == player.UserId
		if mine and Helm.model ~= model then
			start(model :: Model)
		elseif not mine and Helm.model == model then
			stop()
		end
	end
	model:GetAttributeChangedSignal("Driver"):Connect(refresh)
	refresh()
end

CollectionService:GetInstanceAddedSignal(TAG):Connect(follow)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(model)
	if Helm.model == model then
		stop()
	end
end)
for _, model in CollectionService:GetTagged(TAG) do
	follow(model)
end
