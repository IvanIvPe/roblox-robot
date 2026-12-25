--!strict
-- How fair the robots are: the computer fights every pair many times, without models and as fast as it can, and counts who
-- wins and what the damage was done with. From the command bar in Edit:
-- `print(require(game.ServerScriptService.MechServer:Clone().Balance)(60))`
-- About 200 fights a second. Both sides think the same way, so this measures the numbers in Robots, not the players.
-- With the name of a level, `(60, "Hard")`, it says how often that level wins against Normal, over all pairs of robots.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Plan = require(Shared.Arena.Plan)
local Fight = require(Shared.Mech.Fight)
local Levels = require(Shared.Mech.Levels)
local Robots = require(Shared.Mech.Robots)

local Brain = require(script.Parent.Brain)
local Clock = require(script.Parent.Clock)
local Fighter = require(script.Parent.Fighter)
local Ring = require(script.Parent.Ring)

local DT = 1 / 30
-- A fight that takes longer than this is a draw.
local LONGEST = 240
local WORK = 1 / 60

type Tally = { [string]: number }

local function fighter(robot: Robots.Robot, side: number, dealt: Tally, ring: Ring.Ring): Fighter.Fighter
	local home = CFrame.lookAt(Vector3.new(side * Plan.HALF, 0, 0), Vector3.zero)
	local model = Instance.new("Model")
	local mech = Fighter.new(model, robot, home, ring)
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
	local ring = Ring.new(CFrame.identity)
	local first, second = fighter(a, -1, dealtB, ring), fighter(b, 1, dealtA, ring)
	first.foe, second.foe = second, first
	local brains = { Brain.new(first, second, levelA), Brain.new(second, first, levelB) }
	first:revive()
	second:revive()
	local apart = Fight.apart(a, b)
	local time = 0
	while time < LONGEST and not (first.down or second.down) do
		time += DT
		Clock.simulated = 1000 + time
		-- Not always the same one first.
		local order = if math.random() < 0.5 then { 1, 2 } else { 2, 1 }
		for _, i in order do
			local mech = if i == 1 then first else second
			brains[i]:update(DT)
			mech:update(DT)
			mech.pilot:apart(mech.foe.pilot.position, apart)
		end
		ring:update({ first.pilot.position, second.pilot.position })
	end
	local result = 0
	if first.down ~= second.down then
		result = if second.down then first.health / a.health else -second.health / b.health
	end
	return result, time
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

return function(rounds: number, level: string?): string
	if level then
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
