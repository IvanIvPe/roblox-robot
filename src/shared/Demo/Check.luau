--!strict
-- For every robot: runs it by itself (standing, walking, turning, opening, aiming, a shot, closing), with a driver (running, sharp
-- turns, walking around a target with the cannon out) and through a fight (punches, powers, shield, hits, falling, getting up,
-- winning), and measures what the eye would catch: a foot that slides, a leg that does not reach its foot, a joint that jumps,
-- a barrel that points elsewhere, a weapon that does not reach the enemy. From the command bar in Edit:
-- `print(require(game.ReplicatedStorage.Shared:Clone().Demo.Check)())`, or `("Volt")` for one robot.

local Mech = require(script.Parent.Parent.Mech)
local Fight = require(script.Parent.Parent.Mech.Fight)
local Motion = require(script.Parent.Parent.Mech.Motion)
local Pilot = require(script.Parent.Parent.Mech.Pilot)
local Pose = require(script.Parent.Parent.Mech.Pose)
local Rig = require(script.Parent.Parent.Mech.Rig)
local Robots = require(script.Parent.Parent.Mech.Robots)
local Shot = require(script.Parent.Parent.Mech.Shot)

local DT = 1 / 60
-- Studs a standing foot may move per frame, and degrees per second for joints that carry weight.
local MOST_SLIDE = 0.001
local FREE = { Impeller = true, Drill1 = true, Drill2 = true, Drill3 = true, Drill4 = true }

type Plan = {
	name: string,
	length: number,
	opens: number,
	closes: number,
	fires: number,
	target: Vector3,
	-- Seconds of aiming before the charge starts.
	settle: number,
	mostSpeed: number,
	-- For the arms, when they punch.
	mostArms: number?,
	-- Degrees between the barrel and the way to the target at the earliest moment it can fire.
	mostAstray: number,
	-- Moves the pilot by one frame.
	step: (pilot: Pilot.Pilot, time: number, cannon: boolean, target: Vector3?, punch: number?, power: number?) -> (),
	finish: Vector3?,
	fight: Script?,
}
-- What happens in a fight, by the second. `foe` stands still.
type Script = {
	foe: Vector3,
	punches: { number },
	powers: { number },
	hits: { { at: number, push: Vector3, stun: number, strength: number } },
	guard: NumberRange,
	down: NumberRange,
	cheer: NumberRange,
}

local function within(range: NumberRange, time: number): boolean
	return time > range.Min and time < range.Max
end

local FOE = Vector3.new(0, 0, -38)
local brawl: Script = {
	foe = FOE,
	punches = { 4.5, 6.8, 16.5, 18.8 },
	powers = { 29, 36.2 },
	hits = {
		{ at = 10, push = Vector3.new(0, 0, 5), stun = 0, strength = 0.4 },
		{ at = 11, push = Vector3.new(3, 0, 4), stun = 0, strength = 0.4 },
		{ at = 13.5, push = Vector3.new(0, 0, 20), stun = 0.55, strength = 1 },
		{ at = 18.9, push = Vector3.new(-20, 0, 7), stun = 0.55, strength = 1.3 },
		{ at = 21, push = Vector3.new(6, 0, 11), stun = 0.55, strength = 1 },
	},
	guard = NumberRange.new(8.7, 11.9),
	down = NumberRange.new(21, 27),
	cheer = NumberRange.new(32, 35.5),
}

local function goalAt(time: number): CFrame
	if time < 2 then
		return CFrame.new()
	end
	return if time < 12 then CFrame.new(0, 0, -45) else CFrame.new(20, 0, -10)
end

local FIELD = { center = Vector3.zero, radius = 60 }
local AROUND = Vector3.new(40, 0, 60)

local leftAt: CFrame?
local strayed = 0

local plans: { Plan } = {
	{
		name = "alone",
		length = 46,
		opens = 25,
		closes = 39,
		fires = 37,
		target = Vector3.new(75, 0, 60),
		settle = 0.5,
		mostSpeed = 600,
		mostAstray = 3,
		step = function(pilot, time, cannon, target)
			pilot:step(DT, goalAt(time), cannon, target)
		end,
		finish = goalAt(46).Position,
	},
	{
		name = "driven",
		length = 46,
		opens = 16,
		closes = 30,
		fires = 27,
		target = AROUND,
		settle = 0.15,
		mostSpeed = 750,
		mostAstray = 4,
		step = function(pilot, time, cannon, target)
			local move = Vector3.zero
			if time > 1 and time < 14 then
				-- Straight on, then to another side every three seconds, back and forth too.
				local ways = { 0, 0, 90, -90, 180 }
				move = CFrame.Angles(0, math.rad(ways[math.floor((time - 1) / 3) + 1]), 0).LookVector
			elseif time > 17 then
				-- Sideways around the target, then on without the cannon.
				move = (AROUND - pilot.position).Unit:Cross(Vector3.yAxis)
			end
			if time < 34 or time > 40 then
				pilot:drive(DT, { move = move, cannon = cannon, target = target, guard = false }, FIELD)
			else
				-- The driver jumps out while it runs, and gets in again.
				leftAt = leftAt or pilot:rest()
				pilot:step(DT, leftAt :: CFrame, cannon, target)
				strayed = (pilot.position - (leftAt :: CFrame).Position).Magnitude
			end
		end,
	},
	{
		name = "fight",
		length = 55,
		opens = 39,
		closes = 52,
		fires = 49,
		target = AROUND,
		settle = 0.15,
		mostSpeed = 1400,
		mostArms = 3200,
		mostAstray = 4,
		fight = brawl,
		step = function(pilot, time, cannon, target, punch, power)
			local guard = within(brawl.guard, time)
			local move = Vector3.zero
			if time > 1 and time < 18 then
				move = if guard then Vector3.xAxis else (FOE - pilot.position).Unit
			end
			if within(brawl.down, time) then
				pilot.stun = 0.1
			end
			pilot:drive(DT, {
				move = move,
				cannon = cannon,
				target = target or FOE,
				guard = guard,
				punch = punch,
				power = power,
			}, FIELD)
			pilot:apart(FOE, Fight.apart(pilot.robot, pilot.robot))
		end,
	},
}

-- How far down a weapon goes, in the frame of its piece.
local function lengthOf(rig: Rig.Rig, name: string): number
	local tip = 0
	for _, solid in rig.byName[name].shape.paint do
		for _, p in solid.points do
			tip = math.min(tip, p.Y)
		end
	end
	return -tip
end

-- How far a weapon passes the enemy: the nearest of its points between the hand and the tip, seen from above.
local function besides(weapon: CFrame, length: number, foe: Vector3): number
	local nearest = math.huge
	for i = 0, 10 do
		local point = weapon * Vector3.new(0, -length * i / 10, 0)
		nearest = math.min(nearest, ((point - foe) * Vector3.new(1, 0, 1)).Magnitude)
	end
	return nearest
end

local function run(robot: Robots.Robot, plan: Plan): string
	leftAt = nil
	local rig = (Mech :: any).rig(robot.id) :: Rig.Rig
	local size = robot.scale
	local pilot = Pilot.new(CFrame.new(), robot)
	local motion = Motion.new(rig, CFrame.new(), robot)
	local settle = plan.settle + robot.shot.charge
	-- A quick robot may move its joints quicker.
	local mostSpeed = plan.mostSpeed * math.max(robot.pace, 1)
	local problems: { string } = {}
	local slide, miss, fastest, fastestName, fastestAt, steps = 0, 0, 0, "", 0, 0
	local standing: { [string]: Vector3 } = {}
	local before: { [string]: CFrame }?
	local astray, aimedAfter = math.huge, math.huge
	local fired = false
	local farthest, quickest, jump = 0, 0, 0
	local fight = plan.fight
	-- How far the weapon is from the middle of the enemy when a punch hits.
	local reached = 0

	for frame = 0, plan.length / DT do
		local time = frame * DT
		local cannon = time > plan.opens and time < plan.closes
		local target = if cannon then plan.target else nil
		local from = pilot.position
		local punch: number?, power: number?
		if fight then
			for _, hit in fight.hits do
				if math.abs(hit.at - time) < DT / 2 then
					pilot:shove(hit.push, hit.stun)
					motion:hurt(pilot:root(), hit.push.Unit, hit.strength)
				end
			end
			for _, at in fight.punches do
				if time >= at and time < at + robot.punch.length then
					punch = time - at
				end
				if math.abs(at + robot.punch.step - time) < DT / 2 then
					pilot:shove(pilot:root().LookVector * robot.punch.lunge, 0)
				end
			end
			for _, at in fight.powers do
				if time >= at and time < at + robot.power.length then
					power = time - at
				end
			end
		end
		plan.step(pilot, time, cannon, target, punch, power)
		jump = math.max(jump, (pilot.position - from).Magnitude / DT)
		if not leftAt then
			farthest = math.max(farthest, pilot.position.Magnitude)
		end
		quickest = math.max(quickest, pilot:velocity().Magnitude)
		local charge = math.clamp((time - plan.fires) / robot.shot.charge + 1, 0, 1)
		if time >= plan.fires then
			charge = 0
			if not fired then
				fired = true
				motion:kick()
			end
		end
		local pointed = if fight and (punch or power) then fight.foe else target
		local pose = motion:step(DT, {
			root = Pose.scaled(pilot:root(), 1 / size),
			velocity = pilot:velocity() / size,
			turn = pilot.turn,
			open = pilot.open,
			target = if pointed then pointed / size else nil,
			charge = charge,
			punch = punch,
			power = power,
			guard = fight ~= nil and within(fight.guard, time),
			down = fight ~= nil and within(fight.down, time),
			cheer = fight ~= nil and within(fight.cheer, time),
		})
		steps += if motion.landed then 1 else 0

		local frames = rig:solve(pose.hips, pose.joints)
		for side, foot in motion.feet do
			local at = frames["Foot" .. side].Position
			miss = math.max(miss, (at - foot.now.Position).Magnitude)
			if foot.swing or foot.glide or motion.kneel > 0 then
				standing[side] = nil
			else
				slide = math.max(slide, (at - (standing[side] or at)).Magnitude)
				standing[side] = at
			end
		end

		-- The hammer goes for the ground, not for the body.
		if fight and punch and robot.punch.style ~= "smash" then
			for i, moment in robot.punch.hits do
				if math.abs(punch - moment) < DT / 2 then
					local name = if i == 1 then "Drill1" else "BladeL"
					reached = math.max(reached, besides(frames[name], lengthOf(rig, name), fight.foe / size))
				end
			end
		end

		if pilot.aimed > settle and aimedAfter == math.huge then
			aimedAfter = time - plan.opens
			local mouth = frames.Muzzle
			astray = math.deg(
				math.acos(math.min(-mouth.UpVector:Dot(Shot.direction(mouth.Position, plan.target / size)), 1))
			)
		end

		for name, joint in pose.joints do
			if joint ~= joint then
				table.insert(problems, `{name} is not a number at {time}`)
			elseif before and not FREE[name] and not string.find(name, "^Flap") then
				local _, angle = before[name]:ToObjectSpace(joint):ToAxisAngle()
				local speed = math.deg(math.abs(angle)) / DT
				if plan.mostArms and string.find(name, "arm") or string.find(name, "Arm") then
					-- Measured against its own limit.
					speed *= plan.mostSpeed / (plan.mostArms or plan.mostSpeed)
				end
				if speed > fastest then
					fastest, fastestName, fastestAt = speed, name, time
				end
			end
		end
		before = pose.joints
	end

	if slide > MOST_SLIDE then
		table.insert(problems, "a standing foot slides")
	end
	if miss > MOST_SLIDE then
		table.insert(problems, "a leg does not reach its foot")
	end
	if fastest > mostSpeed then
		table.insert(problems, `{fastestName} jumps`)
	end
	if pilot.open ~= 0 then
		table.insert(problems, "it did not close the cannon")
	end
	if plan.finish and (pilot.position - plan.finish).Magnitude > 1 then
		table.insert(problems, "it did not arrive")
	end
	if jump > quickest + 0.01 then
		table.insert(problems, `the body jumps ({jump})`)
	end
	if farthest > FIELD.radius + 0.01 then
		table.insert(problems, "it left the field")
	end
	if astray > plan.mostAstray then
		table.insert(problems, `the barrel is {astray} degrees astray`)
	end
	-- The body is about this thick.
	if reached > 9 then
		table.insert(problems, `a punch ends {reached} studs from the enemy`)
	end
	local result = if #problems == 0 then "PASS" else `FAIL ({table.concat(problems, "; ")})`
	return `{result} {robot.id} {plan.name}: {steps} steps, slide {slide}, miss {miss}, fastest {fastestName} {math.round(
		fastest
	)} deg/s at {fastestAt} s, ` .. `could fire after {aimedAfter} s, {astray} degrees astray, top speed {quickest}, farthest {farthest}, weapon {reached} from the enemy`
end

return function(only: string?): string
	local results = {}
	for _, robot in Robots.list do
		if only and robot.id ~= only then
			continue
		end
		for _, plan in plans do
			table.insert(results, run(robot, plan))
		end
		local close = strayed < 0.6 * math.max(robot.pace, 1) ^ 2
		table.insert(
			results,
			`{if close then "PASS" else "FAIL"} {robot.id} left alone: {strayed} studs from where it said it stops`
		)
	end
	return table.concat(results, "\n")
end
