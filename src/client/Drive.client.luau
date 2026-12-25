--!strict
-- Driving on this client: camera behind the mech or inside its head (`Helm.cockpit`, see Cabin), crosshair, and the wishes
-- of the driver sent to the server.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Mech = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Mech")
local Fight = require(Mech:WaitForChild("Fight"))
local Cabins = require(Mech:WaitForChild("Cabins"))
local Helm = require(Mech:WaitForChild("Helm"))
local Puppet = require(Mech:WaitForChild("Puppet"))
local Robots = require(Mech:WaitForChild("Robots"))
local TAG = (require(Mech) :: any).TAG
local Mine = require(script.Parent:WaitForChild("Mine"))
local remote = ReplicatedStorage:WaitForChild("MechHelm") :: UnreliableRemoteEvent
local viewRemote = ReplicatedStorage:WaitForChild("MechView") :: RemoteEvent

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
-- Inside the head: the eyes are this far over the neck and in front of it (before the size of the robot).
local EYES_UP, EYES_FRONT, INSIDE_ZOOM, INSIDE_LOOK = 2.1, 4, 0.5, -3
-- How much of the nodding of the head the camera takes over, or the picture would shake with every step, and how quickly it
-- gets used to a new place of the head. When the mech falls the camera falls with it.
local NODS, SETTLES, FALLS = 0.3, 2.5, 9
-- The eyes stay this far from the middle of another mech (times its size), or they would end up inside its body.
local APART = 14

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
local OUTSIDE_VIEW = camera.FieldOfView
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

-- The neck and where it usually is, seen from the ground under the mech.
local head: BasePart?, neck: Motor6D? = nil, nil
local usual: Vector3?
-- Whether the player has chosen a view here, or the saved one was taken over.
local chosen = false

local function eyes(dt: number): Vector3
	local up = Vector3.yAxis * EYES_UP * size
	if not head or not neck then
		return Helm.root.Position + Vector3.yAxis * 30 * size + up
	end
	local at = Helm.root:PointToObjectSpace((head.CFrame * neck.C1).Position)
	local falls = Helm.model ~= nil and Helm.model:GetAttribute("Down") == true
	local old = usual or at
	if falls then
		-- Only down: the head tips over, into whoever stands there.
		at = Vector3.new(old.X, at.Y, old.Z)
	end
	local new = old:Lerp(at, 1 - math.exp(-(if falls then FALLS else SETTLES) * dt))
	usual = new
	local _, yaw = camera.CFrame:ToOrientation()
	local front = CFrame.fromOrientation(0, yaw, 0).LookVector * EYES_FRONT * size
	local eye = Helm.root * new:Lerp(at, NODS) + up + front
	for model, pilot in Puppet.mechs do
		if model ~= Helm.model then
			local away = (eye - pilot.position) * Vector3.new(1, 0, 1)
			local least = APART * pilot.robot.scale
			if away.Magnitude < least and away.Magnitude > 0.1 then
				eye += away.Unit * (least - away.Magnitude)
			end
		end
	end
	return eye
end

-- The camera for the view that is chosen now.
local function change(up: number, turned: CFrame)
	usual = nil
	look(turned, up)
	if Helm.cockpit then
		zoom(INSIDE_ZOOM, INSIDE_ZOOM)
		return
	end
	camera.FieldOfView = OUTSIDE_VIEW
	local model = Helm.model
	zoom(ZOOM, ZOOM)
	task.delay(0.6, function()
		if Helm.model == model and not Helm.cockpit then
			zoom(NEAREST_ZOOM, FARTHEST_ZOOM)
		end
	end)
end

-- Before the camera moves.
local function steer(dt: number)
	local humanoid = humanoidOf()
	-- Keys, thumbstick or gamepad, already turned the way the camera looks.
	Helm.move = if humanoid and not Helm.held() then humanoid.MoveDirection * Vector3.new(1, 0, 1) else Vector3.zero
	focus.CFrame = CFrame.new(
		if Helm.cockpit
			then eyes(dt)
			else Helm.root.Position + (Vector3.yAxis * UP + camera.CFrame.RightVector * RIGHT) * size
	)
	if camera.CameraSubject ~= focus then
		camera.CameraSubject = focus
	end
end

-- After the camera has moved.
local function aim(dt: number)
	UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
	if Helm.cockpit and not Helm.choosing then
		camera.FieldOfView = Cabins.VIEW
	end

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
	head, neck, usual = nil, nil, nil
	camera.FieldOfView = OUTSIDE_VIEW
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
	head = model:FindFirstChild("Head") :: BasePart?
	neck = if head then head:FindFirstChild("Joint") :: Motor6D? else nil
	change(if Helm.cockpit then INSIDE_LOOK else DRIVE_LOOK, Helm.root)
	local humanoid = humanoidOf()
	if humanoid then
		-- The jump key would still make the sound of a jump.
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	end
	gui.Enabled = true
	RunService:BindToRenderStep("MechSteer", Enum.RenderPriority.Input.Value + 1, steer)
	RunService:BindToRenderStep("MechAim", Enum.RenderPriority.Camera.Value + 5, aim)
end

Helm.view.Event:Connect(function()
	if not Helm.model then
		return
	end
	Helm.cockpit = not Helm.cockpit
	chosen = true
	viewRemote:FireServer(Helm.cockpit)
	change(if Helm.cockpit then INSIDE_LOOK else DRIVE_LOOK, camera.CFrame)
end)
-- The view of the last time.
local function remember()
	local save = Mine.save
	if save and not chosen and not Helm.model then
		chosen = true
		Helm.cockpit = save.Cockpit
	end
end
Mine.changed.Event:Connect(remember)
remember()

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
