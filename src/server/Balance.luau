--!strict
-- How fair the robots are: the computer fights every pair many times, without models and as fast as it can, and counts who
-- wins and what the damage was done with. From the command bar in Edit:
-- `print(require(game.ServerScriptService.MechServer:Clone().Balance)(60))`
-- About 200 fights a second. Both sides think the same way, so this measures the numbers in Robots, not the players.
-- With the name of a level, `(60, "Hard")`, it says how often that level wins against Normal, over all pairs of robots. With a number
-- of players too, `(60, "Hard", 1)`, how many waves they survive. The fourth is the map: `(60, nil, nil, "Ice")`.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Maps = require(Shared.Arena.Maps)
local Plan = require(Shared.Arena.Plan)
local Fight = require(Shared.Mech.Fight)
local Levels = require(Shared.Mech.Levels)
local Robots = require(Shared.Mech.Robots)

local Brain = require(script.Parent.Brain)
local Clock = require(script.Parent.Clock)
local Fighter = require(script.Parent.Fighter)
local Ring = require(script.Parent.Ring)
local Waves = require(script.Parent.Waves)

local DT = 1 / 30
-- A fight that takes longer than this is a draw.
local LONGEST = 240
local WORK = 1 / 60

type Tally = { [string]: number }

local map = Maps.usual

local function fighter(robot: Robots.Robot, home: CFrame, dealt: Tally, ring: Ring.Ring, most: number?): Fighter.Fighter
	local model = Instance.new("Model")
	local mech = Fighter.new(model, robot, home, ring, most)
	-- Nobody watches.
	local silent = mech :: any
	silent.publish = function() end
	silent.tell = function(_, name: string, kind: string, _, _, damage: number)
		if name == "Hurt" then
			dealt[kind] = (dealt[kind] or 0) + damage
		end
	end
	mech.driven, mech.counts = true, true
	return mech
end

type Side = { { mech: Fighter.Fighter, brain: Brain.Brain } }

local function standing(side: Side): boolean
	for _, one in side do
		if not one.mech.down then
			return true
		end
	end
	return false
end

-- They fight until one side is down, or for LONGEST seconds. Returns how long it took.
local function battle(first: Side, second: Side, ring: Ring.Ring): number
	local all = table.move(second, 1, #second, #first + 1, table.clone(first))
	for i, one in all do
		one.mech.foes, one.mech.mates = {}, {}
		for k, other in all do
			if k ~= i then
				table.insert(
					if (i <= #first) == (k <= #first) then one.mech.mates else one.mech.foes,
					other.mech :: any
				)
			end
		end
	end
	local begun = Clock.now()
	local time = 0
	while time < LONGEST and standing(first) and standing(second) do
		time += DT
		Clock.simulated = begun + time
		-- Not always the same one first.
		for i = #all, 2, -1 do
			local k = math.random(i)
			all[i], all[k] = all[k], all[i]
		end
		local bodies = {}
		for _, one in all do
			local mech = one.mech
			one.brain:update(DT)
			mech:update(DT)
			for _, other in all do
				if other ~= one then
					mech.pilot:apart(other.mech.pilot.position, Fight.apart(mech.robot, other.mech.robot))
				end
			end
			table.insert(bodies, mech.pilot.position)
		end
		ring:update(bodies)
	end
	return time
end

-- Returns the share of its health that the winner has left: over 0 when the first one won, under 0 when the second did.
local function fight(
	a: Robots.Robot,
	b: Robots.Robot,
	dealtA: Tally,
	dealtB: Tally,
	levelA: Levels.Level,
	levelB: Levels.Level
): (number, number)
	Clock.simulated = 1000
	local ring = Ring.new(CFrame.identity, map)
	local first = fighter(a, Plan.home(-1, 1, 1), dealtB, ring)
	local second = fighter(b, Plan.home(1, 1, 1), dealtA, ring)
	first:revive()
	second:revive()
	local time = battle(
		{ { mech = first, brain = Brain.new(first, levelA) } },
		{ { mech = second, brain = Brain.new(second, levelB) } },
		ring
	)
	local result = 0
	if first.down ~= second.down then
		result = if second.down then first.health / a.health else -second.health / b.health
	end
	return result, time
end

-- How many waves `players` of this level get through, and how long that takes.
local function waves(rounds: number, level: Levels.Level, players: number): string
	local reached: { number } = {}
	local seconds, count, bosses = 0, 0, 0
	local last = os.clock()
	for round = 1, rounds do
		Clock.simulated = 1000
		local ring = Ring.new(CFrame.identity, map)
		local friends: Side = {}
		for i = 1, players do
			local robot = Robots.list[(round + i * 2) % #Robots.list + 1]
			local mech = fighter(robot, Plan.home(-1, i, players), {}, ring)
			mech:revive()
			friends[i] = { mech = mech, brain = Brain.new(mech, level) }
		end
		local wave = 1
		while wave < 60 do
			local taken = {}
			for i, one in friends do
				taken[i] = one.mech.pilot.position
			end
			local enemies: Side = {}
			local foes = Waves.foes(wave, players)
			for i, spot in Waves.places(ring.field, taken, #foes) do
				local foe = foes[i]
				local home = CFrame.lookAt(spot, Vector3.zero)
				local mech = fighter(Robots.byId[foe.robot], home, {}, ring, foe.most)
				mech:revive()
				enemies[i] = { mech = mech, brain = Brain.new(mech, foe.level) }
			end
			seconds += battle(friends, enemies, ring)
			count += 1
			if os.clock() - last > WORK then
				local now = Clock.simulated
				task.wait()
				last, Clock.simulated = os.clock(), now
			end
			if standing(enemies) then
				break
			end
			for _, one in friends do
				one.mech:mend(Waves.HEALS, Waves.BACK)
			end
			bosses += if Waves.boss(wave) then 1 else 0
			Clock.simulated = Clock.now() + 4
			wave += 1
		end
		reached[round] = wave - 1
	end
	Clock.simulated = nil
	table.sort(reached)
	local function at(share: number): number
		return reached[math.max(math.ceil(share * rounds), 1)]
	end
	return `{players} x {level.id}: survives {at(0.1)} / {at(0.5)} / {at(0.9)} waves (bad, middle, good run), `
		.. `{math.round(seconds / count)} s each, {string.format("%.1f", bosses / rounds)} bosses`
end

local function levels(rounds: number, level: Levels.Level): string
	local won, seconds, count = 0, 0, 0
	local last = os.clock()
	for _, a in Robots.list do
		for _, b in Robots.list do
			for _ = 1, rounds do
				local result, time = fight(a, b, {}, {}, level, Levels.usual)
				won += if result > 0 then 1 elseif result == 0 then 0.5 else 0
				seconds += time
				count += 1
				if os.clock() - last > WORK then
					task.wait()
					last = os.clock()
				end
			end
		end
	end
	Clock.simulated = nil
	return `{level.id} wins {math.round(won / count * 100)} % against {Levels.usual.id}, {math.round(seconds / count)} s`
end

return function(rounds: number, level: string?, players: number?, where: string?): string
	map = Maps.byId[where or Maps.usual.id]
	if level and players then
		return waves(rounds, Levels.byId[level], players)
	elseif level then
		return levels(rounds, Levels.byId[level])
	end
	local lines = {}
	local wins: Tally, fights: Tally = {}, {}
	local last = os.clock()
	for i, a in Robots.list do
		for j = i + 1, #Robots.list do
			local b = Robots.list[j]
			local won, seconds, left = 0, 0, 0
			local dealtA: Tally, dealtB: Tally = {}, {}
			for _ = 1, rounds do
				local result, time = fight(a, b, dealtA, dealtB, Levels.usual, Levels.usual)
				won += if result > 0 then 1 elseif result == 0 then 0.5 else 0
				left += math.abs(result)
				seconds += time
				if os.clock() - last > WORK then
					task.wait()
					last = os.clock()
				end
			end
			wins[a.id] = (wins[a.id] or 0) + won
			wins[b.id] = (wins[b.id] or 0) + rounds - won
			fights[a.id] = (fights[a.id] or 0) + rounds
			fights[b.id] = (fights[b.id] or 0) + rounds
			local function parts(dealt: Tally): string
				local text = {}
				for _, kind in { "punch", "shot", "power", "wall" } do
					table.insert(text, `{kind} {math.round((dealt[kind] or 0) / rounds)}`)
				end
				return table.concat(text, ", ")
			end
			table.insert(
				lines,
				`{a.id} : {b.id}  {math.round(won / rounds * 100)} %  {math.round(seconds / rounds)} s, the winner keeps `
					.. `{math.round(left / rounds * 100)} %  ({a.id}: {parts(dealtA)}; {b.id}: {parts(dealtB)})`
			)
		end
	end
	Clock.simulated = nil
	for _, robot in Robots.list do
		table.insert(lines, `{robot.id} wins {math.round(wins[robot.id] / fights[robot.id] * 100)} %`)
	end
	return table.concat(lines, "\n")
end
