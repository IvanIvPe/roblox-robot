--!strict
-- What every player on this server does right now, and how two of them come to fight each other. Only the rules: no
-- instances, and the time is an argument, so that HallCheck can play through them in a moment. Demo puts the fights into
-- the arena.
--   free       on foot or in front of the choice; can be challenged       computer   plays against the computer, nobody comes in
--   lobby      waits in a lobby, alone or with others                     duel       plays with the others of the lobby
-- Whoever plays with another player is in a lobby with them, also after a challenge: when it is over they are back there,
-- and a rematch is one press away. What they play (Modes) and where (Maps) is up to whoever sits on the first seat.
-- What a player asks for returns nil when it was done, or else what is wrong, in words for that player.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Maps = require(Shared.Arena.Maps)
local Levels = require(Shared.Mech.Levels)
local Modes = require(Shared.Mech.Modes)

local Hall = {}
Hall.__index = Hall

-- Seconds for an answer to a challenge, and until the same player may ask again after a no.
Hall.ASK_LASTS = 15
Hall.ASK_AGAIN = 20

export type Doing = "free" | "computer" | "lobby" | "duel"
-- A player; in HallCheck a name.
type Who = any
-- `won`: matches in this lobby. The first seat belongs to whoever opened it. `level` is that of the computers.
export type Lobby = {
	id: number,
	seats: { Who },
	fighting: boolean,
	won: { [Who]: number },
	mode: string,
	level: string,
	-- An id of Maps, or Maps.RANDOM.
	map: string,
}
export type Person = {
	robot: string,
	computer: boolean,
	lobby: Lobby?,
	-- Has pressed FIGHT in the lobby.
	ready: boolean,
	-- Whom this player has challenged, and until when that counts.
	asks: Who?,
	asksUntil: number,
	-- Until when a challenge of somebody is not wanted again.
	refused: { [Who]: number },
}
export type Hooks = {
	name: (who: Who) -> string,
	-- Why this player can't be challenged now, or nil.
	shy: (who: Who) -> string?,
	-- Whether this player can get into a mech right now: is there, alive.
	fit: (who: Who) -> boolean,
	-- Something that a player should know.
	note: (who: Who, text: string) -> (),
	-- They all play now.
	start: (lobby: Lobby) -> (),
}
type Data = { people: { [Who]: Person }, hooks: Hooks, count: number }
export type Hall = typeof(setmetatable({} :: Data, Hall))

local GONE = "This player is not here any more."

function Hall.new(hooks: Hooks): Hall
	return setmetatable({ people = {}, hooks = hooks, count = 0 } :: Data, Hall)
end

function Hall.join(self: Hall, who: Who, robot: string)
	self.people[who] = self.people[who]
		or { robot = robot, computer = false, ready = false, asksUntil = 0, refused = {} } :: Person
end

function Hall.doing(self: Hall, who: Who): Doing
	local person = self.people[who]
	return if person.computer
		then "computer"
		elseif person.lobby then if person.lobby.fighting then "duel" else "lobby"
		else "free"
end

-- Whoever has challenged this player hears why nothing comes of it.
local function dismiss(self: Hall, who: Who)
	for other, person in self.people do
		if person.asks == who then
			person.asks = nil
			self.hooks.note(other, `{self.hooks.name(who)} is busy now.`)
		end
	end
end

-- Out of the lobby. Out of a fight too: that goes on without this player until Demo calls `over`.
function Hall.quit(self: Hall, who: Who)
	local person = self.people[who]
	local lobby = person.lobby
	if not lobby then
		return
	end
	person.lobby, person.ready = nil, false
	table.remove(lobby.seats, table.find(lobby.seats, who))
	lobby.won = {}
	for _, other in lobby.seats do
		self.people[other].ready = false
		if not lobby.fighting then
			self.hooks.note(other, `{self.hooks.name(who)} has left the lobby.`)
		end
	end
end

-- This player is gone from the server.
function Hall.remove(self: Hall, who: Who)
	if not self.people[who] then
		return
	end
	self:quit(who)
	dismiss(self, who)
	self.people[who] = nil
	for _, person in self.people do
		person.refused[who] = nil
	end
end

-- Whether this player can start something new. A lobby with nobody else in it is given up for that.
local function loose(self: Hall, who: Who): string?
	local person = self.people[who]
	local doing = self:doing(who)
	if doing == "computer" or doing == "duel" then
		return "You are in a fight."
	elseif person.lobby and #person.lobby.seats > 1 then
		return "Leave the lobby first."
	elseif not self.hooks.fit(who) then
		return "You can't get in right now."
	end
	return nil
end

local function settle(self: Hall, who: Who)
	self:quit(who)
	self.people[who].asks = nil
end

-- Against the computer. Nobody can disturb that fight until `finish`.
function Hall.computer(self: Hall, who: Who, robot: string): string?
	local wrong = loose(self, who)
	if wrong then
		return wrong
	end
	settle(self, who)
	dismiss(self, who)
	local person = self.people[who]
	person.computer, person.robot = true, robot
	return nil
end

function Hall.finish(self: Hall, who: Who)
	local person = self.people[who]
	if person then
		person.computer = false
	end
end

local function begin(self: Hall, lobby: Lobby)
	lobby.fighting = true
	for _, who in lobby.seats do
		self.people[who].ready = false
	end
	self.hooks.start(lobby)
end

local function newLobby(self: Hall, seats: { Who }): Lobby
	self.count += 1
	local lobby: Lobby = {
		id = self.count,
		seats = seats,
		fighting = false,
		won = {},
		mode = Modes.usual.id,
		level = Levels.usual.id,
		map = Maps.RANDOM,
	}
	for _, who in seats do
		self.people[who].lobby, self.people[who].ready = lobby, false
	end
	return lobby
end

function Hall.accept(self: Hall, who: Who, from: Who, robot: string, now: number): string?
	local mine, other = self.people[who], self.people[from]
	if not other or other.asks ~= who or now >= other.asksUntil then
		return "This challenge is over."
	end
	local wrong = loose(self, who)
	if wrong then
		return wrong
	elseif not self.hooks.fit(from) then
		return `{self.hooks.name(from)} can't get in right now.`
	end
	settle(self, who)
	settle(self, from)
	dismiss(self, who)
	dismiss(self, from)
	mine.robot = robot
	begin(self, newLobby(self, { from, who }))
	return nil
end

-- `who` wants a duel with `whom`. When that one has asked for the same already, they fight at once.
function Hall.challenge(self: Hall, who: Who, whom: Who, robot: string, now: number): string?
	local mine, other = self.people[who], self.people[whom]
	if not other or whom == who then
		return GONE
	end
	local wrong = loose(self, who)
	if wrong then
		return wrong
	elseif other.asks == who and now < other.asksUntil then
		return self:accept(who, whom, robot, now)
	end
	local name = self.hooks.name(whom)
	if self:doing(whom) ~= "free" then
		return `{name} is busy now.`
	end
	local shy = self.hooks.shy(whom)
	if shy then
		return shy
	end
	local wait = (other.refused[who] or 0) - now
	if wait > 0 then
		return `{name} said no. Ask again in {math.ceil(wait)} s.`
	end
	settle(self, who)
	mine.robot, mine.asks, mine.asksUntil = robot, whom, now + Hall.ASK_LASTS
	return nil
end

function Hall.decline(self: Hall, who: Who, from: Who, now: number)
	local other = self.people[from]
	if other and other.asks == who then
		other.asks = nil
		self.people[who].refused[from] = now + Hall.ASK_AGAIN
		self.hooks.note(from, `{self.hooks.name(who)} said no.`)
	end
end

-- Takes the own challenge back.
function Hall.cancel(self: Hall, who: Who)
	self.people[who].asks = nil
end

-- A lobby of one's own for the game `mode`: the others see it and can come in.
function Hall.open(self: Hall, who: Who, robot: string, mode: string?, level: string?, map: string?): string?
	if self:doing(who) == "lobby" then
		return nil
	end
	local wrong = loose(self, who)
	if wrong then
		return wrong
	end
	settle(self, who)
	dismiss(self, who)
	self.people[who].robot = robot
	local lobby = newLobby(self, { who })
	lobby.mode, lobby.level, lobby.map = mode or lobby.mode, level or lobby.level, map or lobby.map
	return nil
end

-- Another game, another level or another map. Then everybody has to press FIGHT again.
function Hall.change(self: Hall, who: Who, mode: string, level: string, map: string): string?
	local lobby = self.people[who].lobby
	if not lobby or lobby.fighting then
		return "This lobby is closed."
	elseif lobby.seats[1] ~= who then
		return `{self.hooks.name(lobby.seats[1])} chooses the game.`
	elseif #lobby.seats > Modes.byId[mode].seats then
		return `Only {Modes.byId[mode].seats} players can play this.`
	end
	if lobby.mode ~= mode or lobby.level ~= level or lobby.map ~= map then
		if lobby.mode ~= mode then
			lobby.won = {}
		end
		lobby.mode, lobby.level, lobby.map = mode, level, map
		for _, each in lobby.seats do
			self.people[each].ready = false
		end
	end
	return nil
end

-- Into the lobby where `host` waits.
function Hall.enter(self: Hall, who: Who, host: Who, robot: string): string?
	local mine, other = self.people[who], self.people[host]
	local lobby = other and other.lobby
	if not lobby or who == host then
		return "This lobby is closed."
	elseif mine.lobby == lobby then
		return nil
	elseif #lobby.seats >= Modes.byId[lobby.mode].seats then
		return "This lobby is full."
	elseif lobby.fighting then
		return "They are playing now. Try again later."
	end
	local wrong = loose(self, who)
	if wrong then
		return wrong
	end
	settle(self, who)
	dismiss(self, who)
	mine.robot, mine.lobby, mine.ready = robot, lobby, false
	table.insert(lobby.seats, who)
	for _, each in lobby.seats do
		if each ~= who then
			self.hooks.note(each, `{self.hooks.name(who)} is in your lobby.`)
		end
	end
	return nil
end

-- Another robot. In a lobby one has to press FIGHT again after that.
function Hall.choose(self: Hall, who: Who, robot: string)
	local person = self.people[who]
	local lobby = person.lobby
	if person.robot ~= robot and not (lobby and lobby.fighting) then
		person.robot, person.ready = robot, false
	end
end

-- The big button in the lobby. When all have pressed it, the fight begins.
function Hall.ready(self: Hall, who: Who, robot: string, on: boolean): string?
	local person = self.people[who]
	local lobby = person.lobby
	if not lobby or lobby.fighting then
		return "This lobby is closed."
	elseif not self.hooks.fit(who) then
		return "You can't get in right now."
	end
	person.robot, person.ready = robot, on
	if not on or #lobby.seats < Modes.byId[lobby.mode].least then
		return nil
	end
	for _, each in lobby.seats do
		if not self.people[each].ready then
			return nil
		elseif not self.hooks.fit(each) then
			-- Has died since then.
			self.people[each].ready = false
			return `{self.hooks.name(each)} can't get in right now.`
		end
	end
	begin(self, lobby)
	return nil
end

-- The match of this lobby is over: whoever is still there waits in it for a rematch or for somebody else.
function Hall.over(_: Hall, lobby: Lobby, winners: { Who }?)
	lobby.fighting = false
	for _, winner in winners or {} do
		if #lobby.seats > 1 and table.find(lobby.seats, winner) then
			lobby.won[winner] = (lobby.won[winner] or 0) + 1
		end
	end
end

-- Challenges without an answer.
function Hall.expire(self: Hall, now: number)
	for who, person in self.people do
		if person.asks and now >= person.asksUntil then
			local whom = person.asks
			person.asks = nil
			self.hooks.note(who, `{self.hooks.name(whom)} did not answer.`)
		end
	end
end

return Hall
