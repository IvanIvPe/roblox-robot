--!strict
-- Driving on this client: camera behind the mech or inside its head (`Helm.cockpit`, see Cabin), crosshair, and the wishes
-- of the driver sent to the server. On a phone the camera goes with the enemy by itself (`chase`): one thumb walks, and the other
-- one can't turn and fight at the same time.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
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
local commandRemote = ReplicatedStorage:WaitForChild("MechCommand") :: RemoteEvent

local player = Players.LocalPlayer
local ICE, ORANGE = Color3.fromRGB(150, 230, 255), Color3.fromRGB(255, 150, 60)
local RED, EMPTY = Color3.fromRGB(255, 60, 50), Color3.fromRGB(110, 122, 150)

local FLAT = Vector3.new(1, 0, 1)
local SEND_EVERY = 1 / 20
local FARTHEST = 1000
-- The point the camera turns around: over the head and past the right shoulder, so that the mech does not hide the target.
local UP, RIGHT = 35, 9
local ZOOM, NEAREST_ZOOM, FARTHEST_ZOOM = 46, 30, 75
-- Behind the mech the camera never comes lower than this over the ground.
local LOWEST = 3
-- Back on foot.
local WALK_ZOOM = 14
-- Degrees up: behind the mech, and in front of it after getting out.
local DRIVE_LOOK, OUT_LOOK = -14, 12
-- Inside the head: the eyes are this far over the neck and in front of it (before the size of the robot).
local EYES_UP, EYES_FRONT, INSIDE_ZOOM, INSIDE_LOOK = 2.1, 4, 0.5, -3
-- How much of the nodding of the head the camera takes over, or the picture would shake with every step, and how quickly it
-- gets used to a new place of the head. When the mech falls the camera falls with it.
local NODS, SETTLES, FALLS = 0.3, 2.5, 9
-- A boost pressed a little too early still counts for so many seconds. While it lasts, the camera sees this much wider.
local EARLY, WIDER = 0.25, 9
-- The dots under the crosshair, one for each boost: size, distance to each other and from the middle.
local PIP, PIP_STEP, PIP_DOWN = 7, 12, 30
-- With touch: radians for a pixel that a finger moves on a button (the camera of Roblox takes the same for the free screen).
local DRAG = Vector2.new(1, 0.66) * math.rad(0.8)
local STEEPEST = math.rad(75)
-- The camera follows an enemy that is at most so far beside the crosshair, or anywhere while punch and shot are held. It leaves this
-- much of a gap, goes a share of the way for each second, and never turns faster than that (FAST while they are held).
local BESIDE, GAP, FOLLOWS = math.rad(60), math.rad(1.2), 4.5
local TURNS, FAST = math.rad(120), math.rad(190)
-- What it looks at: so high on the enemy (times its size), but never steeper down than that, close to one; inside the head it is
-- nearer to it.
local CHEST, LOWEST_LOOK, LOWEST_INSIDE = 19, math.rad(-24), math.rad(-11)
-- After a finger has turned the camera it is left alone for so long, then it begins gently.
local ALONE, GENTLY = 0.35, 0.6
-- Whoever walks nearly at an enemy with the thumb, and is not farther from its body than this, walks straight at it: the camera looks
-- past the shoulder, so "up" is a little beside it, and the mech would slip past. Fully up to the first angle, not at all from the second.
local CLOSE, STRAIGHT, FREE = 22, math.rad(32), math.rad(60)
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
local pips: { Frame } = {}
for i = 1, 3 do
	pips[i] = dot(PIP, true)
end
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

-- When a boost was asked for.
local askedAt = -math.huge
Helm.boost.Event:Connect(function()
	askedAt = os.clock()
end)

-- Where the camera looked when `steer` was done with it, and when a finger turned it last.
local left: CFrame?
local turnedAt = 0

local function between(angle: number): number
	return (angle + math.pi) % (2 * math.pi) - math.pi
end

-- How far the camera has to turn (up, and to the left) to look at the enemy nearest to the crosshair, or nil.
local function toEnemy(): (number?, number)
	local own = Helm.model
	local up, yaw = camera.CFrame:ToOrientation()
	local nearest = if Helm.attack then math.pi * 2 else BESIDE
	local bestUp: number?, bestYaw = nil, 0
	local lowest = if Helm.cockpit then LOWEST_INSIDE else LOWEST_LOOK
	for model, pilot in Puppet.mechs do
		if own and model ~= own and not model:GetAttribute("Down") and Puppet.hostile(own, model) then
			-- From the point it turns around, which its look always goes through. From where it stands it would be content with
			-- an enemy between itself and the own mech.
			local way = pilot.position + Vector3.yAxis * CHEST * pilot.robot.scale - focus.Position
			local side = between(math.atan2(-way.X, -way.Z) - yaw)
			-- The one it follows already is left only for one that is clearly nearer.
			local far = math.abs(side) * (if model == Helm.target then 0.7 else 1)
			if far < nearest then
				nearest = far
				bestUp, bestYaw = math.max(math.atan2(way.Y, (way * FLAT).Magnitude), lowest) - up, side
			end
		end
	end
	return bestUp, bestYaw
end

-- With touch: fingers on the buttons turn the camera, and it follows the enemy.
local function chase(dt: number)
	local now = os.clock()
	local drag = Helm.drag
	Helm.drag = Vector2.zero
	local up, yaw = camera.CFrame:ToOrientation()
	if drag.Magnitude > 0 then
		turnedAt = now
		up, yaw = up - drag.Y * DRAG.Y, yaw - drag.X * DRAG.X
	elseif now - turnedAt > ALONE and Helm.model and not Helm.model:GetAttribute("Down") then
		local moreUp, moreYaw = toEnemy()
		if moreUp then
			local soft = math.min((now - turnedAt - ALONE) / GENTLY, 1)
			local share = (1 - math.exp(-FOLLOWS * dt)) * soft
			local most = (if Helm.attack then FAST else TURNS) * dt
			local function part(angle: number): number
				local rest = math.max(math.abs(angle) - GAP, 0) * share
				return math.sign(angle) * math.min(rest, most)
			end
			up, yaw = up + part(moreUp) * 0.6, yaw + part(moreYaw)
		end
	end
	up = math.clamp(up, -STEEPEST, STEEPEST)
	camera.CFrame = CFrame.new(camera.CFrame.Position) * CFrame.fromOrientation(up, yaw, 0)
	left = camera.CFrame
end

-- With touch: `move`, turned towards an enemy that is close and nearly in the way.
local function straight(move: Vector3): Vector3
	local own = Helm.model
	if not own or move.Magnitude < 0.05 then
		return move
	end
	local robot = Robots.of(own)
	local best, least = nil, FREE
	for model, pilot in Puppet.mechs do
		if model ~= own and not model:GetAttribute("Down") and Puppet.hostile(own, model) then
			local way = (pilot.position - Helm.root.Position) * FLAT
			if way.Magnitude > 0.1 and way.Magnitude < Fight.apart(robot, pilot.robot) + CLOSE then
				local angle = way:Angle(move)
				if angle < least then
					best, least = way.Unit, angle
				end
			end
		end
	end
	if not best then
		return move
	end
	local share = math.clamp((FREE - least) / (FREE - STRAIGHT), 0, 1)
	return move.Unit:Lerp(best, share).Unit * move.Magnitude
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
			local away = (eye - pilot.position) * FLAT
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

local function touching(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

-- Before the camera moves.
local function steer(dt: number)
	local humanoid = humanoidOf()
	-- Keys, thumbstick or gamepad, already turned the way the camera looks.
	Helm.move = if humanoid and not Helm.held() then humanoid.MoveDirection * FLAT else Vector3.zero
	if touching() then
		Helm.move = straight(Helm.move)
	end
	if Helm.mayBoost and os.clock() - askedAt < EARLY then
		askedAt, Helm.mayBoost = -math.huge, false
		-- Without a direction it goes back from what the driver looks at, wherever the mech looks.
		local way = Fight.boostWay(Helm.move, CFrame.lookAlong(Vector3.zero, camera.CFrame.LookVector * FLAT))
		Helm.way = way
		commandRemote:FireServer("Boost", way)
	end
	focus.CFrame = CFrame.new(
		if Helm.cockpit
			then eyes(dt)
			else Helm.root.Position + (Vector3.yAxis * UP + camera.CFrame.RightVector * RIGHT) * size
	)
	if camera.CameraSubject ~= focus then
		camera.CameraSubject = focus
	end
	if touching() then
		chase(dt)
	end
end

-- After the camera has moved.
local function aim(dt: number)
	local touch = touching()
	UserInputService.MouseBehavior = if touch then Enum.MouseBehavior.Default else Enum.MouseBehavior.LockCenter
	if touch and left and camera.CFrame.LookVector:Dot(left.LookVector) < 0.999999 then
		-- Not by us: a finger on the free part of the screen.
		turnedAt = os.clock()
	end
	if not Helm.choosing then
		local wider = if GuiService.ReducedMotionEnabled then 0 else WIDER * Helm.rush ^ 2
		camera.FieldOfView = (if Helm.cockpit then Cabins.VIEW else OUTSIDE_VIEW) + wider
	end

	-- Roblox's camera looks through walls that nobody sees, and the solid floor is one: who looked up steeply was under it.
	-- It slides along its own way towards the mech, so the crosshair stays where it is.
	local low = Helm.root.Position.Y + LOWEST - camera.CFrame.Position.Y
	local rise = focus.Position.Y - camera.CFrame.Position.Y
	if not Helm.cockpit and not Helm.choosing and low > 0 and rise > low then
		camera.CFrame += (focus.Position - camera.CFrame.Position) * (low / rise)
	end

	local params = RaycastParams.new()
	params.FilterDescendantsInstances = Helm.people()
	local way = camera.CFrame.LookVector
	-- From where the mech is, not from the camera: with its back at the wall the camera is behind that wall, and a mech
	-- that aims at it turns around.
	local from = camera.CFrame.Position
	from += way * math.max((focus.Position - from):Dot(way), 0)
	local hit = workspace:Raycast(from, way * FARTHEST, params)
	Helm.aim = if hit then hit.Position else from + way * FARTHEST
	-- On the body of another mech: the ground it stands on, not the ground far behind it.
	local nearest = if hit then hit.Distance else FARTHEST
	local onEnemy = false
	for model, pilot in Puppet.mechs do
		local own = Helm.model
		local distance = if own and Puppet.hostile(own, model)
			then Fight.along(pilot.robot, from, way, pilot.position)
			else nil
		if distance and distance < nearest then
			nearest, onEnemy = distance, true
			Helm.aim, Helm.target = pilot.position, model
		end
	end

	ringLine.Color = if onEnemy then RED elseif Helm.ready then ORANGE else ICE
	center.BackgroundColor3 = ringLine.Color
	local wide = if Helm.ready then 26 else 34
	ring.Size = ring.Size:Lerp(UDim2.fromOffset(wide, wide), 1 - math.exp(-14 * dt))

	local count = if Helm.model then Robots.of(Helm.model).boost.count else 0
	for i, pip in pips do
		local loaded = math.clamp(Helm.boosts - i + 1, 0, 1)
		pip.Visible = i <= count
		pip.Position = UDim2.new(0.5, (i - (count + 1) / 2) * PIP_STEP, 0.5, PIP_DOWN)
		pip.BackgroundColor3 = if loaded > 0.999 then ICE else EMPTY
		-- The one that loads grows.
		local across = PIP * (if loaded > 0.999 then 1 else 0.45 + 0.4 * loaded)
		pip.Size = UDim2.fromOffset(across, across)
	end

	sinceSent += dt
	-- A shield must not wait for its turn.
	if sinceSent >= SEND_EVERY or Helm.guard ~= sentGuard then
		sinceSent, sentGuard = 0, Helm.guard
		remote:FireServer(workspace:GetServerTimeNow(), Helm.move, Helm.aim, Helm.guard)
	end
end

local function stop()
	Helm.model = nil
	-- Back at the mech.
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
	Helm.target, Helm.drag, left = nil, Vector2.zero, nil
	Helm.way, Helm.mayBoost, Helm.rush = nil, false, 0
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
