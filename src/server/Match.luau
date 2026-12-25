--!strict
-- The rounds of one fight: which players are on the two sides, and when it is decided. Only the rules, HallCheck plays them.
--   duel     no player at all        solo     one player, everybody else is the computer        versus   more players

local Match = {}
Match.__index = Match

-- Rounds that decide a match between players (owner's choice), and one of the cup against a computer.
Match.WINS = 3
Match.WINS_CUP = 2

export type Mode = "duel" | "solo" | "versus"
-- A player; in HallCheck a name.
type Who = any
export type Team = { people: { Who }, wins: number }
-- By side: -1 and 1. Without a `limit` it goes on until the player has had enough.
type Data = { teams: { [number]: Team }, limit: number? }
export type Match = typeof(setmetatable({} :: Data, Match))

function Match.new(first: { Who }, second: { Who }, limit: number?): Match
	return setmetatable(
		{
			teams = {
				[-1] = { people = table.clone(first), wins = 0 },
				[1] = { people = table.clone(second), wins = 0 },
			},
			limit = limit,
		} :: Data,
		Match
	)
end

function Match.mode(self: Match): Mode
	local count = #self.teams[-1].people + #self.teams[1].people
	return if count > 1 then "versus" elseif count == 1 then "solo" else "duel"
end

-- The side a player fights on, or nil.
function Match.sideOf(self: Match, who: Who): number?
	for side, team in self.teams do
		if table.find(team.people, who) then
			return side
		end
	end
	return nil
end

-- This player is out of it.
function Match.leave(self: Match, who: Who)
	for _, team in self.teams do
		local at = table.find(team.people, who)
		if at then
			table.remove(team.people, at)
		end
	end
end

-- Side `side` has won a round. True when that decides the match.
function Match.won(self: Match, side: number): boolean
	local best = self.teams[side]
	best.wins += 1
	return self.limit ~= nil and best.wins >= self.limit
end

-- Rounds that are over.
function Match.played(self: Match): number
	return self.teams[-1].wins + self.teams[1].wins
end

-- Whoever wins the next round wins the match.
function Match.last(self: Match): boolean
	local limit = self.limit
	return limit ~= nil and self.teams[-1].wins == limit - 1 and self.teams[1].wins == limit - 1
end

return Match
