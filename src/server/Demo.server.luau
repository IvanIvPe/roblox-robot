--!strict
-- The fights in the arena: two mechs that face each other. A player chooses a robot and fights against the
-- computer; a second player takes the place of the computer, the others wait in a line and watch. Match has the rules for
-- who fights whom, here they are put into the arena. A new player gets a training first (Lesson). Players only send wishes; what they do is decided here and in Fighter.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Arena = require(script.Parent.Arena)
local Brain = require(script.Parent.Brain)
local Clock = require(script.Parent.Clock)
local Cockpit = require(script.Parent.Cockpit)
local Fighter = require(script.Parent.Fighter)
local Funnel = require(script.Parent.Funnel)
local Ground = require(script.Parent.Ground)
local Lesson = require(script.Parent.Lesson)
local Match = require(script.Parent.Match)
local Progress = require(script.Parent.Progress)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Commands = require(Shared.Demo.Commands)
local Cabins = require(Shared.Mech.Cabins)
local Field = require(Shared.Mech.Field)
local Fight = require(Shared.Mech.Fight)
local Lessons = require(Shared.Mech.Lessons)
local Levels = require(Shared.Mech.Levels)
local Mech = require(Shared.Mech)
local Paints = require(Shared.Mech.Paints)
local Robots = require(Shared.Mech.Robots)
local Templates = require(Shared.Mech.Templates)

local FLAT = Vector3.new(1, 0, 1)
local SIDES = { -1, 1 }
-- Seen from the spawn: the middle of the arena, and which way the first mech stands from there.
local MIDDLE, TO_HERO = Vector3.new(27, 0, -80), Vector3.new(-122, 0, 36)
local COOLDOWN = 0.2
-- Room around a player who gets out.
local PERSON = 4
-- A player may choose again after this time: every choice builds two mechs. Whoever has just walked out on another player
-- waits longer, or one could stop every fight.
local CHOOSE_AGAIN, WALKED_OUT = 2, 8
-- When nothing is heard from the driver for SILENCE seconds, the mech stops.
local SILENCE = 1
-- A player who does nothing for so long makes room, when other players wait for something to happen.
local AWAY = 40
-- Nobody moves until the countdown is over.
local COUNT = 3
-- Seconds before the computer attacks: in a duel, and after both got up again.
local START_PAUSE, ROUND_PAUSE = 2.2, Fight.RISE + 1.6
-- The words about a won match stay this much longer than those about a round.
local MATCH_PAUSE = 1.5
-- Whoever leaves later than this has given up the match: the other player gets it.
local GIVES_UP = 15
-- When nobody has fought for so long, the computer fights against itself: an arena is never dead.
local SHOW_AFTER = 25
-- The first fight of a new player is left alone, but whoever waits doesn't wait longer than this.
local PATIENT = 75

local remote = Instance.new("RemoteEvent")
remote.Name = "MechCommand"
remote.Parent = ReplicatedStorage
-- What the driver holds: their time, where to walk, what to aim at, the shield. Many times a second, so a lost one does
-- not matter.
local helmRemote = Instance.new("UnreliableRemoteEvent")
helmRemote.Name = "MechHelm"
helmRemote.Parent = ReplicatedStorage
-- What a player has chosen: `(robot, enemy or nil, level) -> (ok, "fight" or "line", or what is wrong)`.
local chooseRemote = Instance.new("RemoteFunction")
chooseRemote.Name = "MechChoose"
chooseRemote.Parent = ReplicatedStorage
-- A few words for one player.
local noteRemote = Instance.new("RemoteEvent")
noteRemote.Name = "MechNote"
noteRemote.Parent = ReplicatedStorage

function Progress.note(player: Player, message: string)
	noteRemote:FireClient(player, message)
end
-- Before anything that waits: a player may be here already.
Progress.start()

local spawnPlace = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
if spawnPlace then
	-- It would stick out of the floor of the arena.
	for _, thing in { spawnPlace, table.unpack(spawnPlace:GetDescendants()) } :: { any } do
		if thing:IsA("BasePart") or thing:IsA("Decal") then
			thing.Transparency = 1
		end
	end
	spawnPlace.CanCollide, spawnPlace.CanQuery = false, false
end
local entrance = Ground.stand(if spawnPlace then spawnPlace.CFrame else CFrame.new(0, 0, 60))

local templates = Templates.build()
templates.Parent = ReplicatedStorage
task.spawn(function()
	Cabins.build().Parent = ReplicatedStorage
end)

local arena = Arena.new(CFrame.fromMatrix(entrance * MIDDLE, entrance:VectorToWorldSpace(-TO_HERO.Unit), Vector3.yAxis))
local ring = arena.ring

-- One of each robot. They are built one after the other: the first two can fight while the rest and the arena are still made.
local robotsFolder = Instance.new("Folder")
robotsFolder.Name = Mech.FOLDER
robotsFolder.Parent = ReplicatedStorage
task.spawn(function()
	for i, robot in Robots.list do
		local model = Mech.build(CFrame.identity, robot.id).model
		model.Name = robot.id
		model.Parent = robotsFolder
		if i == 2 then
			arena:draw()
		end
	end
end)

-- One corner of the arena with whoever fights there.
type Place = {
	home: CFrame,
	cockpit: Cockpit.Cockpit,
	fighter: Fighter.Fighter,
	brain: Brain.Brain,
	-- When the last wishes of its driver came, when they were sent, and when the driver did something.
	heard: number,
	sent: number,
	active: number,
}
local places: { [number]: Place } = {}
local match: Match.Match
-- Until then both stand still.
local startAt = 0
-- When this round began, or will begin.
local begun = 0
-- When the round is over: the time the next one begins, and whether the match was decided.
local againAt: number?
local decided = false

-- What each player has chosen for the computer, and when they may choose again.
local levels: { [Player]: Levels.Level } = {}
local chooseAt: { [Player]: number } = {}
local lastCommand: { [Player]: number } = {}
-- Who still learns, and the training that the computer stands still for.
local lessons: { [Player]: Lesson.Lesson } = {}
local training: Lesson.Lesson?
-- Seconds since the last fight, and since somebody waits for the end of a first fight.
local idle, waited = 0, 0

local function publish(name: string, value: any)
	ReplicatedStorage:SetAttribute(name, value)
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

-- The level of the computer: what the player against it has chosen.
local function level(): Levels.Level
	for _, side in SIDES do
		local who = match.corners[side].who
		if who then
			return levels[who] or Levels.usual
		end
	end
	return Levels.usual
end

-- What everybody sees of the match: who waits, and what the prompts offer.
local function announce()
	local mode = match:mode()
	publish("MechMode", mode)
	publish("MechLine", #match.line)
	publish("MechLevel", if mode == "solo" then level().id else nil)
	publish("MechShut", if match.shut then true else nil)
	for _, player in Players:GetPlayers() do
		player:SetAttribute("MechPlace", match:placeOf(player))
		if not match:sideOf(player) then
			player:SetAttribute("MechLesson", nil)
		end
	end
	for side, place in places do
		local free = match.corners[side].who == nil
		place.cockpit:offer(
			if mode == "versus" or match.shut or not free then nil elseif mode == "solo" then "Challenge" else "Drive"
		)
	end
end

-- Every player in the arena gets what this round was worth.
local function reward(winner: number)
	local mode = match:mode()
	for side in places do
		local corner, other = match.corners[side], match.corners[-side]
		local foe = places[-side].fighter
		local won = side == winner
		if corner.who then
			Progress.fought(corner.who, corner.robot, {
				level = if mode == "solo" then level().id else nil,
				won = won,
				match = won and decided,
				share = if won then 1 else 1 - foe.health / foe.robot.health,
			}, other.who)
		end
	end
	if decided then
		Progress.met(match.corners[-1].who, match.corners[1].who)
	end
end

local function knockedOut(side: number)
	if againAt then
		return
	end
	local winner = places[-side].fighter
	for _, place in places do
		-- What still flies or burns changes nothing any more.
		place.fighter.counts = false
	end
	decided = match:won(-side)
	reward(-side)
	local best = match.corners[-side]
	winner.wins = best.wins
	againAt = Clock.now() + Fight.DOWN + (if decided then MATCH_PAUSE else 0)
	winner:after(function()
		winner:rest()
		winner.cheer = not winner.down
		winner:publish()
	end)
	local name = if best.who then best.who.DisplayName else winner.robot.name
	local row = if best.streak > 1 then ` - {best.streak} in a row` else ""
	publish("MechTitle", if decided then `{name} wins the match{row}` else "")
	publish("MechFight", "over")
end

-- The player's own, or for the computer any that can be bought, so that one sees what there is. On the hardest level it is
-- golden. Two equal robots never look the same against the computer.
local function paintOf(side: number): string
	local corner, other = match.corners[side], match.corners[-side]
	if corner.who then
		return Progress.paint(corner.who, corner.robot)
	elseif match:mode() == "off" then
		return Paints.USUAL
	elseif match:mode() == "solo" and level().id == "Extreme" then
		return "Gold"
	end
	local taken = if other.who and other.robot == corner.robot then Progress.paint(other.who, other.robot) else nil
	local free = {}
	for _, paint in Paints.lists[corner.robot] do
		if not paint.wins and paint.id ~= taken then
			table.insert(free, paint.id)
		end
	end
	return free[math.random(#free)]
end

local function build(side: number, id: string): Fighter.Fighter
	local template = robotsFolder:WaitForChild(id, 120) :: Model
	local model = template:Clone()
	local home = places[side].home
	model:PivotTo(home * template:GetPivot())
	model:SetAttribute("Side", side)
	Mech.paint(model, paintOf(side))
	local fighter = Fighter.new(model, Robots.byId[id], home, ring)
	function fighter.onDown()
		knockedOut(side)
	end
	return fighter
end

-- Puts both mechs of the match into their corners, new, with their drivers. `title` stands over the countdown.
local function stage(title: string)
	local fighters = { [-1] = build(-1, match.corners[-1].robot), [1] = build(1, match.corners[1].robot) }
	local mode = match:mode()
	local on = mode ~= "off"
	local people = mode == "solo" or mode == "versus"
	againAt, decided = nil, false
	ring:reset()
	-- Whoever has not learned to fight does it now, against the computer in peace.
	local pupils: { [number]: Lesson.Lesson } = {}
	training = nil
	for side in places do
		local who = match.corners[side].who
		if who and Progress.untaught(who) then
			local lesson = lessons[who] or Lesson.new()
			lessons[who], pupils[side] = lesson, lesson
			training = if mode == "solo" then lesson else nil
		end
	end
	match.shut = training ~= nil
	startAt = if people and not training then Clock.now() + COUNT else 0
	begun = if startAt > 0 then startAt else Clock.now()
	for side, place in places do
		local corner = match.corners[side]
		-- Gets out where the old one stands.
		if place.cockpit.driver ~= corner.who then
			place.cockpit:leave()
		end
		local old, new = place.fighter, fighters[side]
		place.fighter = new
		new.foe = fighters[-side]
		new.wins = corner.wins
		new.driven, new.counts = on, on
		place.brain = Brain.new(new, new.foe, level())
		place.brain:pause(if people then COUNT else START_PAUSE)
		place.cockpit:put(new.model, place.home, new.robot)
		if old then
			old.model:Destroy()
		end
	end
	for side, place in places do
		local who = match.corners[side].who
		if who and place.cockpit.driver ~= who then
			place.cockpit:enter(who)
			place.active = startAt
		end
		place.heard, place.sent = os.clock(), 0
		local fighter = place.fighter
		fighter:revive()
		local lesson = pupils[side]
		if lesson then
			lesson:use(fighter, fighter.foe, training ~= nil)
		end
		if who then
			Funnel.reach(who, "First fight")
		end
		fighter.model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
		CollectionService:AddTag(fighter.model, Mech.TAG)
		fighter.model.Parent = workspace
	end
	publish("MechTitle", title)
	publish("MechStart", begun)
	publish("MechFight", if not on then "off" elseif training then "lesson" elseif people then "ready" else "on")
	announce()
end

-- Both up again where they are.
local function getUp(pause: number)
	againAt = nil
	ring:reset()
	local on = match:mode() ~= "off"
	for _, place in places do
		place.fighter.counts = on
		place.fighter:revive()
		place.brain:pause(pause)
	end
	publish("MechTitle", "")
	publish("MechStart", Clock.now())
	publish("MechFight", if on then "on" else "off")
end

-- Nobody fights any more: drivers out, weapons away.
local function calm()
	startAt, idle, training = 0, 0, nil
	for side, place in places do
		local fighter = place.fighter
		if place.cockpit.driver then
			fighter.goal = fighter.pilot:rest(ring.field)
			place.cockpit:leave()
		else
			fighter.goal = if side == -1 then fighter.pilot:rest(ring.field) else place.home
		end
		fighter.lag, fighter.driven, fighter.counts, fighter.least = 0, false, false, 0
		fighter.move, fighter.wantsGuard, fighter.firing, fighter.next = Vector3.zero, false, false, nil
		fighter:after(function()
			fighter:rest()
			fighter:publish()
		end)
		fighter:publish()
	end
	if not againAt then
		getUp(0)
	end
	announce()
end

-- The corners have changed: starts what the match says now.
local function go(title: string)
	for _, side in SIDES do
		local who = match.corners[side].who
		if who and not Cockpit.fit(who) then
			match:leave(who)
		end
	end
	if match:mode() == "off" then
		calm()
	else
		stage(title)
	end
end

-- Out of the fight or out of the line, for any reason.
local function drop(player: Player)
	local name, against = player.DisplayName, match:mode() == "versus"
	local side = match:sideOf(player)
	local stays = if side and against then match.corners[-side] else nil
	local after = ""
	if side and stays and not decided then
		local rounds = match.corners[side].wins + stays.wins
		if rounds > 0 or (startAt == 0 and Clock.now() - begun > GIVES_UP) then
			after = ` - {stays.who.DisplayName} wins the match`
			Progress.fought(stays.who, stays.robot, { match = true, share = 0 }, player)
			Progress.met(stays.who, player)
		end
	end
	local result = match:leave(player)
	if result == "line" then
		announce()
	elseif result == "over" then
		calm()
	elseif result == "fight" then
		if against then
			chooseAt[player] = math.max(chooseAt[player] or 0, os.clock() + WALKED_OUT)
		end
		go(`{name} left{after}`)
	end
end

-- A player who was alone may have stood around; against another one that counts only from now on.
local function wake()
	for _, place in places do
		place.active = Clock.now() + COUNT
	end
end

-- The first one in the line takes the place of the computer.
local function admit(): boolean
	local new = match:admit()
	if new then
		wake()
		go(`New challenger: {new.DisplayName}`)
	else
		announce()
	end
	return new ~= nil
end

-- The computer fights against itself. Every duel is another pair.
local function show()
	local first = randomRobot(places[-1].fighter.robot.id)
	match:watch(first, randomRobot(first))
	go("")
end

-- The training of this player is over, or they have had enough of it.
local function graduate(player: Player, skipped: boolean)
	local lesson = lessons[player]
	if not lesson then
		return
	end
	lessons[player] = nil
	lesson:finish()
	player:SetAttribute("MechLesson", nil)
	if skipped then
		Funnel.skipped(player)
	else
		Funnel.reach(player, "Training done")
	end
	Progress.taught(player)
	if lesson == training then
		training = nil
		-- From where they stand.
		startAt = Clock.now() + COUNT
		begun = startAt
		for _, place in places do
			place.brain:pause(COUNT)
		end
		publish("MechTitle", "Now for real!")
		publish("MechStart", begun)
		publish("MechFight", "ready")
	end
end

-- After a round.
local function goOn()
	local mode = match:mode()
	if mode == "duel" then
		show()
	elseif mode ~= "versus" then
		-- The first fight of a new player ends here, others may come in.
		if not admit() then
			getUp(ROUND_PAUSE)
		end
	elseif decided then
		go(if match:turn() then "Next fight" else "Rematch")
	else
		local a, b = match.corners[-1].wins, match.corners[1].wins
		go(if a + b == 2 * Match.WINS - 2 then "Last round" else `Round {a + b + 1}`)
	end
end

type Action = (fighter: Fighter.Fighter, player: Player, wish: unknown) -> ()
local actions: { [string]: Action } = {}

function actions.Cannon(fighter)
	fighter:setCannon(not fighter.cannon)
end

-- With the weapon that is out.
function actions.Attack(fighter, _, wish)
	if fighter.cannon then
		if fighter:aimAt(wish) then
			fighter:fire()
		end
	else
		fighter:aimAt(wish)
		fighter:hit()
	end
end

function actions.Power(fighter, _, wish)
	fighter:aimAt(wish)
	fighter:special()
end

function actions.Skip(_, player)
	graduate(player, true)
end

function actions.Leave(_, player)
	drop(player)
end
actions.LeaveLine = actions.Leave

-- A player wants to fight: with this robot, against this one of the computer, in this corner. Returns what came of it.
local function ask(player: Player, robot: string, against: string, side: number?): string
	local before = match:mode()
	local result = match:ask(player, robot, against, side)
	if result == "fight" then
		if before == "solo" then
			wake()
			go(`New challenger: {player.DisplayName}`)
		else
			go(`Computer: {level().id}`)
		end
	elseif result == "line" then
		announce()
	end
	return result
end

-- Seconds until a player may choose again; counts the choice when it is 0.
local function waits(player: Player): number
	local left = (chooseAt[player] or 0) - os.clock()
	if left <= 0 then
		chooseAt[player] = os.clock() + CHOOSE_AGAIN
	end
	return math.max(left, 0)
end

-- Waits until the first two robots are built.
match = Match.new(Robots.list[1].id, Robots.list[2].id, Cockpit.fit)
for i, side in SIDES do
	local cockpit = Cockpit.new(function()
		return places[side].fighter.pilot:rest(ring.field),
			function(spot)
				return Field.open(ring.field, spot, PERSON, ring.field.wall - PERSON)
			end
	end, function(player)
		-- With the robot that stands there.
		if
			Cockpit.fit(player)
			and match.corners[side].who == nil
			and match:mode() ~= "versus"
			and waits(player) == 0
		then
			ask(player, match.corners[side].robot, match.corners[-side].robot, side)
		end
	end, drop)
	places[side] = { home = arena.homes[i], cockpit = cockpit, heard = 0, sent = 0, active = 0 } :: any
end
stage("")

local function isNumber(value: unknown): boolean
	return type(value) == "number" and math.abs(value) < math.huge
end

helmRemote.OnServerEvent:Connect(function(player, sent, move, aim, guard)
	local clock = os.clock()
	local side = match:sideOf(player)
	local place = if side then places[side] else nil
	if not place or place.cockpit.driver ~= player or clock - place.heard < 1 / 90 then
		return
	end
	-- "Not a number" fails the comparison of the length. One that was overtaken on the way is too old.
	if not isNumber(sent) or typeof(move) ~= "Vector3" or not (move.Magnitude <= 1.01) or sent < place.sent then
		return
	end
	place.heard, place.sent = clock, sent
	local fighter = place.fighter
	fighter.lag += (math.clamp(workspace:GetServerTimeNow() - sent, 0, 1) - fighter.lag) * 0.2
	if Clock.now() < startAt then
		return
	end
	fighter.move = move * FLAT
	fighter.wantsGuard = guard == true
	fighter:aimAt(aim)
	if move.Magnitude > 0.1 or guard == true then
		place.active = Clock.now()
	end
end)

local function placeOf(player: Player): Commands.Place
	return Commands.placeOf(match:mode(), match:sideOf(player) ~= nil, match:placeOf(player) ~= nil)
end

remote.OnServerEvent:Connect(function(player, name, wish)
	local clock = os.clock()
	-- Some buttons have no action here: what is held comes through the helm.
	local act = if type(name) == "string" then actions[name] else nil
	local command = if act then Commands.byName[name] else nil
	local leaves = name == "Leave" or name == "LeaveLine"
	-- Getting out right after a punch must work, also during the countdown.
	if not act or not command or not command.places[placeOf(player)] then
		return
	elseif not leaves and (clock - (lastCommand[player] or 0) < COOLDOWN or Clock.now() < startAt) then
		return
	end
	lastCommand[player] = clock
	if name == "LeaveLine" then
		drop(player)
		return
	end
	local place = places[match:sideOf(player) or -1]
	place.active = Clock.now()
	local fighter = place.fighter
	fighter:after(function()
		-- It may have waited for the shot, and somebody else has the mech now, or it is gone.
		if
			place.fighter == fighter
			and command.places[placeOf(player)]
			and places[match:sideOf(player) or -1] == place
		then
			act(fighter, player, wish)
			if place.fighter == fighter then
				fighter:publish()
			end
		end
	end)
end)

function chooseRemote.OnServerInvoke(player: Player, mine: unknown, against: unknown, how: unknown): (boolean, string?)
	if type(mine) ~= "string" or not Robots.byId[mine] then
		return false, "Unknown robot"
	end
	if against ~= nil and (type(against) ~= "string" or not Robots.byId[against]) then
		return false, "Unknown enemy"
	end
	if type(how) ~= "string" or not Levels.byId[how] then
		return false, "Unknown level"
	end
	local foe = (against :: string?) or randomRobot(mine)
	if not robotsFolder:FindFirstChild(mine) or not foe or not robotsFolder:FindFirstChild(foe) then
		return false, "This robot is still being built"
	end
	if match:sideOf(player) or not Cockpit.fit(player) then
		return false, "You can't get in right now"
	end
	local left = waits(player)
	if left > 0 then
		return false, if left > CHOOSE_AGAIN then `You just walked out. Wait {math.ceil(left)} s` else "One moment"
	end
	levels[player] = Levels.byId[how]
	Progress.chose(player, mine, how)
	return true, ask(player, mine, foe)
end

Players.PlayerRemoving:Connect(function(player)
	drop(player)
	levels[player], chooseAt[player], lastCommand[player], lessons[player] = nil, nil, nil, nil
end)

RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt, 0.2)
	local now = Clock.now()
	local mode = match:mode()
	if now < startAt then
		for _, place in places do
			place.fighter:rest()
		end
	elseif startAt > 0 then
		startAt = 0
		publish("MechFight", "on")
	elseif mode ~= "off" then
		for side, place in places do
			local driver = match.corners[side].who
			if not driver then
				-- In the training Lesson moves it.
				if not training then
					place.brain:update(dt)
				end
			elseif os.clock() - place.heard > SILENCE then
				place.fighter.move, place.fighter.wantsGuard = Vector3.zero, false
			end
			if driver and mode == "versus" and now - place.active > AWAY then
				noteRemote:FireClient(driver, "You were away, so somebody else fights now.")
				drop(driver)
				return
			end
		end
	end

	-- What new players learn.
	if now >= startAt and not againAt then
		for side in places do
			local who = match.corners[side].who
			local lesson = if who then lessons[who] else nil
			if who and lesson then
				local before = lesson.step
				local finished = lesson:update()
				if lesson.step > before and not lesson.missed then
					Funnel.reach(who, `Learned {Lessons.list[before].id}`)
				end
				if finished then
					graduate(who, false)
				else
					who:SetAttribute("MechLesson", lesson:shown())
				end
			end
		end
	end
	if match.shut and #match.line > 0 then
		waited += dt
		if waited > PATIENT and not againAt then
			admit()
		end
	else
		waited = 0
	end
	-- Nothing to see without this.
	if mode == "off" and #Players:GetPlayers() > 0 then
		idle += dt
		if idle > SHOW_AFTER and not againAt then
			show()
		end
	end

	-- Not always the same one first: of two blows in the same moment the first one counts.
	local order = if math.random() < 0.5 then { -1, 1 } else { 1, -1 }
	local a, b = places[-1].fighter, places[1].fighter
	local apart = Fight.apart(a.robot, b.robot)
	for _, side in order do
		local fighter = places[side].fighter
		fighter:update(dt)
		fighter.pilot:apart(places[-side].fighter.pilot.position, apart)
	end
	if againAt and now >= againAt then
		goOn()
	end

	local bodies = {}
	local driving: { [Player]: boolean } = {}
	for _, place in places do
		local pilot = place.fighter.pilot
		place.cockpit:move(pilot:root())
		table.insert(bodies, pilot.position)
		if place.cockpit.driver then
			driving[place.cockpit.driver] = true
		end
	end
	for _, player in Players:GetPlayers() do
		local root = not driving[player] and player.Character and player.Character.PrimaryPart
		if root then
			table.insert(bodies, root.Position)
		end
	end
	ring:update(bodies)
end)
