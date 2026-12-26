--!strict
-- Runs the cups: opens the fights of every stage, waits for them, and ends with the winner. The rules are in Cup, a single fight is a Room.
-- Whoever has no fight right now sees the others of the same cup. The clients read a folder in `ReplicatedStorage.MechCups`, by the
-- attribute `MechCup` of a player: `Board` (as JSON, see `publish`), `NextAt` (the next fights begin, server time) and `Done`.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Clock = require(script.Parent.Clock)
local Cup = require(script.Parent.Cup)
local Match = require(script.Parent.Match)
local Progress = require(script.Parent.Progress)
local Room = require(script.Parent.Room)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maps = require(Shared.Arena.Maps)
local Levels = require(Shared.Mech.Levels)
local Paints = require(Shared.Mech.Paints)
local Robots = require(Shared.Mech.Robots)

local Cups = {}

-- Seconds with the whole board before the first fights, between two fights, and at the end; less when no player is left in it.
local FIRST, PAUSE, SHORT, RESULTS = 6, 6, 1.5, 7
-- Whoever can't get in for so long (dead, still loading) has lost.
local PATIENCE = 8

export type Hooks = {
	-- Opens a room and returns its id. `over` hears which side has won, nil when all have left.
	open: (setup: Room.Setup, over: (side: number?) -> ()) -> string,
	-- Whether this player can get into a mech right now.
	fit: (player: Player) -> boolean,
}
type Run = {
	id: string,
	cup: Cup.Cup,
	level: Levels.Level,
	-- Where the next fight is.
	map: () -> Maps.Map,
	-- Everybody who is still here, also those who have lost.
	players: { Player },
	-- The ids of the rooms that run now.
	rooms: { [Cup.Pair]: string },
	nextAt: number?,
	late: number,
	endAt: number?,
	folder: Folder,
	over: (winner: Player?) -> (),
}

-- Set by Demo.
Cups.hooks = nil :: any

local folder = Instance.new("Folder")
folder.Name = "MechCups"
folder.Parent = ReplicatedStorage

local runs: { Run } = {}
local count = 0

-- For every stage its fights: the two in it, `w` who has won (1 or 2), `l` whether it runs now.
local function publish(run: Run)
	local board = {}
	for i, stage in run.cup.stages do
		board[i] = {}
		for k, pair in stage do
			local function side(n: number): any
				local entrant = pair.sides[n]
				return entrant
					and {
						n = if entrant.who then entrant.who.DisplayName else string.upper(entrant.robot),
						u = if entrant.who then entrant.who.UserId else nil,
						r = entrant.robot,
						p = entrant.paint,
					}
			end
			board[i][k] = {
				a = side(1),
				b = side(2),
				w = if not pair.winner then nil elseif pair.winner == pair.sides[1] then 1 else 2,
				l = pair.running or nil,
			}
		end
	end
	run.folder:SetAttribute("Board", HttpService:JSONEncode(board))
	run.folder:SetAttribute("NextAt", run.nextAt)
	run.folder:SetAttribute("Done", run.endAt ~= nil)
end

local function runOf(player: Player): Run?
	for _, run in runs do
		if table.find(run.players, player) then
			return run
		end
	end
	return nil
end

-- Computers for the empty places: every robot as often as the others, and no two that look the same.
local function fill(entrants: { Cup.Entrant })
	local taken, uses = {}, {}
	for _, entrant in entrants do
		taken[entrant.robot .. entrant.paint] = true
		uses[entrant.robot] = (uses[entrant.robot] or 0) + 1
	end
	local new = {}
	while #entrants + #new < Cup.SIZE do
		local robot, least = Robots.list[1].id, math.huge
		for _, each in Robots.list do
			local often = (uses[each.id] or 0) + math.random() * 0.5
			if often < least then
				robot, least = each.id, often
			end
		end
		uses[robot] = (uses[robot] or 0) + 1
		local free = {}
		for _, paint in Paints.lists[robot] do
			if not paint.wins and not taken[robot .. paint.id] then
				table.insert(free, paint.id)
			end
		end
		local paint = free[math.random(#free)]
		taken[robot .. paint] = true
		table.insert(new, math.random(#new + 1), { who = nil, robot = robot, paint = paint, out = false })
	end
	table.move(new, 1, #new, #entrants + 1, entrants)
end

-- Begins a cup for these players with their robots; `map` says for every fight where it is. `over` is called when it is done, or when
-- nobody is left.
function Cups.start(entries: { Room.Entry }, level: Levels.Level, map: () -> Maps.Map, over: (winner: Player?) -> ())
	count += 1
	local entrants: { Cup.Entrant }, players: { Player } = {}, {}
	for i, entry in entries do
		local who = entry.who :: Player
		entrants[i] = { who = who, robot = entry.robot, paint = Progress.paint(who, entry.robot), out = false }
		players[i] = who
	end
	fill(entrants)
	local own = Instance.new("Folder")
	own.Name = tostring(count)
	own:SetAttribute("Level", level.id)
	local begins = Clock.now() + FIRST
	local run: Run = {
		id = own.Name,
		cup = Cup.new(entrants),
		level = level,
		map = map,
		players = players,
		rooms = {},
		nextAt = begins,
		late = begins + PATIENCE,
		endAt = nil,
		folder = own,
		over = over,
	}
	table.insert(runs, run)
	publish(run)
	own.Parent = folder
end

local function close(run: Run, winner: Player?)
	table.remove(runs, table.find(runs, run))
	run.folder:Destroy()
	run.over(winner)
end

-- Whether a player can still win it.
local function alive(run: Run): boolean
	for _, player in run.players do
		if run.cup:has(player) then
			return true
		end
	end
	return false
end

local function wait(run: Run, seconds: number)
	run.nextAt = Clock.now() + seconds
	run.late = run.nextAt :: number + PATIENCE
end

local function begin(run: Run, pair: Cup.Pair)
	-- The player stands on the first side, also on every screen.
	local first, second = pair.sides[1], pair.sides[2]
	if not first.who then
		first, second = second, first
	end
	local function entry(entrant: Cup.Entrant): Room.Entry
		return { who = entrant.who, robot = entrant.robot, paint = entrant.paint }
	end
	local limit = if second.who then Match.WINS else Match.WINS_CUP
	pair.running = true
	run.rooms[pair] = Cups.hooks.open({
		game = "cup",
		first = { entry(first) },
		second = { entry(second) },
		level = run.level,
		map = run.map(),
		limit = limit,
		title = `{Cup.STAGES[pair.stage]}: first to {limit} wins`,
	}, function(side)
		pair.running = false
		run.rooms[pair] = nil
		if side then
			run.cup:win(pair, if side == -1 then first else second)
		end
		if not run.nextAt then
			wait(run, if alive(run) then PAUSE else SHORT)
		end
		publish(run)
	end)
end

-- The next fights, or the end.
local function step(run: Run)
	run.nextAt = nil
	local cup = run.cup
	for _, pair in
		cup:due(function()
			return math.random(2)
		end)
	do
		local missing
		for _, entrant in pair.sides do
			if entrant.who and not Cups.hooks.fit(entrant.who) then
				missing = entrant.who
			end
		end
		if not missing then
			begin(run, pair)
		else
			if Clock.now() > run.late then
				cup:leave(missing)
			end
			run.nextAt = Clock.now() + 0.5
		end
	end
	local champion, second = cup:champion(), cup:second()
	if champion and not run.endAt then
		run.endAt = Clock.now() + RESULTS
		for place, entrant in { champion, second :: any } do
			if entrant.who and table.find(run.players, entrant.who) then
				Progress.fought(
					entrant.who,
					entrant.robot,
					{ game = "cup", cup = place, level = run.level.id, share = 0 },
					{}
				)
			end
		end
	end
	publish(run)
end

function Cups.update()
	local now = Clock.now()
	for _, run in table.clone(runs) do
		if run.endAt then
			if now >= run.endAt then
				local champion = run.cup:champion()
				close(run, champion and champion.who)
			end
		elseif run.nextAt and now >= run.nextAt then
			step(run)
		end
	end
end

-- This player has had enough of the cup, or is gone. A fight of theirs is closed by Demo.
function Cups.leave(player: Player)
	local run = runOf(player)
	if not run then
		return
	end
	run.cup:leave(player)
	table.remove(run.players, table.find(run.players, player))
	if #run.players == 0 then
		close(run)
	elseif not run.nextAt and not run.endAt then
		-- Somebody may wait for the winner of a fight that never comes.
		wait(run, SHORT)
	end
end

-- The cup of this player, and a fight in it that they can watch.
function Cups.of(player: Player): (string?, string?)
	local run = runOf(player)
	if not run then
		return nil, nil
	end
	-- The one that began first, so that it does not change while one looks.
	local oldest: string?
	for _, id in run.rooms do
		if not oldest or (tonumber(id) or 0) < (tonumber(oldest) or 0) then
			oldest = id
		end
	end
	return run.id, oldest
end

return Cups
