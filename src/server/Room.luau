--!strict
-- One fight: the mechs on both sides, the covers around them, countdown, rounds or waves. Many of them run at the same time
-- in the same arena: on the server a mech is only numbers, and every client shows the fight that its player sees
-- (client/Seen). What a client needs for that lies in a folder in `ReplicatedStorage.MechRooms`:
--   attributes `MechMap` (as in Maps), `MechGame` (as in Modes), `MechPlace` (as in Commands), `MechFight`, `MechTitle`, `MechStart`, `MechLevel`, `MechWave`
--   `Mech`, once for every mech and new for every round: its attributes, see Puppet      `Covers/1`...: one cover each
-- `MechFight` is `ready` (the countdown, nobody moves), `lesson` (a training), `on`, `break` (between two waves) or `over`.
-- Who fights whom, and what comes after a match, is decided in Hall, Cups and Demo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arena = require(script.Parent.Arena)
local Brain = require(script.Parent.Brain)
local Clock = require(script.Parent.Clock)
local Cockpit = require(script.Parent.Cockpit)
local Fighter = require(script.Parent.Fighter)
local Funnel = require(script.Parent.Funnel)
local Lesson = require(script.Parent.Lesson)
local Match = require(script.Parent.Match)
local Progress = require(script.Parent.Progress)
local Ring = require(script.Parent.Ring)
local Waves = require(script.Parent.Waves)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Commands = require(Shared.Demo.Commands)
local Field = require(Shared.Mech.Field)
local Fight = require(Shared.Mech.Fight)
local Lessons = require(Shared.Mech.Lessons)
local Levels = require(Shared.Mech.Levels)
local Paints = require(Shared.Mech.Paints)
local Maps = require(Shared.Arena.Maps)
local Plan = require(Shared.Arena.Plan)
local Robots = require(Shared.Mech.Robots)

local Room = {}
Room.__index = Room

-- Room around a player who gets out.
local PERSON = 4
-- When nothing is heard from the driver for SILENCE seconds, the mech stops.
local SILENCE = 1
-- A player who does nothing for so long while others wait for them has given up.
local AWAY = 40
-- Nobody moves until the countdown is over.
local COUNT = 3
-- Seconds before the computer attacks: in a duel of computers, and after all got up again.
local START_PAUSE, ROUND_PAUSE = 2.2, Fight.RISE + 1.6
-- Between two waves, and until the new ones attack.
local BREAK, WAVE_PAUSE = 4, 1.2
-- The words about a won match stay this much longer than those about a round.
local MATCH_PAUSE = 1.5
-- Whoever leaves later than this has given up the match: the other player gets it.
local GIVES_UP = 15
-- Players and their friends stand on this side in the waves, the enemies on the other one.
local FRIENDS, ENEMIES = -1, 1

-- One mech with whoever fights in it.
type Place = {
	side: number,
	home: CFrame,
	-- A player, or nil for the computer, which plays as well as `level`.
	who: Player?,
	robot: string,
	level: Levels.Level,
	-- Of the computer: the same one in every round, and with which share of the usual health.
	paint: string?,
	most: number,
	-- Only for a player.
	cockpit: Cockpit.Cockpit?,
	fighter: Fighter.Fighter,
	state: Instance?,
	brain: Brain.Brain,
	-- When the last wishes of its driver came, when they were sent, and when the driver did something.
	heard: number,
	sent: number,
	active: number,
}
export type Entry = { who: Player?, robot: string, paint: string? }
export type Setup = {
	-- As in Modes.
	game: string,
	-- In the waves there is only the first one.
	first: { Entry },
	second: { Entry },
	-- How good the computer is.
	level: Levels.Level,
	-- Where it is.
	map: Maps.Map,
	-- Rounds that win it; without a number it goes on until the player has had enough.
	limit: number?,
	-- Over the first countdown.
	title: string,
	-- For a player who still learns.
	lesson: Lesson.Lesson?,
}
export type Hooks = {
	-- Everybody who sees this fight, and tells one of them what a mech does.
	seen: () -> { Player },
	tell: (player: Player, state: Instance, event: string, ...any) -> (),
	note: (player: Player, text: string) -> (),
	-- The driver has died, has left the game or does nothing: the same as pressing the button that gets out.
	gone: (player: Player) -> (),
	-- The training of this player is over.
	learned: (player: Player) -> (),
	-- It is decided and the words about it have been read. The room can be closed. `side` has won, nil when nobody has.
	over: (side: number?) -> (),
}
type Data = {
	id: string,
	folder: Folder,
	game: string,
	match: Match.Match,
	mode: Match.Mode,
	-- What its players can press, see Commands.
	place: Commands.Place,
	places: { Place },
	arena: Arena.Arena,
	ring: Ring.Ring,
	level: Levels.Level,
	wave: number,
	-- The player still learns, and the computer stands still for it.
	training: Lesson.Lesson?,
	hooks: Hooks,
	-- Until then all stand still.
	startAt: number,
	-- When this round began, or will begin.
	begun: number,
	-- When the round is over: the time the next one begins, and whether everything was decided, and for whom.
	againAt: number?,
	decided: boolean,
	winner: number?,
}
export type Room = typeof(setmetatable({} :: Data, Room))

local folder = Instance.new("Folder")
folder.Name = "MechRooms"
folder.Parent = ReplicatedStorage

local function publish(self: Room, name: string, value: any)
	self.folder:SetAttribute(name, value)
end

local function driving(place: Place): Player?
	return place.cockpit and place.cockpit.driver
end

-- The player's own, or for the computer any that can be bought, so that one sees what there is. On the hardest level the
-- enemies are golden. A computer never looks the same as another one of its kind.
local function paintOf(self: Room, place: Place): string
	if place.who then
		return Progress.paint(place.who, place.robot)
	elseif place.paint then
		return place.paint
	elseif self.mode == "solo" and self.level.id == "Extreme" and place.side == ENEMIES and self.game ~= "waves" then
		return "Gold"
	end
	local taken = {}
	for _, other in self.places do
		if other ~= place and other.robot == place.robot and other.state then
			taken[other.state:GetAttribute("Paint") :: string] = true
		end
	end
	local free = {}
	for _, paint in Paints.lists[place.robot] do
		if not paint.wins and not taken[paint.id] then
			table.insert(free, paint.id)
		end
	end
	return if #free > 0 then free[math.random(#free)] else Paints.USUAL
end

-- Every player gets what this round was worth.
local function reward(self: Room, winner: number)
	local teams = self.match.teams
	for _, place in self.places do
		local who = driving(place)
		if who then
			local left, full = 0, 0
			for _, foe in place.fighter.foes do
				left += foe.health
				full += foe.full
			end
			local won = place.side == winner
			local rivals = teams[-place.side].people
			Progress.fought(who, place.robot, {
				game = self.game,
				level = if #rivals == 0 then self.level.id else nil,
				won = won,
				match = won and self.decided,
				share = if won then 1 else 1 - left / math.max(full, 1),
			}, rivals)
		end
	end
	if self.decided then
		for _, one in teams[-1].people do
			for _, other in teams[1].people do
				Progress.met(one, other)
			end
		end
	end
end

-- The round has ended, and side `winner` is on its feet.
local function finish(self: Room, winner: number, title: string)
	self.againAt = Clock.now() + Fight.DOWN + (if self.decided then MATCH_PAUSE else 0)
	for _, place in self.places do
		local fighter = place.fighter
		-- What still flies or burns changes nothing any more.
		fighter.counts = false
		if place.side == winner then
			fighter.wins = self.match.teams[winner].wins
			fighter:after(function()
				fighter:rest()
				fighter.cheer = not fighter.down
				fighter:publish()
			end)
		end
	end
	publish(self, "MechTitle", title)
	publish(self, "MechFight", "over")
end

-- "Ivo", "Ivo & Ana", or the robot of a computer.
local function names(self: Room, side: number): string
	local list = {}
	for _, who in self.match.teams[side].people do
		table.insert(list, who.DisplayName)
	end
	if #list == 0 then
		for _, place in self.places do
			if place.side == side then
				table.insert(list, Robots.byId[place.robot].name)
			end
		end
	end
	return table.concat(list, " & ")
end

local function verb(self: Room, side: number): string
	return if #self.match.teams[side].people > 1 then "win" else "wins"
end

-- All enemies of this wave are down.
local function survived(self: Room)
	self.againAt = Clock.now() + BREAK
	for _, place in self.places do
		place.fighter.counts = false
		if place.side == FRIENDS and place.who then
			place.fighter:mend(Waves.HEALS, Waves.BACK)
		end
		local who = driving(place)
		if who then
			Progress.fought(who, place.robot, {
				game = "waves",
				wave = self.wave,
				boss = Waves.boss(self.wave),
				won = true,
				share = 1,
			}, {})
		end
	end
	publish(self, "MechFight", "break")
end

local function knockedOut(self: Room, side: number)
	if self.againAt then
		return
	end
	for _, place in self.places do
		if place.side == side and not place.fighter.down then
			return
		end
	end
	if self.game == "waves" then
		if side == ENEMIES then
			survived(self)
		else
			self.decided = true
			finish(self, ENEMIES, "")
		end
		return
	end
	local winner = -side
	self.decided = self.match:won(winner)
	self.winner = if self.decided then winner else nil
	reward(self, winner)
	finish(self, winner, if self.decided then `{names(self, winner)} {verb(self, winner)} the match` else "")
end

-- A new mech for this place. It is not in the folder yet.
local function build(self: Room, place: Place)
	local state = Instance.new("Folder")
	state.Name = "Mech"
	local paint = paintOf(self, place)
	if not place.who then
		place.paint = paint
	end
	state:SetAttribute("Robot", place.robot)
	state:SetAttribute("Paint", paint)
	state:SetAttribute("Side", place.side)
	local fighter = Fighter.new(state, Robots.byId[place.robot], place.home, self.ring, place.most)
	fighter.wins = self.match.teams[place.side].wins
	function fighter.onDown()
		knockedOut(self, place.side)
	end
	function fighter.tell(event: string, ...)
		for _, player in self.hooks.seen() do
			self.hooks.tell(player, state, event, ...)
		end
	end
	place.fighter, place.state = fighter, state
end

-- Everybody knows the enemies and the friends that are there now.
local function link(self: Room)
	for _, place in self.places do
		local fighter = place.fighter
		fighter.foes, fighter.mates = {}, {}
		for _, other in self.places do
			if other.side ~= place.side then
				table.insert(fighter.foes, other.fighter)
			elseif other ~= place then
				table.insert(fighter.mates, other.fighter)
			end
		end
	end
end

-- The driver gets into the new mech, and it can fight. The computer waits for `pause` seconds.
local function arm(self: Room, place: Place, pause: number)
	local fighter = place.fighter
	fighter.driven, fighter.counts = true, true
	place.brain = Brain.new(fighter, place.level)
	place.brain:pause(pause)
	place.heard, place.sent = os.clock(), 0
	local who = place.who
	if who and place.cockpit then
		place.cockpit:put(place.state :: Instance, place.home, fighter.robot)
		if place.cockpit.driver ~= who then
			place.cockpit:enter(who)
			place.active = self.startAt
		end
		Funnel.reach(who, "First fight")
	end
	fighter:revive()
end

-- Puts new mechs into all places, with their drivers. `title` stands over the countdown.
local function stage(self: Room, title: string)
	local people = self.mode ~= "duel"
	self.againAt, self.decided = nil, false
	self.ring:reset()
	self.startAt = if people and not self.training then Clock.now() + COUNT else 0
	self.begun = if self.startAt > 0 then self.startAt else Clock.now()
	local old = {}
	for _, place in self.places do
		if place.state then
			table.insert(old, place.state)
		end
		build(self, place)
	end
	link(self)
	for _, place in self.places do
		arm(self, place, if people then COUNT else START_PAUSE)
		if place.who and self.training then
			self.training:use(place.fighter, place.fighter.foes[1])
		end
	end
	for _, each in old do
		each:Destroy()
	end
	for _, place in self.places do
		(place.state :: Instance).Parent = self.folder
	end
	publish(self, "MechTitle", title)
	publish(self, "MechStart", self.begun)
	publish(self, "MechFight", if self.training then "lesson" elseif people then "ready" else "on")
end

-- All up again where they are.
local function getUp(self: Room)
	self.againAt = nil
	self.ring:reset()
	for _, place in self.places do
		place.fighter.counts = true
		place.fighter:revive()
		place.brain:pause(ROUND_PAUSE)
	end
	publish(self, "MechTitle", "")
	publish(self, "MechStart", Clock.now())
	publish(self, "MechFight", "on")
end

local function newPlace(self: Room, side: number, home: CFrame, entry: Entry, level: Levels.Level, most: number)
	local place = {
		side = side,
		home = home,
		who = entry.who,
		robot = entry.robot,
		level = level,
		paint = entry.paint,
		most = most,
		heard = 0,
		sent = 0,
		active = 0,
	} :: any
	if entry.who then
		local field = self.ring.field
		place.cockpit = Cockpit.new(function()
			return place.fighter.pilot:rest(field),
				function(spot)
					return Field.open(field, spot, PERSON, field.wall - PERSON)
				end
		end, self.hooks.gone)
	end
	table.insert(self.places, place)
end

-- Places for the enemies of the next wave, instead of those of the last one.
local function call(self: Room)
	self.wave += 1
	publish(self, "MechWave", self.wave)
	local taken = {}
	for i = #self.places, 1, -1 do
		local place = self.places[i]
		if place.side == ENEMIES then
			if place.state then
				place.state:Destroy()
			end
			table.remove(self.places, i)
		else
			table.insert(taken, if place.state then place.fighter.pilot.position else place.home.Position)
		end
	end
	local field = self.ring.field
	local foes = Waves.foes(self.wave, #self.match.teams[FRIENDS].people)
	for i, spot in Waves.places(field, taken, #foes) do
		local foe = foes[i]
		local entry = { robot = foe.robot, paint = if foe.gold then "Gold" else nil }
		newPlace(self, ENEMIES, CFrame.lookAt(spot, field.center), entry, foe.level, foe.most)
	end
end

local function attack(self: Room)
	self.againAt = nil
	call(self)
	for _, place in self.places do
		if place.side == ENEMIES then
			build(self, place);
			(place.state :: Instance):SetAttribute("Arrives", true)
		else
			place.fighter.counts = true
		end
	end
	link(self)
	for _, place in self.places do
		if place.side == ENEMIES then
			arm(self, place, WAVE_PAUSE);
			(place.state :: Instance).Parent = self.folder
		end
	end
	publish(self, "MechTitle", if Waves.boss(self.wave) then "Boss wave" else `Wave {self.wave}`)
	publish(self, "MechFight", "on")
end

-- Begins at once. All players in it must be able to get into a mech.
function Room.new(id: string, arena: Arena.Arena, setup: Setup, hooks: Hooks): Room
	local own = Instance.new("Folder")
	own.Name = id
	local covers = Instance.new("Folder")
	covers.Name = "Covers"
	covers.Parent = own
	local ring = Ring.new(arena.at, setup.map, function(index, share, standing, from)
		local state = covers:FindFirstChild(tostring(index)) :: Instance
		state:SetAttribute("From", from)
		state:SetAttribute("Health", share)
		state:SetAttribute("Standing", standing)
	end)
	for i in ring.covers do
		local state = Instance.new("Folder")
		state.Name = tostring(i)
		state:SetAttribute("Health", 1)
		state:SetAttribute("Standing", true)
		state.Parent = covers
	end

	local sides = { [-1] = setup.first, [1] = setup.second }
	local people = { [-1] = {}, [1] = {} }
	for side, entries in sides do
		for _, entry in entries do
			if entry.who then
				table.insert(people[side], entry.who)
			end
		end
	end
	local match = Match.new(people[-1], people[1], setup.limit)
	local mode = match:mode()
	-- Where something can get lost by it, no single key opens the choice.
	local loose = mode == "solo" and not setup.limit and setup.game ~= "waves"
	local self = setmetatable(
		{
			id = id,
			folder = own,
			game = setup.game,
			match = match,
			mode = mode,
			place = if loose then "alone" else "inside",
			places = {},
			arena = arena,
			ring = ring,
			level = setup.level,
			wave = 0,
			training = setup.lesson,
			hooks = hooks,
			startAt = 0,
			begun = 0,
			againAt = nil :: number?,
			decided = false,
			winner = nil :: number?,
		} :: Data,
		Room
	)
	for _, side in { -1, 1 } do
		for i, entry in sides[side] do
			newPlace(self, side, arena.at * Plan.home(side, i, #sides[side]), entry, setup.level, 1)
		end
	end
	if setup.game == "waves" then
		call(self)
	end
	publish(self, "MechMap", setup.map.id)
	publish(self, "MechGame", setup.game)
	publish(self, "MechPlace", self.place)
	publish(self, "MechLevel", if mode == "solo" and setup.game ~= "waves" then setup.level.id else nil)
	stage(self, setup.title)
	own.Parent = folder
	return self
end

-- Gets everybody out and takes the fight away from the clients.
function Room.close(self: Room)
	for _, place in self.places do
		if place.cockpit then
			place.cockpit:close()
		end
	end
	self.folder:Destroy()
end

-- Nobody is left on the side of `player`, who gets out of this match: it belongs to the others.
local function giveUp(self: Room, place: Place, player: Player)
	local teams = self.match.teams
	local rounds = self.match:played()
	local given = rounds > 0 or (self.startAt == 0 and Clock.now() - self.begun > GIVES_UP)
	for _, other in self.places do
		local stays = other.side ~= place.side and driving(other)
		if stays and given then
			Progress.fought(stays, other.robot, { game = self.game, match = true, share = 0 }, { player })
			Progress.met(stays, player)
		end
	end
	-- In a cup somebody has to go on.
	local wins = (given or self.game == "cup") and #teams[-place.side].people > 0
	self.decided, self.winner, self.startAt = true, if wins then -place.side else nil, 0
	place.fighter:fall()
	place.fighter:publish()
	finish(self, -place.side, `{player.DisplayName} left`)
end

-- This player gets out. True when no player is left and the room can be closed.
function Room.leave(self: Room, player: Player): boolean
	local mine: Place?
	local others = 0
	for _, place in self.places do
		local who = driving(place)
		if who == player then
			mine = place
		elseif who then
			others += 1
		end
	end
	if not mine or not mine.cockpit then
		return false
	elseif others == 0 then
		return true
	end
	mine.cockpit:leave()
	if not self.decided then
		if self.game == "teams" then
			-- The computer drives on.
			mine.cockpit:close()
			mine.cockpit, mine.who = nil, nil
			mine.paint = (mine.state :: Instance):GetAttribute("Paint") :: string
			mine.fighter.lag = 0
			self.match:leave(player)
			for _, who in self.hooks.seen() do
				self.hooks.note(who, `{player.DisplayName} left. The computer drives on.`)
			end
		elseif self.game == "waves" then
			mine.who = nil
			mine.fighter:fall()
			mine.fighter:publish()
			self.match:leave(player)
			knockedOut(self, mine.side)
		else
			giveUp(self, mine, player)
		end
	end
	return false
end

-- The training is over, or the player has had enough of it. From where they stand the first real fight begins.
local function graduate(self: Room, player: Player, skipped: boolean)
	local lesson = self.training
	if not lesson then
		return
	end
	self.training = nil
	lesson:finish()
	if skipped then
		Funnel.skipped(player)
	else
		Funnel.reach(player, "Training done")
	end
	self.hooks.learned(player)
	self.startAt = Clock.now() + COUNT
	self.begun = self.startAt
	for _, place in self.places do
		place.brain:pause(COUNT)
	end
	publish(self, "MechTitle", "Now for real!")
	publish(self, "MechStart", self.begun)
	publish(self, "MechFight", "ready")
end

local function teach(self: Room, lesson: Lesson.Lesson)
	for _, place in self.places do
		local who = place.who
		if who then
			local before = lesson.step
			local finished = lesson:update()
			if lesson.step > before and not lesson.missed then
				Funnel.reach(who, `Learned {Lessons.list[before].id}`)
			end
			if finished then
				graduate(self, who, false)
			else
				who:SetAttribute("MechLesson", lesson:shown())
			end
		end
	end
end

local function goOn(self: Room)
	if self.decided or self.mode == "duel" then
		self.againAt = nil
		self.hooks.over(self.winner)
	elseif self.game == "waves" then
		attack(self)
	elseif not self.match.limit then
		getUp(self)
	else
		stage(self, if self.match:last() then "Last round" else `Round {self.match:played() + 1}`)
	end
end

-- Call it every frame. `bodies` is where people stand who see this fight: a cover never comes up under them.
function Room.update(self: Room, dt: number, bodies: { Vector3 })
	local now = Clock.now()
	if now < self.startAt then
		for _, place in self.places do
			place.fighter:rest()
		end
	elseif self.startAt > 0 then
		self.startAt = 0
		publish(self, "MechFight", "on")
	else
		for _, place in self.places do
			local who = place.who
			if not who then
				-- In the training Lesson moves it.
				if not self.training then
					place.brain:update(dt)
				end
				continue
			end
			if os.clock() - place.heard > SILENCE then
				place.fighter.move, place.fighter.wantsGuard = Vector3.zero, false
			end
			if self.againAt or place.fighter.down then
				-- Nothing to do right now.
				place.active = now
			elseif self.mode == "versus" and now - place.active > AWAY then
				self.hooks.note(who, "You were away, so you are out of the fight.")
				self.hooks.gone(who)
				return
			end
		end
	end
	if self.training and not self.againAt then
		teach(self, self.training)
	end

	-- Not always the same one first: of two blows in the same moment the first one counts.
	local order = table.clone(self.places)
	for i = #order, 2, -1 do
		local k = math.random(i)
		order[i], order[k] = order[k], order[i]
	end
	for _, place in order do
		local fighter = place.fighter
		fighter:update(dt)
		for _, other in order do
			if other ~= place then
				local apart = Fight.apart(fighter.robot, other.fighter.robot)
				fighter.pilot:apart(other.fighter.pilot.position, apart)
			end
		end
	end
	for _, place in self.places do
		local pilot = place.fighter.pilot
		if place.cockpit then
			place.cockpit:move(pilot:root())
		end
		table.insert(bodies, pilot.position)
	end
	self.ring:update(bodies)
	if self.againAt and now >= self.againAt then
		goOn(self)
	end
end

-- The mech that this player drives, when it can be told something now.
local function placeOf(self: Room, player: Player): Place?
	for _, place in self.places do
		if driving(place) == player then
			return place
		end
	end
	return nil
end

-- What the driver holds, see Drive on the client. Nothing in it is trusted.
function Room.helm(self: Room, player: Player, sent: number, move: Vector3, aim: unknown, guard: boolean)
	local place = placeOf(self, player)
	local clock = os.clock()
	-- One that was overtaken on the way is too old.
	if not place or clock - place.heard < 1 / 90 or sent < place.sent then
		return
	end
	place.heard, place.sent = clock, sent
	local fighter = place.fighter
	fighter.lag += (math.clamp(workspace:GetServerTimeNow() - sent, 0, 1) - fighter.lag) * 0.2
	if Clock.now() < self.startAt then
		return
	end
	fighter.move = move
	fighter.wantsGuard = guard
	fighter:aimAt(aim)
	if move.Magnitude > 0.1 or guard then
		place.active = Clock.now()
	end
end

-- Never waits for a shot that is charging: by then the driver has long looked elsewhere.
local AT_ONCE = { Boost = true }

type Action = (self: Room, fighter: Fighter.Fighter, player: Player, wish: unknown) -> ()
local actions: { [string]: Action } = {}

function actions.Cannon(_, fighter)
	fighter:setCannon(not fighter.cannon)
end

-- With the weapon that is out.
function actions.Attack(_, fighter, _, wish)
	if fighter.cannon then
		if fighter:aimAt(wish) then
			fighter:fire()
		end
	else
		fighter:aimAt(wish)
		fighter:hit()
	end
end

function actions.Power(_, fighter, _, wish)
	fighter:aimAt(wish)
	fighter:special()
end

function actions.Boost(_, fighter, _, wish)
	fighter:dodge(wish)
end

function actions.Skip(self, _, player)
	graduate(self, player, true)
end

-- A button of Commands.
function Room.command(self: Room, player: Player, name: string, wish: unknown)
	local place, act = placeOf(self, player), actions[name]
	if not place or not act or Clock.now() < self.startAt then
		return
	end
	place.active = Clock.now()
	local fighter = place.fighter
	if AT_ONCE[name] then
		act(self, fighter, player, wish)
		fighter:publish()
		return
	elseif name == "Attack" and fighter.later and fighter:charging() then
		-- The next shot of whoever holds the button must not push out what was asked for meanwhile.
		return
	end
	fighter:after(function()
		-- It may have waited for the shot, and the mech is gone or somebody has got out.
		if place.fighter == fighter and placeOf(self, player) == place then
			act(self, fighter, player, wish)
			fighter:publish()
		end
	end)
end

return Room
