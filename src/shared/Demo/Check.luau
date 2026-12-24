--!strict
-- Runs the mech through standing, walking, turning, opening, aiming, a shot and closing, and measures what the eye would
-- catch: a foot that slides, a leg that does not reach its foot, a joint that jumps, a barrel that points elsewhere. From the command bar in Edit:
-- `print(require(game.ReplicatedStorage.Shared:Clone().Demo.Check)())`

local Mech = require(script.Parent.Parent.Mech)
local Motion = require(script.Parent.Parent.Mech.Motion)
local Pilot = require(script.Parent.Parent.Mech.Pilot)
local Shot = require(script.Parent.Parent.Mech.Shot)

local DT = 1 / 60
local LENGTH = 46
local OPENS, CLOSES, FIRES = 25, 39, 37
local TARGET = Vector3.new(75, 0, 60)
-- Studs a standing foot may move per frame, and degrees per second for joints that carry weight.
local MOST_SLIDE = 0.001
local MOST_SPEED = 600
-- Degrees between the barrel and the way to the target at the earliest moment it can fire.
local MOST_ASTRAY = 2.5
local FREE = { Impeller = true, Drill1 = true, Drill2 = true, Drill3 = true, Drill4 = true }

local function goalAt(time: number): CFrame
	if time < 2 then
		return CFrame.new()
	end
	return if time < 12 then CFrame.new(0, 0, -45) else CFrame.new(20, 0, -10)
end

return function(): string
	local rig = Mech.rig()
	local pilot = Pilot.new(CFrame.new())
	local motion = Motion.new(rig, CFrame.new())
	local problems: { string } = {}
	local slide, miss, fastest, fastestName, steps = 0, 0, 0, "", 0
	local standing: { [string]: Vector3 } = {}
	local before: { [string]: CFrame }?
	local astray, aimedAfter = math.huge, math.huge
	local fired = false

	for frame = 0, LENGTH / DT do
		local time = frame * DT
		local target = if time > OPENS and time < CLOSES then TARGET else nil
		pilot:step(DT, goalAt(time), time > OPENS and time < CLOSES, target)
		local charge = math.clamp((time - FIRES) / Shot.CHARGE + 1, 0, 1)
		if time >= FIRES then
			charge = 0
			if not fired then
				fired = true
				motion:kick()
			end
		end
		local pose = motion:step(DT, {
			root = pilot:root(),
			velocity = pilot:velocity(),
			turn = pilot.turn,
			open = pilot.open,
			target = target,
			charge = charge,
		})
		steps += if motion.landed then 1 else 0

		local frames = rig:solve(pose.hips, pose.joints)
		for side, foot in motion.feet do
			local at = frames["Foot" .. side].Position
			miss = math.max(miss, (at - foot.now.Position).Magnitude)
			if foot.swing then
				standing[side] = nil
			else
				slide = math.max(slide, (at - (standing[side] or at)).Magnitude)
				standing[side] = at
			end
		end

		if pilot.aimed > 0.5 + Shot.CHARGE and aimedAfter == math.huge then
			aimedAfter = time - OPENS
			local mouth = frames.Muzzle
			astray = math.deg(math.acos(math.min(-mouth.UpVector:Dot(Shot.direction(mouth.Position, TARGET)), 1)))
		end

		for name, joint in pose.joints do
			if joint ~= joint then
				table.insert(problems, `{name} is not a number at {time}`)
			elseif before and not FREE[name] and not string.find(name, "^Flap") then
				local _, angle = before[name]:ToObjectSpace(joint):ToAxisAngle()
				local speed = math.deg(math.abs(angle)) / DT
				if speed > fastest then
					fastest, fastestName = speed, name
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
	if fastest > MOST_SPEED then
		table.insert(problems, `{fastestName} jumps`)
	end
	if pilot.open ~= 0 or (pilot.position - goalAt(LENGTH).Position).Magnitude > 1 then
		table.insert(problems, "it did not close the cannon or did not arrive")
	end
	if astray > MOST_ASTRAY then
		table.insert(problems, `the barrel is {astray} degrees astray`)
	end
	local result = if #problems == 0 then "PASS" else `FAIL ({table.concat(problems, "; ")})`
	return `{result}: {steps} steps, slide {slide}, miss {miss}, fastest {fastestName} {math.round(fastest)} deg/s, `
		.. `could fire after {aimedAfter} s, {astray} degrees astray`
end
