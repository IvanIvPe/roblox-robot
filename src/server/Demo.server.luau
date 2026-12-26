--!strict
-- The game: every player chooses a robot and what to play (Modes), either against the computer, where nobody comes in, or with
-- other players on this server, by a challenge or in a lobby. Hall has the rules for who is with whom, Room is one running fight, Cups
-- are several of them; here all come together with the players. Whoever fights nobody sees two computers fight, or the fight they want
-- to watch.
-- Players only send wishes, all of them are checked here.
--
-- Every client reads these attributes of the players: `MechDoing` (as in Hall, or "new": still learns), `MechRobot`,
-- `MechLobby` (its number) and `MechSeat` there, `MechReady`, `MechWon` (matches in this lobby), `MechAsks` (the user id of
-- whoever they have challenged) and `MechAsksUntil`, `MechRoom` (the fight they see), `MechLesson` (see Lesson), `MechGame` and
-- `MechGameLevel` and `MechGameMap` (what the lobby plays and where), `MechCup` (see Cups), and `MechBack`: another number each time a game against the computer has
-- ended by itself, then the choice opens again.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Arena = require(script.Parent.Arena)
local Cockpit = require(script.Parent.Cockpit)
local Cups = require(script.Parent.Cups)
local Ground = require(script.Parent.Ground)
local Hall = require(script.Parent.Hall)
local Lesson = require(script.Parent.Lesson)
local Match = require(script.Parent.Match)
local Progress = require(script.Parent.Progress)
local Room = require(script.Parent.Room)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maps = require(Shared.Arena.Maps)
local Commands = require(Shared.Demo.Commands)
local Cabins = require(Shared.Mech.Cabins)
local Levels = require(Shared.Mech.Levels)
local Mech = require(Shared.Mech)
local Modes = require(Shared.Mech.Modes)
local Robots = require(Shared.Mech.Robots)
local Templates = require(Shared.Mech.Templates)

local FLAT = Vector3.new(1, 0, 1)
-- Seen from the spawn: the middle of the arena, and which way the first mech stands from there.
local MIDDLE, TO_HERO = Vector3.new(27, 0, -80), Vector3.new(-122, 0, 36)
-- Seconds between two presses in a mech, two fights against the computer, two other wishes, and two challenges.
local COOLDOWN, CHOOSE_AGAIN, WISH_AGAIN, ASK_AGAIN = 0.2, 1.5, 0.1, 1
-- The attributes of the players are written after every change, and this often for everything that nobody tells.
local WRITES = 0.5
-- The fight of two computers, for whoever sees nothing else.
local SHOW = "show"
local WALKED = "You can't get in right now"

local function remote(class: string, name: string): any
	local new = Instance.new(class) :: any
	new.Name = name
	new.Parent = ReplicatedStorage
	return new
end
local commandRemote: RemoteEvent = remote("RemoteEvent", "MechCommand")
-- What the driver holds: their time, where to walk, what to aim at, the shield. Many times a second, so a lost one does
-- not matter.
local helmRemote: UnreliableRemoteEvent = remote("UnreliableRemoteEvent", "MechHelm")
-- A game against the computer: `(robot, enemy or nil, level, mode, map) -> (ok, what is wrong)`. Only a duel has a chosen enemy.
local chooseRemote: RemoteFunction = remote("RemoteFunction", "MechChoose")
-- Everything about other players: `(wish, robot, player, true/false or a game) -> (ok, what is wrong)`, see `wishes`.
local hallRemote: RemoteFunction = remote("RemoteFunction", "MechHall")
-- A few words for one player.
local noteRemote: RemoteEvent = remote("RemoteEvent", "MechNote")
-- What a mech does, for whoever sees it: `(its folder, "Shot" or "Act", ...)`.
local tellRemote: RemoteEvent = remote("RemoteEvent", "MechTell")

local function note(player: Player, text: string)
	noteRemote:FireClient(player, text)
end
Progress.note = note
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

-- One of each robot, for the clients. They are built one after the other: the first two can fight while the rest, the arena and then the
-- other maps are still made.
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
	for _, map in Maps.list do
		if map ~= Maps.usual then
			arena:add(map)
		end
	end
end)

local rooms: { [string]: Room.Room } = {}
-- What comes after each of them: hears the side that has won, nil when nobody has.
local afters: { [Room.Room]: (side: number?) -> () } = {}
local count = 0
-- The room a player fights in, and the one they want to watch.
local inside: { [Player]: Room.Room } = {}
local watched: { [Player]: string } = {}
-- Who still learns: it goes on where it was when they come back into a mech.
local lessons: { [Player]: Lesson.Lesson } = {}
-- When each player wished something the last time, by kind.
local last: { [Player]: { [string]: number } } = {}

local hall: Hall.Hall

-- Whether this wish comes too soon after the one before.
local function hurried(player: Player, kind: string, seconds: number): boolean
	local times = last[player]
	local clock = os.clock()
	if not times or clock - (times[kind] or -math.huge) < seconds then
		return true
	end
	times[kind] = clock
	return false
end

-- The fight this player sees.
local function sees(player: Player): string
	local own, other = inside[player], watched[player]
	if own then
		return own.id
	elseif other and rooms[other] then
		return other
	end
	local _, live = Cups.of(player)
	return live or SHOW
end

local function write()
	for _, player in Players:GetPlayers() do
		local person = hall.people[player]
		if not person then
			continue
		end
		local lobby = person.lobby
		local doing: string = hall:doing(player)
		if doing == "free" and Progress.untaught(player) then
			doing = "new"
		end
		player:SetAttribute("MechDoing", doing)
		player:SetAttribute("MechRobot", person.robot)
		player:SetAttribute("MechLobby", if lobby then lobby.id else nil)
		player:SetAttribute("MechSeat", if lobby then table.find(lobby.seats, player) else nil)
		player:SetAttribute("MechReady", if person.ready then true else nil)
		player:SetAttribute("MechWon", if lobby then lobby.won[player] else nil)
		player:SetAttribute("MechAsks", if person.asks then person.asks.UserId else nil)
		player:SetAttribute("MechAsksUntil", if person.asks then person.asksUntil else nil)
		player:SetAttribute("MechRoom", sees(player))
		player:SetAttribute("MechCup", (Cups.of(player)))
		player:SetAttribute("MechGame", if lobby then lobby.mode else nil)
		player:SetAttribute("MechGameLevel", if lobby then lobby.level else nil)
		player:SetAttribute("MechGameMap", if lobby then lobby.map else nil)
		if not inside[player] then
			player:SetAttribute("MechLesson", nil)
		end
	end
end

-- One that is built, not one of `except` as long as there are others.
local function randomRobot(except: { string }?): string?
	local ids = {}
	for _, robot in Robots.list do
		if not (except and table.find(except, robot.id)) and robotsFolder:FindFirstChild(robot.id) then
			table.insert(ids, robot.id)
		end
	end
	return if #ids > 0 then ids[math.random(#ids)] elseif except then randomRobot() else nil
end

local function close(room: Room.Room, side: number?)
	if rooms[room.id] == room then
		rooms[room.id] = nil
		for player, own in inside do
			if own == room then
				inside[player] = nil
			end
		end
		room:close()
		local after = afters[room]
		afters[room] = nil
		after(side)
	end
end

-- Gets out of the mech, by the button or for any other reason.
local function drop(player: Player)
	local room = inside[player]
	if not room then
		return
	end
	local running = not room.decided
	local empty = room:leave(player)
	inside[player] = nil
	local lobby = hall.people[player].lobby
	-- Whoever walks out of a running match is out of the lobby and of the cup too.
	if running or not (Cups.of(player)) then
		hall:finish(player)
	end
	if running then
		if lobby then
			hall:quit(player)
		end
		Cups.leave(player)
	end
	if empty then
		close(room, room.winner)
	end
	write()
end

-- A new fight. `over` hears the side that has won, nil when nobody has.
local function open(setup: Room.Setup, over: (side: number?) -> (), id: string?): Room.Room
	count += 1
	local name = id or tostring(count)
	local learner = setup.first[1].who
	if
		learner
		and setup.game == "duel"
		and #setup.second == 1
		and not setup.second[1].who
		and Progress.untaught(learner)
	then
		local lesson = lessons[learner] or Lesson.new()
		lessons[learner] = lesson
		setup.lesson = lesson
	end
	local room: Room.Room
	room = Room.new(name, arena, setup, {
		seen = function()
			local list = {}
			for _, player in Players:GetPlayers() do
				if sees(player) == name then
					table.insert(list, player)
				end
			end
			return list
		end,
		tell = function(player, state, event, ...)
			tellRemote:FireClient(player, state, event, ...)
		end,
		note = note,
		gone = drop,
		learned = function(player)
			lessons[player] = nil
			player:SetAttribute("MechLesson", nil)
			Progress.taught(player)
		end,
		over = function(side)
			close(room, side)
			write()
		end,
	})
	rooms[name], afters[room] = room, over
	for _, entries in { setup.first, setup.second } do
		for _, entry in entries do
			if entry.who then
				inside[entry.who], watched[entry.who] = room, nil
			end
		end
	end
	write()
	return room
end

Cups.hooks = {
	fit = Cockpit.fit,
	open = function(setup, over)
		return open(setup, over).id
	end,
} :: Cups.Hooks

-- Fills this side with computers, up to a whole team. All four are different as long as there are enough robots.
local function team(entries: { Room.Entry }, robots: { string }): { Room.Entry }
	while #entries < Modes.TEAM do
		local robot = randomRobot(robots) or Robots.list[1].id
		table.insert(robots, robot)
		table.insert(entries, { robot = robot })
	end
	return entries
end

-- The map `id`, or a random one of those that are built. Never the same random one two times in a row for the same people, `key`.
local before: { [any]: string } = setmetatable({}, { __mode = "k" }) :: any
local function mapOf(id: string, key: any): Maps.Map
	local chosen = Maps.byId[id]
	if not chosen or not arena.maps:FindFirstChild(id) then
		local free = {}
		for _, map in Maps.list do
			if arena.maps:FindFirstChild(map.id) and map.id ~= before[key] then
				table.insert(free, map)
			end
		end
		chosen = if #free > 0 then free[math.random(#free)] else Maps.byId[before[key] or Maps.usual.id]
	end
	before[key] = chosen.id
	return chosen
end

-- Lets these players play `game` on the map `where`. `second` is only for a duel. `over` hears who has won, nobody for all games that
-- have no winner.
local function play(
	game: string,
	entries: { Room.Entry },
	level: Levels.Level,
	where: string,
	over: ({ Player }) -> (),
	second: Room.Entry?
)
	local alone = #entries == 1
	if game == "cup" then
		local first = entries[1].who
		Cups.start(entries, level, function()
			return mapOf(where, first)
		end, function(winner)
			over({ winner })
			write()
		end)
		write()
		return
	end
	local setup: Room.Setup = {
		game = game,
		first = entries,
		second = {},
		level = level,
		map = mapOf(where, entries[1].who),
		limit = if alone then nil else Match.WINS,
		title = if alone then `Computer: {level.id}` else `First to {Match.WINS} wins`,
	}
	if game == "duel" then
		setup.first, setup.second = { entries[1] }, { second or entries[2] }
	elseif game == "teams" then
		-- Two friends stand together, against two computers when nobody else is there.
		local robots = {}
		for _, entry in entries do
			table.insert(robots, entry.robot)
		end
		setup.first = team({ entries[1], entries[2] }, robots)
		setup.second = team({ entries[3], entries[4] }, robots)
	else
		setup.limit, setup.title = nil, "Wave 1"
	end
	local room: Room.Room
	room = open(setup, function(side)
		over(if side then room.match.teams[side].people else {})
	end)
end

hall = Hall.new({
	name = function(player)
		return player.DisplayName
	end,
	shy = function(player)
		return if Progress.untaught(player) then `{player.DisplayName} is still in the training.` else nil
	end,
	fit = Cockpit.fit,
	note = note,
	start = function(lobby)
		local entries: { Room.Entry } = {}
		for i, player in lobby.seats do
			entries[i] = { who = player, robot = hall.people[player].robot }
			Progress.chose(player, entries[i].robot)
		end
		play(lobby.mode, entries, Levels.byId[lobby.level], lobby.map, function(winners)
			hall:over(lobby, winners)
		end)
	end,
})

-- Two computers, another pair every time.
local function show()
	local first = randomRobot()
	local second = if first then randomRobot({ first }) else nil
	if first and second then
		open({
			game = "duel",
			first = { { robot = first } },
			second = { { robot = second } },
			level = Levels.usual,
			map = mapOf(Maps.RANDOM, rooms),
			title = "",
		}, function() end, SHOW)
	end
end

local function built(id: unknown): string?
	return if type(id) == "string" and Robots.byId[id] and robotsFolder:FindFirstChild(id) then id else nil
end

-- Every robot has arrived; the games with many of them wait for that.
local function complete(): boolean
	for _, robot in Robots.list do
		if not robotsFolder:FindFirstChild(robot.id) then
			return false
		end
	end
	return true
end

function chooseRemote.OnServerInvoke(
	player: Player,
	mine: unknown,
	against: unknown,
	how: unknown,
	what: unknown,
	where: unknown
): (boolean, string?)
	if type(mine) ~= "string" or not Robots.byId[mine] then
		return false, "Unknown robot"
	elseif against ~= nil and (type(against) ~= "string" or not Robots.byId[against]) then
		return false, "Unknown enemy"
	elseif type(how) ~= "string" or not Levels.byId[how] then
		return false, "Unknown level"
	elseif what ~= nil and (type(what) ~= "string" or not Modes.byId[what]) then
		return false, "Unknown game"
	elseif where ~= nil and not Maps.known(where) then
		return false, "Unknown map"
	end
	-- New players learn first, always in the same place.
	local new = Progress.untaught(player)
	local mode = if type(what) == "string" and not new then what else Modes.usual.id
	local map = if new then Maps.usual.id elseif where then where :: string else Maps.RANDOM
	local foe = built(against or randomRobot({ mine }))
	if not built(mine) or not foe or mode ~= Modes.usual.id and not complete() then
		return false, "This robot is still being built"
	elseif map ~= Maps.RANDOM and not arena.maps:FindFirstChild(map) then
		return false, "This map is still being built"
	elseif not hall.people[player] or inside[player] or not Cockpit.fit(player) then
		return false, WALKED
	elseif hurried(player, "choose", CHOOSE_AGAIN) then
		return false, "One moment"
	end
	local wrong = hall:computer(player, mine)
	if wrong then
		return false, wrong
	end
	Progress.chose(player, mine, how, mode, if new then nil else map)
	play(mode, { { who = player, robot = mine } }, Levels.byId[how], map, function()
		-- The run or the cup is over, and the player is still here. Who got out by themselves wants something else.
		if hall.people[player] and hall:doing(player) == "computer" then
			hall:finish(player)
			player:SetAttribute("MechBack", ((player:GetAttribute("MechBack") :: number?) or 0) + 1)
		end
	end, { robot = foe })
	return true
end

-- What a lobby plays: `{ mode, level, map }`.
local function gameOf(about: unknown): (string?, string?, string?)
	if type(about) ~= "table" then
		return nil, nil, nil
	end
	local mode, level, map = (about :: any)[1], (about :: any)[2], (about :: any)[3]
	return if type(mode) == "string" and Modes.byId[mode] then mode else nil,
		if type(level) == "string" and Levels.byId[level] then level else nil,
		if Maps.known(map) then map else nil
end

type Wish = (player: Player, robot: string, about: unknown) -> string?
local wishes: { [string]: Wish } = {}

local function playerOf(id: unknown): Player?
	return if type(id) == "number" and id == id then Players:GetPlayerByUserId(id) else nil
end

local NOBODY = "This player is not here any more."

function wishes.challenge(player, robot, about)
	local other = playerOf(about)
	if not other then
		return NOBODY
	elseif hurried(player, "asks somebody", ASK_AGAIN) then
		return "One moment"
	end
	return hall:challenge(player, other, robot, workspace:GetServerTimeNow())
end

function wishes.accept(player, robot, about)
	local other = playerOf(about)
	return if other then hall:accept(player, other, robot, workspace:GetServerTimeNow()) else NOBODY
end

function wishes.decline(player, _, about)
	local other = playerOf(about)
	if other then
		hall:decline(player, other, workspace:GetServerTimeNow())
	end
	return nil
end

function wishes.cancel(player)
	hall:cancel(player)
	return nil
end

function wishes.open(player, robot, about)
	local mode, level, map = gameOf(about)
	return hall:open(player, robot, mode, level, map)
end

function wishes.game(player, _, about)
	local mode, level, map = gameOf(about)
	if not mode or not level or not map then
		return "Unknown game"
	end
	return hall:change(player, mode, level, map)
end

function wishes.enter(player, robot, about)
	local other = playerOf(about)
	return if other then hall:enter(player, other, robot) else NOBODY
end

-- Out of the lobby, or out of a cup between two fights. Who drives gets out with the button "Leave".
function wishes.quit(player)
	if not inside[player] then
		hall:finish(player)
		hall:quit(player)
		Cups.leave(player)
	end
	return nil
end

function wishes.ready(player, robot, about)
	if about == true and not complete() then
		return "The robots are still being built."
	end
	return hall:ready(player, robot, about == true)
end

function wishes.robot(player, robot)
	hall:choose(player, robot)
	return nil
end

-- The fight of another player; without one the two computers again.
function wishes.watch(player, _, about)
	local other = playerOf(about)
	local room = if other then inside[other] else nil
	watched[player] = if room then room.id else nil
	return if about ~= nil and not room then "This fight is over." else nil
end

function hallRemote.OnServerInvoke(player: Player, name: unknown, robot: unknown, about: unknown): (boolean, string?)
	local wish = if type(name) == "string" then wishes[name] else nil
	local id = built(robot)
	if not wish then
		return false, "Unknown wish"
	elseif not id then
		return false, "This robot is still being built"
	elseif not hall.people[player] or hurried(player, `wish {name}`, WISH_AGAIN) then
		return false, "One moment"
	end
	local wrong = wish(player, id, about)
	write()
	return wrong == nil, wrong
end

helmRemote.OnServerEvent:Connect(function(player, sent, move, aim, guard)
	local room = inside[player]
	-- "Not a number" fails the comparisons.
	if
		room
		and type(sent) == "number"
		and math.abs(sent) < math.huge
		and typeof(move) == "Vector3"
		and move.Magnitude <= 1.01
	then
		room:helm(player, sent, move * FLAT, aim, guard == true)
	end
end)

commandRemote.OnServerEvent:Connect(function(player, name, wish)
	local room = inside[player]
	local command = if type(name) == "string" then Commands.byName[name] else nil
	if not room or not command or not command.places[room.place] then
		return
	elseif name == "Leave" then
		-- Getting out right after a punch must work, also during the countdown.
		drop(player)
	elseif not hurried(player, if name == "Boost" or name == "Attack" then name else "command", COOLDOWN) then
		-- Whoever holds the punch sends it again and again, and nothing else may get lost by that.
		room:command(player, name, wish)
	end
end)

local function join(player: Player)
	last[player] = {}
	-- On a phone the camera of Roblox would turn with every step to the side, away from the enemy. Only the server may change that.
	player.DevTouchCameraMode = Enum.DevTouchCameraMovementMode.Classic
	hall:join(player, Robots.list[1].id)
	write()
end
Players.PlayerAdded:Connect(join)
for _, player in Players:GetPlayers() do
	join(player)
end
Players.PlayerRemoving:Connect(function(player)
	drop(player)
	Cups.leave(player)
	hall:remove(player)
	watched[player], lessons[player], last[player] = nil, nil, nil
	write()
end)

local sinceWrite = 0
RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt, 0.2)
	-- Where people stand on foot, by the fight they see.
	local crowds: { [string]: { Vector3 } } = {}
	for _, player in Players:GetPlayers() do
		local id = sees(player)
		local crowd = crowds[id] or {}
		crowds[id] = crowd
		local root = not inside[player] and player.Character and player.Character.PrimaryPart
		if root then
			table.insert(crowd, root.Position)
		end
	end
	if not rooms[SHOW] then
		show()
	end
	for id, room in table.clone(rooms) do
		-- Nobody looks: the two computers wait.
		if id ~= SHOW or crowds[id] then
			room:update(dt, crowds[id] or {})
		end
	end

	Cups.update()
	hall:expire(workspace:GetServerTimeNow())
	sinceWrite += dt
	if sinceWrite > WRITES then
		sinceWrite = 0
		write()
	end
end)
