--!strict
-- The rounds of one fight: who stands in the two corners, and when it is decided. Only the rules, HallCheck plays them.
--   duel     the computer has both corners        solo     one player against the computer, round after round
--   versus   two players; the first to WINS rounds wins the match

local Match = {}
Match.__index = Match

-- Rounds that decide a match between players (owner's choice).
Match.WINS = 3

export type Mode = "duel" | "solo" | "versus"
-- A player; in HallCheck a name. nil is the computer.
type Who = any
export type Corner = { who: Who?, robot: string, wins: number }
type Entry = { who: Who?, robot: string }
-- By side: -1 and 1.
type Data = { corners: { [number]: Corner } }
export type Match = typeof(setmetatable({} :: Data, Match))

function Match.new(first: Entry, second: Entry): Match
	return setmetatable(
		{
			corners = {
				[-1] = { who = first.who, robot = first.robot, wins = 0 },
				[1] = { who = second.who, robot = second.robot, wins = 0 },
			},
		} :: Data,
		Match
	)
end

function Match.mode(self: Match): Mode
	local first, second = self.corners[-1].who ~= nil, self.corners[1].who ~= nil
	return if first and second then "versus" elseif first or second then "solo" else "duel"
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

-- Side `side` has won a round. True when that decides the match.
function Match.won(self: Match, side: number): boolean
	local best = self.corners[side]
	best.wins += 1
	return self:mode() == "versus" and best.wins >= Match.WINS
end

-- Whoever wins the next round wins the match.
function Match.last(self: Match): boolean
	return self.corners[-1].wins == Match.WINS - 1 and self.corners[1].wins == Match.WINS - 1
end

return Match
