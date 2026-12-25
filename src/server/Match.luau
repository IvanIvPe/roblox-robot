--!strict
-- Who fights whom: two corners, and a line of players who wait for one. Only the rules: no instances and no time, so that
-- MatchCheck can play through them in a moment. Demo asks here what comes next and puts it into the arena.
--   off      nobody fights                         solo     one player against the computer
--   duel     the computer has both                 versus   two players; the first to WINS rounds wins the match
-- A second player takes the place of the computer at once. After a match the loser goes to the end of the line and the
-- first one there comes in; with nobody in the line the same two fight again.
-- While `shut` is true a player alone against the computer is left alone (the first fight of a new player): others wait.

local Match = {}
Match.__index = Match

-- Rounds that decide a match between players.
local WINS = 2
Match.WINS = WINS

export type Mode = "off" | "duel" | "solo" | "versus"
-- A player; in MatchCheck a name.
type Who = any
-- `who` nil is the computer. `streak`: matches won one after the other.
export type Corner = { who: Who?, robot: string, wins: number, streak: number }
type Waiting = { who: Who, robot: string }
type Data = {
	-- By side: -1 and 1.
	corners: { [number]: Corner },
	line: { Waiting },
	duel: boolean,
	shut: boolean,
	-- Whether somebody can fight right now: is there, alive.
	fit: (who: Who) -> boolean,
}
export type Match = typeof(setmetatable({} :: Data, Match))

local function corner(robot: string, who: Who?): Corner
	return { who = who, robot = robot, wins = 0, streak = 0 }
end

function Match.new(first: string, second: string, fit: (who: Who) -> boolean): Match
	return setmetatable(
		{
			corners = { [-1] = corner(first), [1] = corner(second) },
			line = {},
			duel = false,
			shut = false,
			fit = fit,
		} :: Data,
		Match
	)
end

function Match.mode(self: Match): Mode
	local first, second = self.corners[-1].who ~= nil, self.corners[1].who ~= nil
	return if first and second then "versus" elseif first or second then "solo" elseif self.duel then "duel" else "off"
end

-- The side a player fights on, or nil.
function Match.sideOf(self: Match, who: Who): number?
	for side, each in self.corners do
		if each.who == who then
			return side
		end
	end
	return nil
end

-- The place in the line, 1 is next; or nil.
function Match.placeOf(self: Match, who: Who): number?
	for i, waiting in self.line do
		if waiting.who == who then
			return i
		end
	end
	return nil
end

local function restart(self: Match)
	for _, each in self.corners do
		each.wins = 0
	end
end

-- `who` wants to fight with `robot`. `against` is the robot of the computer, if it comes to that; `side` the corner, if
-- the player stands in front of one. "fight": the corners have changed, both start anew. "line": the player waits.
function Match.ask(self: Match, who: Who, robot: string, against: string, side: number?): "fight" | "line" | "no"
	local mode = self:mode()
	if self:sideOf(who) then
		return "no"
	elseif mode == "versus" or mode == "solo" and self.shut then
		local place = self:placeOf(who)
		if place then
			self.line[place].robot = robot
		else
			table.insert(self.line, { who = who, robot = robot })
		end
		return "line"
	elseif mode == "solo" then
		local free = if self.corners[-1].who then 1 else -1
		self.corners[free] = corner(robot, who)
	else
		local mine = side or -1
		self.duel = false
		self.corners[mine] = corner(robot, who)
		self.corners[-mine] = corner(against)
	end
	restart(self)
	return "fight"
end

-- The first one in the line who can fight now, taken out of it. Who can't keeps the place.
local function nextOne(self: Match): Corner?
	for i, waiting in self.line do
		if self.fit(waiting.who) then
			table.remove(self.line, i)
			return corner(waiting.robot, waiting.who)
		end
	end
	return nil
end

-- The computer makes room for the first one in the line. Returns who that is.
function Match.admit(self: Match): Who?
	local free = if self.corners[-1].who then 1 else -1
	if self:mode() ~= "solo" then
		return nil
	end
	self.shut = false
	local new = nextOne(self)
	if new then
		self.corners[free] = new
		restart(self)
	end
	return if new then new.who else nil
end

-- "fight": somebody else has the corner now, both start anew. "over": nobody fights any more.
function Match.leave(self: Match, who: Who): "fight" | "over" | "line" | nil
	local place = self:placeOf(who)
	if place then
		table.remove(self.line, place)
		return "line"
	end
	local side = self:sideOf(who)
	if not side then
		return nil
	end
	-- Without a next one the computer goes on with the same robot.
	self.corners[side] = nextOne(self) or corner(self.corners[side].robot)
	self.shut = false
	-- After a fight that was shut both corners may be free.
	self:admit()
	restart(self)
	return if self:mode() == "off" then "over" else "fight"
end

-- Side `side` has won a round. True when that decides the match.
function Match.won(self: Match, side: number): boolean
	local best = self.corners[side]
	best.wins += 1
	if self:mode() ~= "versus" or best.wins < WINS then
		return false
	end
	best.streak += 1
	self.corners[-side].streak = 0
	return true
end

-- After a decided match: who fights now. Returns whoever had to make room.
function Match.turn(self: Match): Who?
	local loser = if self.corners[-1].wins > self.corners[1].wins then 1 else -1
	local old = self.corners[loser]
	local new = nextOne(self)
	if new then
		self.corners[loser] = new
		table.insert(self.line, { who = old.who, robot = old.robot })
	end
	restart(self)
	return if new then old.who else nil
end

-- The computer has both corners, with two robots.
function Match.watch(self: Match, first: string, second: string)
	self.corners = { [-1] = corner(first), [1] = corner(second) }
	self.duel = true
end

function Match.stop(self: Match)
	self.duel = false
	restart(self)
end

return Match
