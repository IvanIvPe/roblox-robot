--!strict
-- **What a fight is worth, and what one gets for it.** Only rules: no instances, and the day comes in from outside, so that
-- ProgressCheck can play through them. The server changes a save with these, the client only reads them for its words.
-- Points buy paints and nothing else: nobody gets stronger. `Earned` never goes down, it is the score of the leaderboard.

local Paints = require(script.Parent.Paints)

-- What is saved of a player, see server/Save.
export type Save = {
	Version: number,
	Points: number,
	Earned: number,
	-- Fights won against the computer and matches won against players.
	Wins: number,
	-- By robot: those that count for the golden paint.
	HardWins: { [string]: number },
	-- By robot: the paints that were bought, and the one it wears.
	Paints: { [string]: { [string]: boolean } },
	Wearing: { [string]: string },
	-- The last day with a win, in days since 1970 (UTC).
	Day: number,
	-- The most waves survived in one go, and the cups won.
	Waves: number,
	Cups: number,
	-- What was chosen last.
	Robot: string,
	Level: string,
	Mode: string,
	Map: string,
	-- Has done or skipped the training.
	Taught: boolean,
	-- Drives with the view from inside the head.
	Cockpit: boolean,
	-- Drives without the list of controls on the screen.
	Bare: boolean,
}
export type Fight = {
	-- As in Modes.
	game: string?,
	-- In the waves: the one that was survived, and whether it was a boss.
	wave: number?,
	boss: boolean?,
	-- The end of a cup: 1 for the winner, 2 for the other one in the final.
	cup: number?,
	-- Of the computer; nil against a player.
	level: string?,
	-- Whether this round was won; nil when there was none, because the other player has left.
	won: boolean?,
	-- Won the match against a player.
	match: boolean?,
	-- The share of the enemy's health that was taken, 0 to 1.
	share: number,
	-- How many matches these two players had before this one in the last hour.
	again: number?,
	day: number,
}
export type Gain = { points: number, lines: { { text: string, points: number } } }
-- One line of the leaderboard.
export type Row = { id: number, name: string, score: number }
-- What comes next for a robot: `missing` points or hard wins, 0 when it can be had now.
export type Goal = { paint: Paints.Paint, missing: number, wins: boolean }

local Points = {}

Points.WIN = { Easy = 10, Normal = 20, Hard = 35, Extreme = 55 } :: { [string]: number }
-- Who loses gets this share of it, as far as the enemy was hurt: nothing for standing around.
local LOST = 0.4
-- Against a player: a round, a lost round, and the match on top.
local ROUND, ROUND_LOST, MATCH = 25, 10, 50
-- Two against two take longer.
local GAMES = { teams = 1.25 } :: { [string]: number }
-- For the winner of a cup, by the level of the computers in it; whoever loses the final gets a part of it.
local CUP = { Easy = 40, Normal = 80, Hard = 140, Extreme = 220 } :: { [string]: number }
local CUP_SECOND = 0.35
-- A wave gives a little more than the one before, up to the most; a boss twice as much.
local WAVE, WAVE_MORE, WAVE_MOST = 4, 3, 40
-- The first win of a day.
local FIRST = 50
-- Two players who meet more often than this in an hour get only a quarter, or a friend who loses on purpose would be
-- the best way to the top of the leaderboard.
Points.OFTEN = 8
local FRIENDLY = 0.25

local HARD = { Hard = true, Extreme = true }

-- "1 point", "60 points"
function Points.amount(points: number): string
	return if points == 1 then "1 point" else `{points} points`
end

function Points.owns(save: Save, robot: string, paint: string): boolean
	local entry = Paints.byId[robot][paint]
	if not entry then
		return false
	elseif entry.wins then
		return (save.HardWins[robot] or 0) >= entry.wins
	elseif entry.price then
		local bought = save.Paints[robot]
		return bought ~= nil and bought[paint] == true
	end
	return true
end

-- The paint that this robot wears. One that the game doesn't know (any more) stays in the save.
function Points.wearing(save: Save, robot: string): string
	local paint = save.Wearing[robot]
	return if paint and Points.owns(save, robot, paint) then paint else Paints.USUAL
end

-- What this player can work for with this robot now: the cheapest paint that is missing, in the end the golden one.
function Points.goal(save: Save, robot: string): Goal?
	for _, paint in Paints.lists[robot] do
		if not Points.owns(save, robot, paint.id) then
			local wins = paint.wins ~= nil
			local need = paint.wins or paint.price or 0
			local have = if wins then save.HardWins[robot] or 0 else save.Points
			return { paint = paint, missing = math.max(need - have, 0), wins = wins }
		end
	end
	return nil
end

-- Buys a paint. Returns what is wrong, or nil.
function Points.buy(save: Save, robot: string, id: string): string?
	local paint = Paints.byId[robot][id]
	if not paint then
		return "Unknown color"
	elseif Points.owns(save, robot, id) then
		return "You have this color already"
	elseif not paint.price then
		return `Win {paint.wins} hard fights with this robot`
	elseif save.Points < paint.price then
		return `{Points.amount(paint.price - save.Points)} to go`
	end
	save.Points -= paint.price
	local bought = save.Paints[robot] or {}
	bought[id] = true
	save.Paints[robot] = bought
	return nil
end

-- Writes a fight with `robot` into the save, and says what it gave.
function Points.give(save: Save, robot: string, fight: Fight): Gain
	local lines = {}
	local often = (fight.again or 0) >= Points.OFTEN
	local function add(text: string, points: number)
		points = math.round(if often then points * FRIENDLY else points)
		if points > 0 then
			table.insert(lines, { text = text, points = points })
		end
	end
	local share = math.clamp(fight.share, 0, 1)
	local won = false
	if fight.wave then
		add(
			if fight.boss then "Boss beaten" else `Wave {fight.wave}`,
			math.min(WAVE + WAVE_MORE * fight.wave, WAVE_MOST) * (if fight.boss then 2 else 1)
		)
		won = fight.boss == true
		save.Waves = math.max(save.Waves, fight.wave)
	elseif fight.cup then
		local worth = CUP[fight.level or ""] or CUP.Easy
		if fight.cup == 1 then
			save.Cups += 1
			add("Cup won", worth)
		else
			add("Second place", worth * CUP_SECOND)
		end
	elseif fight.level then
		local worth = (Points.WIN[fight.level] or Points.WIN.Easy) * (GAMES[fight.game or ""] or 1)
		won = fight.won == true
		if won then
			add(`Win on {fight.level}`, worth)
		else
			add("Damage", worth * LOST * share)
		end
	else
		won = fight.match == true
		if fight.won then
			add("Round won", ROUND)
		elseif fight.won == false then
			add("Damage", ROUND_LOST * share)
		end
		if won then
			add("Match won", MATCH)
		end
	end
	if won then
		save.Wins += 1
		if not often and not fight.wave and (not fight.level or HARD[fight.level]) then
			save.HardWins[robot] = (save.HardWins[robot] or 0) + 1
		end
		if fight.day > save.Day then
			save.Day = fight.day
			often = false
			add("First win today", FIRST)
		end
	end
	local points = 0
	for _, line in lines do
		points += line.points
	end
	save.Points += points
	save.Earned += points
	return { points = points, lines = lines }
end

-- The saved rows with the newest scores of the players here: best first, nobody twice, nobody with nothing.
function Points.rank(rows: { Row }, present: { [number]: number }, count: number): { Row }
	local scores: { [number]: number }, called: { [number]: string } = table.clone(present), {}
	for _, row in rows do
		scores[row.id] = math.max(scores[row.id] or 0, row.score)
		called[row.id] = row.name
	end
	local result: { Row } = {}
	for id, score in scores do
		if score > 0 then
			table.insert(result, { id = id, name = called[id] or "", score = score })
		end
	end
	table.sort(result, function(a, b)
		if a.score ~= b.score then
			return a.score > b.score
		end
		return a.id < b.id
	end)
	for n = #result, count + 1, -1 do
		result[n] = nil
	end
	return result
end

-- For the balance: how long a player works for each price, who fights without a break, wins this share of the rounds and
-- needs so many seconds for one with everything around it.
function Points.table(share: number?, seconds: number?): string
	local wins, round = share or 0.5, seconds or 60
	local lines = {}
	for _, level in { "Easy", "Normal", "Hard", "Extreme" } do
		local worth = Points.WIN[level]
		local minute = (worth * wins + worth * LOST * 0.6 * (1 - wins)) * 60 / round
		local text = `{level}: {string.format("%.1f", minute)} points a minute`
		local total = 0
		for _, paint in Paints.lists.Frost do
			if paint.price then
				total += paint.price
				text ..= `, {paint.price} in {string.format("%.0f", paint.price / minute)} min`
			end
		end
		table.insert(lines, `{text}; all of one robot in {string.format("%.1f", total / minute / 60)} h`)
	end
	return table.concat(lines, "\n")
end

return Points
