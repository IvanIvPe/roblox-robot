--!strict
-- The test place: builds one mech in front of the spawn and snowmen around it, and lets any player command the mech.
-- Players only send wishes; where it walks, what it can hit and what is hit is decided here.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Cockpit = require(script.Parent.Cockpit)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Commands = require(Shared.Demo.Commands)
local Mech = require(Shared.Mech)
local Pilot = require(Shared.Mech.Pilot)
local Shot = require(Shared.Mech.Shot)
local Templates = require(Shared.Mech.Templates)

local FLAT = Vector3.new(1, 0, 1)
local IN_FRONT = 60
-- It stops this far from the player who calls it, and never walks further than FIELD from home.
local KEEP_AWAY = 26
local FIELD = 180
local COOLDOWN = 0.25
local PUBLISH, PUBLISH_DRIVEN = 0.5, 0.1
-- A driver can't leave this circle around home. When nothing is heard for SILENCE seconds, the mech stops.
local DRIVE_FIELD = 220
local SILENCE = 1
-- Seconds the barrel gets to settle on the target.
local SETTLE, SETTLE_DRIVEN = 0.5, 0.15
-- Patrol: a square around home, one shot at each corner.
local SIDE = 34
-- Snowmen: where, seen from home; how near a step crushes them; when they are back.
local SNOWMEN = {
	Vector3.new(-48, 0, -92),
	Vector3.new(48, 0, -92),
	Vector3.new(-88, 0, -48),
	Vector3.new(88, 0, -48),
	Vector3.new(-84, 0, 30),
	Vector3.new(84, 0, 30),
	Vector3.new(0, 0, 105),
}
local CRUSHED = 6
local BACK_AFTER = 7

local function groundUnder(position: Vector3, ignore: { Instance }): number
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(position * FLAT + Vector3.yAxis * 200, Vector3.yAxis * -500, params)
	return if hit then hit.Position.Y else 0
end

local function findHome(): CFrame
	local spawn = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
	local at = if spawn then spawn.CFrame * CFrame.new(0, 0, -IN_FRONT) else CFrame.new()
	-- Facing the players.
	local look = if spawn then -spawn.CFrame.LookVector else Vector3.zAxis
	return CFrame.lookAlong(Vector3.new(at.X, groundUnder(at.Position, {}), at.Z), (look * FLAT).Unit)
end

local remote = Instance.new("RemoteEvent")
remote.Name = "MechCommand"
remote.Parent = ReplicatedStorage
-- What the driver holds: their time, where to walk, what to aim at. Many times a second, so a lost one does not matter.
local helmRemote = Instance.new("UnreliableRemoteEvent")
helmRemote.Name = "MechHelm"
helmRemote.Parent = ReplicatedStorage

local home = findHome()
local templates = Templates.build()
templates.Parent = ReplicatedStorage
local model = Mech.build(home).model
local announce = model:FindFirstChild("Shot") :: RemoteEvent
local pilot = Pilot.new(home)

local snowmenFolder = Instance.new("Folder")
snowmenFolder.Name = "Snowmen"
snowmenFolder.Parent = workspace
local snowmen: { Model } = {}
for i, offset in SNOWMEN do
	local snowman = (templates :: any).Snowman:Clone() :: Model
	local at = home * offset
	snowman:PivotTo(CFrame.lookAt(at, home.Position))
	for _, part in snowman:GetChildren() do
		if part:IsA("BasePart") and part.Name == "paint" then
			part.CanCollide, part.CanQuery = true, true
		end
	end
	CollectionService:AddTag(snowman, "SnowTarget")
	snowman.Parent = snowmenFolder
	snowmen[i] = snowman
end

type Fired = { at: number, target: Vector3, flight: number }

local goal, cannon, patrol = home, false, false
local target: Vector3?
-- Shoot at the target as soon as the cannon points there.
local firing = false
local shot: Fired?
local readyAt = 0
-- Something asked for while the cannon is charging; done right after the shot.
local later: (() -> ())?

local field: Pilot.Field = { center = home.Position, radius = DRIVE_FIELD }
model:SetAttribute("FieldCenter", field.center)
model:SetAttribute("FieldRadius", field.radius)
-- `lag` is how long the wishes of the driver travel.
local helm = { move = Vector3.zero, heard = 0, lag = 0 }
local cockpit: Cockpit.Cockpit

local function publish()
	model:SetAttribute("Goal", goal)
	model:SetAttribute("Cannon", cannon)
	model:SetAttribute("Patrol", patrol)
	model:SetAttribute("Target", if shot and shot.at > workspace:GetServerTimeNow() then shot.target else target)
	model:SetAttribute("Move", if cockpit.driver then helm.move else nil)
	model:SetAttribute("Stamp", if cockpit.driver then workspace:GetServerTimeNow() - helm.lag else nil)
	model:SetAttribute("Open", pilot.open)
	model:SetAttribute("Root", pilot:root())
end

local function takeAway(snowman: Model)
	snowman.Parent = nil
	task.delay(BACK_AFTER, function()
		snowman.Parent = snowmenFolder
	end)
end

local function closeCannon()
	cannon, target, firing = false, nil, false
	goal = pilot:root()
end

-- The point on the ground that the cannon can reach, or nil when the wish is nonsense.
local function targetFor(wish: unknown): Vector3?
	local point = Shot.reach(pilot.position, wish)
	if not point then
		return nil
	end
	local ignore: { Instance } = { snowmenFolder }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	return Vector3.new(point.X, groundUnder(point, ignore), point.Z)
end

local function shootAt(wish: unknown)
	local point = targetFor(wish)
	if not point then
		return
	end
	target, firing = point, true
	if not cannon then
		cannon = true
		goal = pilot:root()
	end
end

local function strike(center: Vector3)
	for _, snowman in snowmen do
		if snowman.Parent and Shot.hits(center, snowman:GetPivot().Position) then
			takeAway(snowman)
		end
	end
end

local corner, corners =
	0, { Vector3.new(SIDE, 0, 0), Vector3.new(SIDE, 0, SIDE), Vector3.new(0, 0, SIDE), Vector3.zero }
local phase = "walk"

local function nextCorner()
	phase = "walk"
	corner = corner % #corners + 1
	goal = home * CFrame.new(corners[corner])
end

local function pickSnowman(): Vector3
	local standing = {}
	for _, snowman in snowmen do
		if snowman.Parent then
			table.insert(standing, snowman:GetPivot().Position)
		end
	end
	return if #standing > 0 then standing[math.random(#standing)] else pilot:root() * Vector3.new(0, 0, -90)
end

local function doPatrol(now: number)
	if phase == "walk" then
		if ((goal.Position - pilot.position) * FLAT).Magnitude < 0.6 and pilot.speed < 0.1 then
			phase = "shoot"
			shootAt(pickSnowman())
			publish()
		end
	elseif phase == "shoot" then
		if not firing and not shot and now > readyAt + 0.6 then
			phase = "close"
			closeCannon()
			publish()
		end
	elseif pilot.open <= 0 then
		nextCorner()
		publish()
	end
end

local actions: { [string]: (player: Player, wish: unknown) -> () } = {}

function actions.Cannon()
	patrol = false
	if cannon then
		closeCannon()
	else
		cannon = true
		-- It opens where it stands.
		goal = pilot:root()
	end
end

function actions.Fire(_, wish)
	patrol = false
	shootAt(wish)
end

function actions.Come(player)
	local character = player.Character
	local root = character and character.PrimaryPart
	if not root then
		return
	end
	local way = (root.Position - pilot.position) * FLAT
	if way.Magnitude < 1 then
		return
	end
	patrol = false
	closeCannon()
	local place = pilot.position + way.Unit * math.max(way.Magnitude - KEEP_AWAY, 0)
	local offset = place - home.Position
	if offset.Magnitude > FIELD then
		place = home.Position + offset.Unit * FIELD
	end
	goal = CFrame.lookAlong(Vector3.new(place.X, home.Y, place.Z), way.Unit)
end

function actions.Patrol()
	patrol = not patrol
	closeCannon()
	if patrol then
		nextCorner()
	end
end

function actions.Leave()
	cockpit:leave()
end

local function isCharging(): boolean
	return shot ~= nil and shot.at > workspace:GetServerTimeNow()
end

cockpit = Cockpit.new(model, home, function()
	return pilot:rest()
end, function()
	-- Takes over as it is, also with the cannon out.
	patrol, target, firing, later = false, nil, false, nil
	helm.move, helm.heard, helm.lag = Vector3.zero, os.clock(), 0
	publish()
end, function()
	goal, firing = pilot:rest(), false
	local function close()
		cannon, target = false, nil
		publish()
	end
	if isCharging() then
		later = close
		publish()
	else
		close()
	end
end)

local function isNumber(value: unknown): boolean
	return type(value) == "number" and math.abs(value) < math.huge
end

helmRemote.OnServerEvent:Connect(function(player, sent, move, aim)
	local clock = os.clock()
	if player ~= cockpit.driver or clock - helm.heard < 1 / 90 then
		return
	end
	-- "Not a number" fails the comparison of the length.
	if not isNumber(sent) or typeof(move) ~= "Vector3" or not (move.Magnitude <= 1.01) then
		return
	end
	helm.heard = clock
	helm.move = move * FLAT
	helm.lag += (math.clamp(workspace:GetServerTimeNow() - sent, 0, 1) - helm.lag) * 0.2
	if cannon then
		target = targetFor(aim) or target
	end
end)

local lastCommand: { [Player]: number } = {}
Players.PlayerRemoving:Connect(function(player)
	lastCommand[player] = nil
end)

remote.OnServerEvent:Connect(function(player, name, wish)
	local clock = os.clock()
	if type(name) ~= "string" or clock - (lastCommand[player] or 0) < COOLDOWN then
		return
	end
	for _, command in Commands do
		if command.name == name then
			local driver = cockpit.driver
			if driver and driver ~= player or command.seat == (if driver then "outside" else "inside") then
				return
			end
			lastCommand[player] = clock
			local function act()
				-- It may have waited for the shot, and the driver is gone.
				if cockpit.driver == driver then
					actions[name](player, wish)
					publish()
				end
			end
			if isCharging() then
				later = act
			else
				act()
			end
		end
	end
end)

local function doShot(now: number)
	if not shot then
		local settle = if cockpit.driver then SETTLE_DRIVEN else SETTLE
		if firing and target and now >= readyAt and pilot.aimed > settle then
			firing = false
			local at = now + Shot.CHARGE + 0.1
			local flight = Shot.flight(pilot:root(), target)
			shot = { at = at, target = target, flight = flight }
			readyAt = at + Shot.COOLDOWN
			announce:FireAllClients(at, target, flight)
		end
		return
	end
	if now >= shot.at then
		if target == shot.target and not cockpit.driver then
			target = nil
			publish()
		end
		if later then
			local act = later
			later = nil
			act()
		end
	end
	if now >= shot.at + shot.flight then
		strike(shot.target)
		shot = nil
	end
end

local sincePublish = 0
RunService.Heartbeat:Connect(function(dt)
	local now = workspace:GetServerTimeNow()
	local aim = if shot and shot.at > now then shot.target else target
	if cockpit.driver then
		if os.clock() - helm.heard > SILENCE then
			helm.move = Vector3.zero
		end
		pilot:drive(math.min(dt, 0.2), helm.move, cannon, aim, field)
	else
		pilot:step(math.min(dt, 0.2), goal, cannon, aim)
	end
	doShot(now)
	if patrol then
		doPatrol(now)
	end
	for _, snowman in snowmen do
		if snowman.Parent and ((snowman:GetPivot().Position - pilot.position) * FLAT).Magnitude < CRUSHED then
			takeAway(snowman)
		end
	end

	sincePublish += dt
	if sincePublish > (if cockpit.driver then PUBLISH_DRIVEN else PUBLISH) then
		sincePublish = 0
		cockpit:move(pilot:root())
		publish()
	end
end)

publish()
model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
CollectionService:AddTag(model, "SnowDigger")
model.Parent = workspace
