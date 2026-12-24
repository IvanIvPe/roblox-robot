--!strict
-- The test place: builds one mech in front of the spawn and lets any player command it.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Commands = require(Shared.Demo.Commands)
local Mech = require(Shared.Mech)
local Pilot = require(Shared.Mech.Pilot)

local IN_FRONT = 60
-- It stops this far from the player who calls it, and never walks further than FIELD from home.
local KEEP_AWAY = 26
local FIELD = 180
local COOLDOWN = 0.25
local PUBLISH = 0.5
-- Patrol: a square around home, the cannon at each corner.
local SIDE = 34
local SHOW_CANNON = 6

local function findHome(): CFrame
	local spawn = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
	local at = if spawn then spawn.CFrame * CFrame.new(0, 0, -IN_FRONT) else CFrame.new()
	local ground = workspace:Raycast(at.Position + Vector3.yAxis * 50, Vector3.yAxis * -500)
	local y = if ground then ground.Position.Y else 0
	-- Facing the players.
	local look = if spawn then -spawn.CFrame.LookVector else Vector3.zAxis
	return CFrame.lookAlong(Vector3.new(at.X, y, at.Z), (look * Vector3.new(1, 0, 1)).Unit)
end

local remote = Instance.new("RemoteEvent")
remote.Name = "MechCommand"
remote.Parent = ReplicatedStorage

local home = findHome()
local model = Mech.build(home).model
local pilot = Pilot.new(home)
local goal, cannon, patrol = home, false, false
local corner, corners =
	0, { Vector3.new(SIDE, 0, 0), Vector3.new(SIDE, 0, SIDE), Vector3.new(0, 0, SIDE), Vector3.zero }
local shown = 0

local function publish()
	model:SetAttribute("Goal", goal)
	model:SetAttribute("Cannon", cannon)
	model:SetAttribute("Patrol", patrol)
	model:SetAttribute("Open", pilot.open)
	model:SetAttribute("Root", pilot:root())
end

local actions: { [string]: (player: Player) -> () } = {}

function actions.Cannon()
	patrol = false
	cannon = not cannon
	if cannon then
		-- It opens where it stands.
		goal = pilot:root()
	end
end

function actions.Come(player)
	local character = player.Character
	local root = character and character.PrimaryPart
	if not root then
		return
	end
	local way = (root.Position - pilot.position) * Vector3.new(1, 0, 1)
	if way.Magnitude < 1 then
		return
	end
	patrol, cannon = false, false
	local place = pilot.position + way.Unit * math.max(way.Magnitude - KEEP_AWAY, 0)
	local offset = place - home.Position
	if offset.Magnitude > FIELD then
		place = home.Position + offset.Unit * FIELD
	end
	goal = CFrame.lookAlong(Vector3.new(place.X, home.Y, place.Z), way.Unit)
end

function actions.Patrol()
	patrol = not patrol
	cannon = false
	shown = 0
	if patrol then
		corner = corner % #corners + 1
		goal = home * CFrame.new(corners[corner])
	else
		goal = pilot:root()
	end
end

local lastCommand: { [Player]: number } = {}
Players.PlayerRemoving:Connect(function(player)
	lastCommand[player] = nil
end)

remote.OnServerEvent:Connect(function(player, name)
	local now = os.clock()
	if type(name) ~= "string" or now - (lastCommand[player] or 0) < COOLDOWN then
		return
	end
	for _, command in Commands do
		if command.name == name then
			lastCommand[player] = now
			actions[name](player)
			publish()
		end
	end
end)

local sincePublish = 0
RunService.Heartbeat:Connect(function(dt)
	pilot:step(math.min(dt, 0.2), goal, cannon)

	if patrol then
		local there = ((goal.Position - pilot.position) * Vector3.new(1, 0, 1)).Magnitude < 0.6 and pilot.speed < 0.1
		if there then
			shown += dt
			local show = shown > 0.8 and shown < 0.8 + SHOW_CANNON
			if show ~= cannon then
				cannon = show
				publish()
			elseif shown > 1 and not cannon and pilot.open <= 0 then
				shown = 0
				corner = corner % #corners + 1
				goal = home * CFrame.new(corners[corner])
				publish()
			end
		end
	end

	sincePublish += dt
	if sincePublish > PUBLISH then
		sincePublish = 0
		publish()
	end
end)

publish()
model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
CollectionService:AddTag(model, "SnowDigger")
model.Parent = workspace
