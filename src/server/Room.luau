--!strict
-- One fight: two mechs that face each other, the covers around them, countdown and rounds. Many of them run at the same time
-- in the same arena: on the server a mech is only numbers, and every client shows the fight that its player sees
-- (client/Seen). What a client needs for that lies in a folder in `ReplicatedStorage.MechRooms`:
--   attributes `MechMode` (as in Match), `MechFight`, `MechTitle`, `MechStart`, `MechLevel`
--   `Mech`, twice and new for every round: the attributes of one mech, see Puppet      `Covers/1`...: one cover each
-- `MechFight` is `ready` (the countdown, nobody moves), `lesson` (a training), `on` or `over`.
-- Who fights whom, and what comes after a match, is decided in Hall and Demo.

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
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Field = require(Shared.Mech.Field)
local Fight = require(Shared.Mech.Fight)
local Lessons = require(Shared.Mech.Lessons)
local Levels = require(Shared.Mech.Levels)
local Paints = require(Shared.Mech.Paints)
local Robots = require(Shared.Mech.Robots)

local Room = {}
Room.__index = Room

local SIDES = { -1, 1 }
-- Room around a player who gets out.
local PERSON = 4
-- When nothing is heard from the driver for SILENCE seconds, the mech stops.
local SILENCE = 1
-- A player who does nothing for so long against another player has given up.
local AWAY = 40
-- Nobody moves until the countdown is over.
local COUNT = 3
-- Seconds before the computer attacks: in a duel of computers, and after both got up again.
local START_PAUSE, ROUND_PAUSE = 2.2, Fight.RISE + 1.6
-- The words about a won match stay this much longer than those about a round.
local MATCH_PAUSE = 1.5
-- Whoever leaves later than this has given up the match: the other player gets it.
local GIVES_UP = 15

-- One corner with whoever fights there.
type Place = {
	home: CFrame,
	-- Only for a player.
	cockpit: Cockpit.Cockpit?,
	fighter: Fighter.Fighter,
	state: Instance,
	brain: Brain.Brain,
	-- When the last wishes of its driver came, when they were sent, and when the driver did something.
	heard: number,
	sent: number,
	active: number,
}
export type Entry = { who: Player?, robot: string }
export type Hooks = {
	-- Everybody who sees this fight, and tells one of them what a mech does.
	seen: () -> { Player },
	tell: (player: Player, state: Instance, event: string, ...any) -> (),
	note: (player: Player, text: string) -> (),
	-- The driver has died, has left the game or does nothing: the same as pressing the button that gets out.
	gone: (player: Player) -> (),
	-- The training of this player is over.
	learned: (player: Player) -> (),
	-- A match is decided and the words about it have been read, or two computers are done. The room can be closed.
	over: (winner: Player?) -> (),
}
type Data = {
	id: string,
	folder: Folder,
	match: Match.Match,
	mode: Match.Mode,
	places: { [number]: Place },
	ring: Ring.Ring,
	level: Levels.Level,
	-- The player still learns, and the computer stands still for it.
	training: Lesson.Lesson?,
	hooks: Hooks,
	-- Until then both stand still.
	startAt: number,
	-- When this round began, or will begin.
	begun: number,
	-- When the round is over: the time the next one begins, and whether the match was decided.
	againAt: number?,
	decided: boolean,
	winner: Player?,
}
export type Room = typeof(setmetatable({} :: Data, Room))

local folder = Instance.new("Folder")
folder.Name = "MechRooms"
folder.Parent = ReplicatedStorage

local function publish(self: Room, name: string, value: any)
	self.folder:SetAttribute(name, value)
end

-- The player's own, or for the computer any that can be bought, so that one sees what there is. On the hardest level it is
-- golden. Two equal robots never look the same against the computer.
local function paintOf(self: Room, side: number): string
	local corner, other = self.match.corners[side], self.match.corners[-side]
	if corner.who then
		return Progress.paint(corner.who, corner.robot)
	elseif self.mode == "solo" and self.level.id == "Extreme" then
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

-- Every player in the room gets what this round was worth.
local function reward(self: Room, winner: number)
	for side, place in self.places do
		local corner, other = self.match.corners[side], self.match.corners[-side]
		local foe = self.places[-side].fighter
		local won = side == winner
		if corner.who and place.cockpit and place.cockpit.driver then
			Progress.fought(corner.who, corner.robot, {
				level = if self.mode == "solo" then self.level.id else nil,
				won = won,
				match = won and self.decided,
				share = if won then 1 else 1 - foe.health / foe.robot.health,
			}, other.who)
		end
	end
	if self.decided then
		Progress.met(self.match.corners[-1].who, self.match.corners[1].who)
	end
end

-- The round has ended with `winner` on its feet.
local function finish(self: Room, winner: number, title: string)
	local fighter = self.places[winner].fighter
	for _, place in self.places do
		-- What still flies or burns changes nothing any more.
		place.fighter.counts = false
	end
	self.againAt = Clock.now() + Fight.DOWN + (if self.decided then MATCH_PAUSE else 0)
	fighter.wins = self.match.corners[winner].wins
	fighter:after(function()
		fighter:rest()
		fighter.cheer = not fighter.down
		fighter:publish()
	end)
	publish(self, "MechTitle", title)
	publish(self, "MechFight", "over")
end

local function knockedOut(self: Room, side: number)
	if self.againAt then
		return
	end
	local best = self.match.corners[-side]
	self.decided = self.match:won(-side)
	self.winner = if self.decided then best.who else nil
	reward(self, -side)
	finish(self, -side, if self.decided and best.who then `{best.who.DisplayName} wins the match` else "")
end

local function build(self: Room, side: number): (Fighter.Fighter, Instance)
	local corner = self.match.corners[side]
	local home = self.places[side].home
	local state = Instance.new("Folder")
	state.Name = "Mech"
	state:SetAttribute("Robot", corner.robot)
	state:SetAttribute("Paint", paintOf(self, side))
	state:SetAttribute("Side", side)
	local fighter = Fighter.new(state, Robots.byId[corner.robot], home, self.ring)
	fighter.wins = corner.wins
	function fighter.onDown()
		knockedOut(self, side)
	end
	function fighter.tell(event: string, ...)
		for _, player in self.hooks.seen() do
			self.hooks.tell(player, state, event, ...)
		end
	end
	return fighter, state
end

-- Puts two new mechs into their corners, with their drivers. `title` stands over the countdown.
local function stage(self: Room, title: string)
	local people = self.mode ~= "duel"
	self.againAt, self.decided = nil, false
	self.ring:reset()
	self.startAt = if people and not self.training then Clock.now() + COUNT else 0
	self.begun = if self.startAt > 0 then self.startAt else Clock.now()
	local old = {}
	for side, place in self.places do
		table.insert(old, place.state)
		place.fighter, place.state = build(self, side)
	end
	for side, place in self.places do
		local fighter = place.fighter
		fighter.foe = self.places[-side].fighter
		fighter.driven, fighter.counts = true, true
		place.brain = Brain.new(fighter, fighter.foe, self.level)
		place.brain:pause(if people then COUNT else START_PAUSE)
		place.heard, place.sent = os.clock(), 0
		local who = self.match.corners[side].who
		if who and place.cockpit then
			place.cockpit:put(place.state, place.home, fighter.robot)
			if place.cockpit.driver ~= who then
				place.cockpit:enter(who)
				place.active = self.startAt
			end
			Funnel.reach(who, "First fight")
		end
		fighter:revive()
		if who and self.training then
			self.training:use(fighter, fighter.foe)
		end
	end
	for _, each in old do
		if each then
			each:Destroy()
		end
	end
	for _, place in self.places do
		place.state.Parent = self.folder
	end
	publish(self, "MechTitle", title)
	publish(self, "MechStart", self.begun)
	publish(self, "MechFight", if self.training then "lesson" elseif people then "ready" else "on")
end

-- Both up again where they are.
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

-- Begins at once. Everybody in it must be able to get into a mech. `lesson` is for a player who still learns.
function Room.new(
	id: string,
	arena: Arena.Arena,
	first: Entry,
	second: Entry,
	level: Levels.Level,
	lesson: Lesson.Lesson?,
	hooks: Hooks
): Room
	local own = Instance.new("Folder")
	own.Name = id
	local covers = Instance.new("Folder")
	covers.Name = "Covers"
	covers.Parent = own
	local ring = Ring.new(arena.at, function(index, share, standing, from)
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

	local match = Match.new(first, second)
	local self = setmetatable(
		{
			id = id,
			folder = own,
			match = match,
			mode = match:mode(),
			places = {},
			ring = ring,
			level = level,
			training = lesson,
			hooks = hooks,
			startAt = 0,
			begun = 0,
			againAt = nil :: number?,
			decided = false,
			winner = nil :: Player?,
		} :: Data,
		Room
	)
	for i, side in SIDES do
		local place = { home = arena.homes[i], heard = 0, sent = 0, active = 0 } :: any
		if match.corners[side].who then
			place.cockpit = Cockpit.new(function()
				return place.fighter.pilot:rest(ring.field),
					function(spot)
						return Field.open(ring.field, spot, PERSON, ring.field.wall - PERSON)
					end
			end, hooks.gone)
		end
		self.places[side] = place
	end
	publish(self, "MechMode", self.mode)
	publish(self, "MechLevel", if self.mode == "solo" then level.id else nil)
	stage(
		self,
		if self.mode == "solo"
			then `Computer: {level.id}`
			elseif self.mode == "versus" then `First to {Match.WINS} wins`
			else ""
	)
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

-- This player gets out. True when nobody is left and the room can be closed.
function Room.leave(self: Room, player: Player): boolean
	local side = self.match:sideOf(player)
	local place = if side then self.places[side] else nil
	if not side or not place or not place.cockpit or place.cockpit.driver ~= player then
		return false
	end
	local other = self.places[-side]
	local stays = other.cockpit and other.cockpit.driver
	if not stays then
		return true
	end
	place.cockpit:leave()
	if not self.decided then
		local corner = self.match.corners[-side]
		local rounds = self.match.corners[side].wins + corner.wins
		local given = rounds > 0 or (self.startAt == 0 and Clock.now() - self.begun > GIVES_UP)
		if given then
			Progress.fought(stays, corner.robot, { match = true, share = 0 }, player)
			Progress.met(stays, player)
		end
		self.decided, self.winner, self.startAt = true, if given then stays else nil, 0
		place.fighter:fall()
		place.fighter:publish()
		finish(self, -side, `{player.DisplayName} left`)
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
	for _, corner in self.match.corners do
		local who = corner.who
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
	if self.mode == "solo" then
		getUp(self)
	elseif self.mode == "duel" or self.decided then
		self.againAt = nil
		self.hooks.over(self.winner)
	else
		local corners = self.match.corners
		stage(self, if self.match:last() then "Last round" else `Round {corners[-1].wins + corners[1].wins + 1}`)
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
		for side, place in self.places do
			local who = self.match.corners[side].who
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
			if self.mode == "versus" and not self.againAt and now - place.active > AWAY then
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
	local order = if math.random() < 0.5 then { -1, 1 } else { 1, -1 }
	local a, b = self.places[-1].fighter, self.places[1].fighter
	local apart = Fight.apart(a.robot, b.robot)
	for _, side in order do
		local fighter = self.places[side].fighter
		fighter:update(dt)
		fighter.pilot:apart(self.places[-side].fighter.pilot.position, apart)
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
	local side = self.match:sideOf(player)
	local place = if side then self.places[side] else nil
	return if place and place.cockpit and place.cockpit.driver == player then place else nil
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
