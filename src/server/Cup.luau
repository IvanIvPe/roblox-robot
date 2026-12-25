--!strict
-- The cup: eight robots, three stages, who loses is out. Players have places far from each other, so they meet as late as possible;
-- the computer has the rest. Only the rules, HallCheck plays them. Cups runs the fights.

local Cup = {}
Cup.__index = Cup

Cup.SIZE = 8
Cup.STAGES = { "Quarter-final", "Semi-final", "Final" }
-- Where the first, second... player comes in the list of the first stage.
local SEEDS = { 1, 5, 3, 7, 2, 6, 4, 8 }

-- `who` is a player (in HallCheck a name), nil for the computer. `out`: has lost or has left.
export type Entrant = { who: any?, robot: string, paint: string, out: boolean }
export type Pair = {
	stage: number,
	index: number,
	-- Known when the stage before is decided.
	sides: { [number]: Entrant },
	winner: Entrant?,
	running: boolean,
}
type Data = { entrants: { Entrant }, stages: { { Pair } } }
export type Cup = typeof(setmetatable({} :: Data, Cup))

-- The players first, in the order of their lobby, then the computers: SIZE together.
function Cup.new(entrants: { Entrant }): Cup
	local places: { Entrant } = {}
	for i, entrant in entrants do
		places[SEEDS[i]] = entrant
	end
	local stages: { { Pair } } = {}
	local count = Cup.SIZE / 2
	for stage in Cup.STAGES do
		stages[stage] = {}
		for index = 1, count do
			stages[stage][index] = {
				stage = stage,
				index = index,
				sides = if stage == 1 then { places[2 * index - 1], places[2 * index] } else {},
				winner = nil :: Entrant?,
				running = false,
			}
		end
		count /= 2
	end
	return setmetatable({ entrants = places, stages = stages } :: Data, Cup)
end

-- `winner` has won this fight and goes on.
function Cup.win(self: Cup, pair: Pair, winner: Entrant)
	pair.winner, pair.running = winner, false
	for _, entrant in pair.sides do
		if entrant ~= winner then
			entrant.out = true
		end
	end
	local after = self.stages[pair.stage + 1]
	if after then
		after[(pair.index + 1) // 2].sides[(pair.index - 1) % 2 + 1] = winner
	end
end

-- Decides the fights that no player has to fight: computers against each other by luck, and against whoever has left the other one wins.
-- Computers are not ahead of the players: their fight is decided when the winner is waited for, or when no player fights in that stage
-- any more. Returns the fights that can begin now. `luck` gives 1 or 2.
function Cup.due(self: Cup, luck: () -> number): { Pair }
	local due = {}
	for _, stage in self.stages do
		local busy = false
		local rest = {}
		for _, pair in stage do
			local first, second = pair.sides[1], pair.sides[2]
			if pair.winner or not first or not second then
				continue
			elseif pair.running then
				busy = true
			elseif first.out ~= second.out then
				self:win(pair, if first.out then second else first)
			elseif first.out or not first.who and not second.who then
				table.insert(rest, pair)
			else
				busy = true
				table.insert(due, pair)
			end
		end
		for _, pair in rest do
			-- The winners of both meet in the next stage.
			local beside = stage[if pair.index % 2 == 1 then pair.index + 1 else pair.index - 1]
			if not busy or beside and beside.winner then
				self:win(pair, pair.sides[luck()])
			end
		end
	end
	return due
end

-- This player gives up. A fight that is running ends by itself.
function Cup.leave(self: Cup, who: any)
	for _, entrant in self.entrants do
		if entrant.who == who then
			entrant.out = true
		end
	end
end

-- Whether this player can still win it.
function Cup.has(self: Cup, who: any): boolean
	for _, entrant in self.entrants do
		if entrant.who == who and not entrant.out then
			return true
		end
	end
	return false
end

function Cup.champion(self: Cup): Entrant?
	return self.stages[#self.stages][1].winner
end

-- Who has lost the final.
function Cup.second(self: Cup): Entrant?
	local final = self.stages[#self.stages][1]
	if not final.winner then
		return nil
	end
	return if final.sides[1] == final.winner then final.sides[2] else final.sides[1]
end

return Cup
