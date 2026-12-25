--!strict
-- The arena of the test place: two mechs that face each other and snowmen around them. A player can drive the blue one, or
-- let both fight by themselves. Players only send wishes; what they do is decided here and in Fighter.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Brain = require(script.Parent.Brain)
local Cockpit = require(script.Parent.Cockpit)
local Fighter = require(script.Parent.Fighter)
local Ground = require(script.Parent.Ground)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Commands = require(Shared.Demo.Commands)
local Fight = require(Shared.Mech.Fight)
local Mech = require(Shared.Mech)
local Shot = require(Shared.Mech.Shot)
local Templates = require(Shared.Mech.Templates)

local FLAT = Vector3.new(1, 0, 1)
-- Seen from the spawn: the two mechs, looking at each other, and the snowmen.
local FROST, MAGMA = Vector3.new(-34, 0, -62), Vector3.new(88, 0, -98)
local SNOWMEN = {
	Vector3.new(-96, 0, -30),
	Vector3.new(-100, 0, -118),
	Vector3.new(-36, 0, -160),
	Vector3.new(38, 0, -172),
	Vector3.new(140, 0, -160),
	Vector3.new(146, 0, -48),
	Vector3.new(62, 0, -14),
}
local CRUSHED = 6
local BACK_AFTER = 7
-- It stops this far from the player who calls it, and never walks further than this from home.
local KEEP_AWAY, CALLED_FIELD = 26, 180
local COOLDOWN = 0.2
-- A mech with a driver can't leave this circle. When nothing is heard for SILENCE seconds, it stops.
local FIELD = 200
local SILENCE = 1
-- Seconds before the computer attacks: at the start, and after both got up again.
local START_PAUSE, ROUND_PAUSE = 2.2, Fight.RISE + 1.6

local remote = Instance.new("RemoteEvent")
remote.Name = "MechCommand"
remote.Parent = ReplicatedStorage
-- What the driver holds: their time, where to walk, what to aim at, the shield. Many times a second, so a lost one does
-- not matter.
local helmRemote = Instance.new("UnreliableRemoteEvent")
helmRemote.Name = "MechHelm"
helmRemote.Parent = ReplicatedStorage

local spawnPlace = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
local entrance = Ground.stand(if spawnPlace then spawnPlace.CFrame else CFrame.new(0, 0, 60))

local templates = Templates.build()
templates.Parent = ReplicatedStorage

local corners = { entrance * FROST, entrance * MAGMA }
local field = { center = (corners[1] + corners[2]) / 2, radius = FIELD }

local function build(theme: string, at: Vector3, look: Vector3): (Fighter.Fighter, CFrame)
	local home = Ground.stand(CFrame.lookAt(at, look))
	return Fighter.new(Mech.build(home, theme).model, home, field), home
end

local frost, home = build("Frost", corners[1], corners[2])
local magma, magmaHome = build("Magma", corners[2], corners[1])
local fighters = { frost, magma }
local brains = { [frost] = Brain.new(frost, magma), [magma] = Brain.new(magma, frost) }

local snowmenFolder = Instance.new("Folder")
snowmenFolder.Name = "Snowmen"
snowmenFolder.Parent = workspace
local snowmen: { Model } = {}
for i, offset in SNOWMEN do
	local snowman = (templates :: any).Snowman:Clone() :: Model
	snowman:PivotTo(Ground.stand(CFrame.lookAt(entrance * offset, field.center)))
	for _, part in snowman:GetChildren() do
		if part:IsA("BasePart") and part.Name == "paint" then
			part.CanCollide, part.CanQuery = true, true
		end
	end
	CollectionService:AddTag(snowman, "SnowTarget")
	snowman.Parent = snowmenFolder
	snowmen[i] = snowman
end

local cockpit: Cockpit.Cockpit
-- Both are driven by the computer.
local duel = false
local fighting = false
-- When the round is over: the time both start again.
local againAt: number?

local function takeAway(snowman: Model)
	snowman.Parent = nil
	task.delay(BACK_AFTER, function()
		snowman.Parent = snowmenFolder
	end)
end

local function otherOf(fighter: Fighter.Fighter): Fighter.Fighter
	return if fighter == frost then magma else frost
end

for _, fighter in fighters do
	function fighter.onShot(_, center: Vector3)
		for _, snowman in snowmen do
			if snowman.Parent and Shot.hits(center, snowman:GetPivot().Position) then
				takeAway(snowman)
			end
		end
		local foe = otherOf(fighter)
		local damage = Fight.shotDamage(center, foe.pilot.position)
		if damage > 0 then
			-- Felt from where it was shot, so that a shield in front helps.
			foe:hurt(damage, fighter.pilot.position, fighting)
		end
	end

	function fighter.onPunch()
		local foe = otherOf(fighter)
		if Fight.reaches(fighter.pilot:root(), foe.pilot.position) then
			foe:hurt(Fight.PUNCH_DAMAGE, fighter.pilot.position, fighting)
		end
	end

	function fighter.onDown()
		local winner = otherOf(fighter)
		winner.wins += 1
		againAt = os.clock() + Fight.DOWN
		winner:after(function()
			winner:rest()
			winner.cheer = not winner.down
			winner:publish()
		end)
		ReplicatedStorage:SetAttribute("MechFight", "over")
	end
end

local function pauseBrains(seconds: number)
	for _, brain in brains do
		brain:pause(seconds)
	end
end

local function startAgain()
	againAt = nil
	for _, fighter in fighters do
		fighter:revive()
	end
	pauseBrains(ROUND_PAUSE)
	ReplicatedStorage:SetAttribute("MechFight", if fighting then "on" else "off")
end

-- The fight runs while somebody drives the blue mech, or while both fight by themselves.
local function refreshFight()
	local driver = cockpit.driver
	local on = driver ~= nil or duel
	frost.driven = on
	magma.driven = on
	frost.model:SetAttribute("Duel", duel)
	if on == fighting then
		return
	end
	fighting = on
	if on then
		for _, fighter in fighters do
			fighter.wins = 0
		end
		if not againAt then
			startAgain()
		end
		pauseBrains(START_PAUSE)
	else
		magma:after(function()
			magma:rest()
			magma.goal = magmaHome
		end)
		if not againAt then
			startAgain()
		end
	end
end

local actions: { [string]: (player: Player, wish: unknown) -> () } = {}

function actions.Cannon()
	frost:setCannon(not frost.cannon)
end

function actions.Fire(_, wish)
	if frost:aimAt(wish) then
		frost:fire()
	end
end

-- With the weapon that is out.
function actions.Attack(_, wish)
	if frost.cannon then
		actions.Fire(_, wish)
	else
		frost:aimAt(wish)
		frost:hit()
	end
end

function actions.Come(player)
	local character = player.Character
	local root = character and character.PrimaryPart
	if not root or frost.down then
		return
	end
	local way = (root.Position - frost.pilot.position) * FLAT
	if way.Magnitude < 1 then
		return
	end
	frost:rest()
	local place = frost.pilot.position + way.Unit * math.max(way.Magnitude - KEEP_AWAY, 0)
	local offset = (place - home.Position) * FLAT
	if offset.Magnitude > CALLED_FIELD then
		place = home.Position + offset.Unit * CALLED_FIELD
	end
	frost.goal = CFrame.lookAlong(Vector3.new(place.X, home.Y, place.Z), way.Unit)
end

function actions.Duel()
	duel = not duel
	if not duel then
		frost.goal = frost.pilot:rest()
		frost:rest()
	end
	refreshFight()
end

function actions.Leave()
	cockpit:leave()
end

local heard = 0
cockpit = Cockpit.new(frost.model, home, function()
	return frost.pilot:rest()
end, function()
	-- Takes over as it is, also with the cannon out.
	duel = false
	frost.move, frost.lag, frost.later = Vector3.zero, 0, nil
	frost.firing, frost.wantsGuard, frost.punchLater = false, false, false
	heard = os.clock()
	refreshFight()
	frost:publish()
end, function()
	frost.goal = frost.pilot:rest()
	frost.move, frost.wantsGuard, frost.firing, frost.punchLater = Vector3.zero, false, false, false
	frost:after(function()
		frost:rest()
		frost:publish()
	end)
	refreshFight()
	frost:publish()
end)

local function isNumber(value: unknown): boolean
	return type(value) == "number" and math.abs(value) < math.huge
end

helmRemote.OnServerEvent:Connect(function(player, sent, move, aim, guard)
	local clock = os.clock()
	if player ~= cockpit.driver or clock - heard < 1 / 90 then
		return
	end
	-- "Not a number" fails the comparison of the length.
	if not isNumber(sent) or typeof(move) ~= "Vector3" or not (move.Magnitude <= 1.01) then
		return
	end
	heard = clock
	frost.move = move * FLAT
	frost.lag += (math.clamp(workspace:GetServerTimeNow() - sent, 0, 1) - frost.lag) * 0.2
	frost.wantsGuard = guard == true
	frost:aimAt(aim)
end)

local lastCommand: { [Player]: number } = {}
Players.PlayerRemoving:Connect(function(player)
	lastCommand[player] = nil
end)

remote.OnServerEvent:Connect(function(player, name, wish)
	local clock = os.clock()
	-- Some buttons have no action here: what is held comes through the helm.
	local act = if type(name) == "string" then actions[name] else nil
	if not act or clock - (lastCommand[player] or 0) < COOLDOWN then
		return
	end
	for _, command in Commands do
		if command.name == name and command.seat ~= nil then
			local driver = cockpit.driver
			-- Another player drives it, the command is for the other side of the door, or the computer has it.
			local wrongSide = driver and command.seat == "outside" or not driver and command.seat == "inside"
			if driver and driver ~= player or wrongSide or duel and name ~= "Duel" then
				return
			end
		elseif command.name ~= name or cockpit.driver and cockpit.driver ~= player or duel then
			continue
		end
		lastCommand[player] = clock
		frost:after(function()
			-- It may have waited for the shot, and somebody else has the mech now.
			if cockpit.driver == nil or cockpit.driver == player then
				act(player, wish)
				frost:publish()
			end
		end)
		return
	end
end)

RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt, 0.2)
	if fighting then
		brains[magma]:update(dt)
		if duel then
			brains[frost]:update(dt)
		elseif os.clock() - heard > SILENCE then
			frost.move, frost.wantsGuard = Vector3.zero, false
		end
	end
	for _, fighter in fighters do
		fighter:update(dt)
		fighter.pilot:apart(otherOf(fighter).pilot.position, Fight.APART)
	end
	if againAt and os.clock() >= againAt then
		startAgain()
	end
	cockpit:move(frost.pilot:root())

	for _, snowman in snowmen do
		local place = snowman:GetPivot().Position
		for _, fighter in fighters do
			if snowman.Parent and ((place - fighter.pilot.position) * FLAT).Magnitude < CRUSHED then
				takeAway(snowman)
			end
		end
	end
end)

ReplicatedStorage:SetAttribute("MechFight", "off")
for _, fighter in fighters do
	fighter:publish()
	fighter.model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	CollectionService:AddTag(fighter.model, Mech.TAG)
	fighter.model.Parent = workspace
end
