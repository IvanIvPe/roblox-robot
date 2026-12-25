--!strict
-- The arena of the test place: two mechs that face each other and snowmen around them. A player chooses a robot and an
-- enemy and drives, or lets two robots fight by themselves. Players only send wishes; what they do is decided here and in
-- Fighter.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Brain = require(script.Parent.Brain)
local Clock = require(script.Parent.Clock)
local Cockpit = require(script.Parent.Cockpit)
local Fighter = require(script.Parent.Fighter)
local Ground = require(script.Parent.Ground)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Commands = require(Shared.Demo.Commands)
local Fight = require(Shared.Mech.Fight)
local Mech = require(Shared.Mech)
local Robots = require(Shared.Mech.Robots)
local Shot = require(Shared.Mech.Shot)
local Templates = require(Shared.Mech.Templates)

local FLAT = Vector3.new(1, 0, 1)
-- Seen from the spawn: the two mechs, looking at each other, and the snowmen.
local HERO, ENEMY = Vector3.new(-34, 0, -62), Vector3.new(88, 0, -98)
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
-- A player may choose again after this time: every choice builds two mechs.
local CHOOSE_AGAIN = 2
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
-- The robots a player has chosen: `(mine, enemy or nil) -> (ok, message)`.
local chooseRemote = Instance.new("RemoteFunction")
chooseRemote.Name = "MechChoose"
chooseRemote.Parent = ReplicatedStorage

local spawnPlace = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
local entrance = Ground.stand(if spawnPlace then spawnPlace.CFrame else CFrame.new(0, 0, 60))

local templates = Templates.build()
templates.Parent = ReplicatedStorage

local corners = { entrance * HERO, entrance * ENEMY }
local field = { center = (corners[1] + corners[2]) / 2, radius = FIELD }
local heroHome = Ground.stand(CFrame.lookAt(corners[1], corners[2]))
local enemyHome = Ground.stand(CFrame.lookAt(corners[2], corners[1]))

-- One of each robot. They are built one after the other, so the first two are there first.
local robotsFolder = Instance.new("Folder")
robotsFolder.Name = Mech.FOLDER
robotsFolder.Parent = ReplicatedStorage
task.spawn(function()
	for _, robot in Robots.list do
		local model = Mech.build(CFrame.identity, robot.id).model
		model.Name = robot.id
		model.Parent = robotsFolder
	end
end)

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

local function takeAway(snowman: Model)
	snowman.Parent = nil
	task.delay(BACK_AFTER, function()
		snowman.Parent = snowmenFolder
	end)
end

-- The one that a player can drive, and its enemy.
local hero: Fighter.Fighter
local enemy: Fighter.Fighter
local brains: { [Fighter.Fighter]: Brain.Brain } = {}
local cockpit: Cockpit.Cockpit
-- Both are driven by the computer.
local duel = false
local fighting = false
-- When the round is over: the time both start again.
local againAt: number?

local function otherOf(fighter: Fighter.Fighter): Fighter.Fighter
	return if fighter == hero then enemy else hero
end

local function build(id: string, home: CFrame): Fighter.Fighter
	local template = robotsFolder:WaitForChild(id, 120) :: Model
	local model = template:Clone()
	model:PivotTo(home * template:GetPivot())
	local fighter = Fighter.new(model, Robots.byId[id], home, field)

	function fighter.onShot(center: Vector3)
		for _, snowman in snowmen do
			if snowman.Parent and Shot.hits(fighter.robot, center, snowman:GetPivot().Position) then
				takeAway(snowman)
			end
		end
	end

	function fighter.onDown()
		local winner = otherOf(fighter)
		winner.wins += 1
		againAt = Clock.now() + Fight.DOWN
		winner:after(function()
			winner:rest()
			winner.cheer = not winner.down
			winner:publish()
		end)
		ReplicatedStorage:SetAttribute("MechFight", "over")
	end
	return fighter
end

-- Both mechs new and in their corners.
local function place(heroId: string, enemyId: string)
	-- Built first: that may have to wait for a robot.
	local newHero, newEnemy = build(heroId, heroHome), build(enemyId, enemyHome)
	local old = { hero, enemy }
	againAt = nil
	hero, enemy = newHero, newEnemy
	hero.foe, enemy.foe = enemy, hero
	brains = { [hero] = Brain.new(hero, enemy), [enemy] = Brain.new(enemy, hero) }
	cockpit:put(hero.model, heroHome, hero.robot)
	for _, fighter in old do
		fighter.model:Destroy()
	end
	for _, fighter in { hero, enemy } do
		fighter:revive()
		fighter.model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
		CollectionService:AddTag(fighter.model, Mech.TAG)
		fighter.model.Parent = workspace
	end
end

local function pauseBrains(seconds: number)
	for _, brain in brains do
		brain:pause(seconds)
	end
end

local function startAgain()
	againAt = nil
	for _, fighter in { hero, enemy } do
		fighter:revive()
	end
	pauseBrains(ROUND_PAUSE)
	ReplicatedStorage:SetAttribute("MechFight", if fighting then "on" else "off")
end

-- The fight runs while somebody drives the hero, or while both fight by themselves.
local function refreshFight()
	local on = cockpit.driver ~= nil or duel
	hero.model:SetAttribute("Duel", duel)
	for _, fighter in { hero, enemy } do
		fighter.driven, fighter.counts = on, on
	end
	if on == fighting then
		return
	end
	fighting = on
	if on then
		for _, fighter in { hero, enemy } do
			fighter.wins = 0
		end
		if not againAt then
			startAgain()
		end
		pauseBrains(START_PAUSE)
	else
		local last = enemy
		last:after(function()
			last:rest()
			last.goal = enemyHome
		end)
		if not againAt then
			startAgain()
		end
	end
end

local function randomRobot(except: string?): string
	local ids = {}
	for _, robot in Robots.list do
		if robot.id ~= except and robotsFolder:FindFirstChild(robot.id) then
			table.insert(ids, robot.id)
		end
	end
	return ids[math.random(#ids)]
end

local actions: { [string]: (player: Player, wish: unknown) -> () } = {}

function actions.Cannon()
	hero:setCannon(not hero.cannon)
end

function actions.Fire(_, wish)
	if hero:aimAt(wish) then
		hero:fire()
	end
end

-- With the weapon that is out.
function actions.Attack(_, wish)
	if hero.cannon then
		actions.Fire(_, wish)
	else
		hero:aimAt(wish)
		hero:hit()
	end
end

function actions.Power(_, wish)
	hero:aimAt(wish)
	hero:special()
end

function actions.Come(player)
	local character = player.Character
	local root = character and character.PrimaryPart
	if not root or hero.down then
		return
	end
	local way = (root.Position - hero.pilot.position) * FLAT
	if way.Magnitude < 1 then
		return
	end
	hero:rest()
	local there = hero.pilot.position + way.Unit * math.max(way.Magnitude - KEEP_AWAY, 0)
	local offset = (there - heroHome.Position) * FLAT
	if offset.Magnitude > CALLED_FIELD then
		there = heroHome.Position + offset.Unit * CALLED_FIELD
	end
	hero.goal = CFrame.lookAlong(Vector3.new(there.X, heroHome.Y, there.Z), way.Unit)
end

-- Every duel is another pair.
function actions.Duel()
	duel = not duel
	if duel then
		local first = randomRobot(hero.robot.id)
		place(first, randomRobot(first))
	else
		hero.goal = hero.pilot:rest()
		hero:rest()
	end
	refreshFight()
end

function actions.Leave()
	cockpit:leave()
end

local heard = 0
cockpit = Cockpit.new(function()
	return hero.pilot:rest()
end, function()
	-- Takes over as it is, also with the cannon out.
	duel = false
	hero.move, hero.lag, hero.later = Vector3.zero, 0, nil
	hero.firing, hero.wantsGuard, hero.next = false, false, nil
	heard = os.clock()
	refreshFight()
	hero:publish()
end, function()
	local left = hero
	left.goal = left.pilot:rest()
	left.move, left.wantsGuard, left.firing, left.next = Vector3.zero, false, false, nil
	left:after(function()
		left:rest()
		left:publish()
	end)
	refreshFight()
	left:publish()
end)

ReplicatedStorage:SetAttribute("MechFight", "off")
-- Waits until the first two robots are built.
place(Robots.list[1].id, Robots.list[2].id)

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
	hero.move = move * FLAT
	hero.lag += (math.clamp(workspace:GetServerTimeNow() - sent, 0, 1) - hero.lag) * 0.2
	hero.wantsGuard = guard == true
	hero:aimAt(aim)
end)

local lastCommand: { [Player]: number } = {}
local lastChoice: { [Player]: number } = {}
Players.PlayerRemoving:Connect(function(player)
	lastCommand[player], lastChoice[player] = nil, nil
end)

remote.OnServerEvent:Connect(function(player, name, wish)
	local clock = os.clock()
	-- Some buttons have no action here: what is held comes through the helm.
	local act = if type(name) == "string" then actions[name] else nil
	-- Getting out right after a punch must work.
	if not act or name ~= "Leave" and clock - (lastCommand[player] or 0) < COOLDOWN then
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
		local mech = hero
		mech:after(function()
			-- It may have waited for the shot, and somebody else has the mech now, or it is gone.
			if hero == mech and (cockpit.driver == nil or cockpit.driver == player) then
				act(player, wish)
				hero:publish()
			end
		end)
		return
	end
end)

local placing = false
function chooseRemote.OnServerInvoke(player: Player, mine: unknown, against: unknown): (boolean, string?)
	local clock = os.clock()
	if type(mine) ~= "string" or not Robots.byId[mine] then
		return false, "Unknown robot"
	end
	if against ~= nil and (type(against) ~= "string" or not Robots.byId[against]) then
		return false, "Unknown enemy"
	end
	if placing or clock - (lastChoice[player] or 0) < CHOOSE_AGAIN then
		return false, "One moment"
	end
	if cockpit.driver then
		return false, `{cockpit.driver.DisplayName} is fighting right now`
	end
	local foe = (against :: string?) or randomRobot(mine)
	if not robotsFolder:FindFirstChild(mine) or not foe or not robotsFolder:FindFirstChild(foe) then
		return false, "This robot is still being built"
	end
	lastChoice[player] = clock
	placing = true
	duel = false
	place(mine, foe)
	refreshFight()
	placing = false
	if not cockpit:enter(player, true) then
		return false, "You can't get in right now"
	end
	return true
end

RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt, 0.2)
	if fighting then
		brains[enemy]:update(dt)
		if duel then
			brains[hero]:update(dt)
		elseif os.clock() - heard > SILENCE then
			hero.move, hero.wantsGuard = Vector3.zero, false
		end
	end
	local apart = Fight.apart(hero.robot, enemy.robot)
	for _, fighter in { hero, enemy } do
		fighter:update(dt)
		fighter.pilot:apart(otherOf(fighter).pilot.position, apart)
	end
	if againAt and Clock.now() >= againAt then
		if duel then
			local first = randomRobot(hero.robot.id)
			place(first, randomRobot(first))
			refreshFight()
			pauseBrains(START_PAUSE)
			ReplicatedStorage:SetAttribute("MechFight", "on")
		else
			startAgain()
		end
	end
	cockpit:move(hero.pilot:root())

	for _, snowman in snowmen do
		local spot = snowman:GetPivot().Position
		for _, fighter in { hero, enemy } do
			if snowman.Parent and ((spot - fighter.pilot.position) * FLAT).Magnitude < CRUSHED then
				takeAway(snowman)
			end
		end
	end
end)
