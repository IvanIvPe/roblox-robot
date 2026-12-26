--!strict
-- Whether punches and shots hit whom they should, for every pair of robots, without models or players. From the command bar in
-- Edit: require(game.ServerScriptService.MechServer:Clone().HitCheck)()

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Fight = require(Shared.Mech.Fight)
local Maps = require(Shared.Arena.Maps)
local Robots = require(Shared.Mech.Robots)

local Clock = require(script.Parent.Clock)
local Fighter = require(script.Parent.Fighter)
local Ring = require(script.Parent.Ring)

local DT = 1 / 60
local FLAT = Vector3.new(1, 0, 1)
-- A punch that began this much out of its reach still has to get there. A little less than Fight.NOTICES: the enemy may move.
local BEYOND = 7

type Try = {
	-- Studs between the middles of the two.
	distance: number,
	-- Degrees that the body looks beside the enemy, and that the crosshair points beside it.
	body: number?,
	beside: number?,
	-- Where the enemy walks (its own pace), seen from the attacker: -Z is away from it.
	walks: Vector3?,
	-- Seconds after the attack at which the enemy boosts, and where to.
	boostsAt: number?,
	boosts: Vector3?,
}

local function fighter(robot: Robots.Robot, home: CFrame, ring: Ring.Ring): Fighter.Fighter
	local mech = Fighter.new(Instance.new("Model"), robot, home, ring)
	local silent = mech :: any
	silent.publish = function() end
	mech.driven, mech.counts = true, true
	return mech
end

-- One attack. Returns the share of its damage that got to the enemy.
local function attack(a: Robots.Robot, b: Robots.Robot, try: Try, cannon: boolean): number
	local ring = Ring.new(CFrame.identity, Maps.usual)
	for _, cover in ring.field.covers do
		cover.standing = false
	end
	Clock.simulated = 1000
	-- Not in the middle, so that there is room behind the enemy.
	local start = Vector3.new(0, 0, 60)
	local me = fighter(a, CFrame.new(start) * CFrame.Angles(0, math.rad(try.body or 0), 0), ring)
	local foe = fighter(b, CFrame.new(start - Vector3.zAxis * try.distance), ring)
	me.foes, foe.foes = { foe }, { me }
	local beside = CFrame.Angles(0, math.rad(try.beside or 0), 0)
	local function aim()
		me:aimAt(me.pilot.position + beside * ((foe.pilot.position - me.pilot.position) * FLAT))
	end
	if cannon then
		me.cannon = true
		me.pilot.open = 3.2
	end
	aim()
	if cannon then
		me:fire()
	else
		me:hit()
	end
	local begun: number? = if cannon then nil else 0
	local boosted = false
	for i = 1, 5 / DT do
		Clock.simulated = 1000 + i * DT
		aim()
		-- The enemy moves only when the attack has begun: until then the cannon turns.
		begun = begun or if me.shot then i * DT else nil
		if begun then
			foe.move = try.walks or Vector3.zero
			if try.boostsAt and not boosted and i * DT - begun >= try.boostsAt then
				boosted = true
				foe:dodge(try.boosts)
			end
		end
		me:update(DT)
		foe:update(DT)
		me.pilot:apart(foe.pilot.position, Fight.apart(a, b))
		foe.pilot:apart(me.pilot.position, Fight.apart(a, b))
		if begun and not me.punch and not me.shot then
			break
		end
	end
	Clock.simulated = nil
	return (foe.full - foe.health) / (if cannon then a.shot.damage else a.punch.damage * #a.punch.hits)
end

return function(): string
	local lines: { string } = {}
	local passed, failed = 0, 0
	-- `least` and `most`: the share of the damage that has to arrive.
	local function check(
		name: string,
		cannon: boolean,
		least: number,
		most: number,
		tries: (Robots.Robot, Robots.Robot) -> { Try }
	)
		for _, a in Robots.list do
			local all, wrong = 0, 0
			local example = ""
			for _, b in Robots.list do
				for _, try in tries(a, b) do
					all += 1
					local share = attack(a, b, try, cannon)
					if share < least - 0.01 or share > most + 0.01 then
						wrong += 1
						example = `; one: {b.id} at {math.round(try.distance)}, body {try.body or 0}, {share}`
					end
				end
			end
			if wrong == 0 then
				passed += 1
			else
				failed += 1
				table.insert(lines, `FAIL {name}: {a.id} {wrong} of {all}{example}`)
			end
			task.wait()
		end
	end

	check("punch right beside the enemy, body turned anywhere", false, 0.95, 1.2, function(a, b)
		local tries = {}
		for body = -180, 150, 30 do
			table.insert(tries, { distance = Fight.apart(a, b) + 1, body = body })
			table.insert(tries, { distance = a.punch.reach - 2, body = body })
		end
		return tries
	end)
	check("punch from a little too far", false, 0.45, 1.2, function(a)
		local tries = {}
		for more = 0, BEYOND do
			table.insert(tries, { distance = a.punch.reach + more })
		end
		return tries
	end)
	check("punch with the crosshair a little beside", false, 0.95, 1.2, function(a, b)
		local tries = {}
		for beside = -50, 50, 10 do
			table.insert(tries, { distance = Fight.apart(a, b) + 3, beside = beside })
		end
		return tries
	end)
	check("punch at an enemy that walks", false, 0.45, 1.2, function(a)
		local tries = {}
		for _, walks in { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis } do
			table.insert(tries, { distance = a.punch.reach - 3, walks = walks })
		end
		return tries
	end)
	check("no punch at what is far away", false, 0, 0, function(a)
		return { { distance = a.punch.reach + 14 }, { distance = a.punch.reach + 30 } }
	end)
	check("a boost away from a punch helps", false, 0, 0.6, function(a)
		return { { distance = a.punch.reach - 2, boostsAt = 0.05, boosts = -Vector3.zAxis } }
	end)
	check("shot at an enemy that stands", true, 0.95, 1.2, function(a, b)
		local tries = {}
		for _, distance in { Fight.apart(a, b) + 1, 28, 36, 45, 70, 110 } do
			table.insert(tries, { distance = distance })
		end
		return tries
	end)
	check("shot at an enemy that comes nearer", true, 0.3, 1.2, function()
		return {
			{ distance = 70, walks = Vector3.zAxis },
			{ distance = 100, walks = Vector3.zAxis },
		}
	end)
	check("a boost to the side of a shot helps", true, 0, 0.75, function()
		return { { distance = 80, walks = Vector3.xAxis, boostsAt = 0.3, boosts = Vector3.xAxis } }
	end)
	table.insert(lines, `{if failed == 0 then "PASS" else "FAIL"}: {passed} right, {failed} wrong`)
	return table.concat(lines, "\n")
end
