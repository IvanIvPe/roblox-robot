--!strict
-- How the mech moves: breathing, heavy steps, the right arm that turns into the snow cannon, and the fight: the punch with
-- the drill, the shield, being hit, falling on its knees and winning.
-- Every pose is computed, there are no recorded animations. A foot on the ground stays exactly where it was put, and the
-- legs bend to reach it. Pure numbers: `step` returns where the hips are and how far each joint is turned.

local Fight = require(script.Parent.Fight)
local Rig = require(script.Parent.Rig)
local Shot = require(script.Parent.Shot)

local Motion = {}
Motion.__index = Motion

export type Input = {
	-- The point on the ground under the mech, looking where it looks.
	root: CFrame,
	velocity: Vector3,
	turn: number,
	-- Seconds into the opening of the cannon.
	open: number,
	-- What the open cannon points at, and how full it is, 0 to 1.
	target: Vector3?,
	charge: number,
	-- Seconds into a punch, nil without one.
	punch: number?,
	guard: boolean?,
	down: boolean?,
	cheer: boolean?,
}
export type Pose = { hips: CFrame, joints: { [string]: CFrame } }

type Foot = {
	name: string,
	home: CFrame,
	stance: CFrame,
	now: CFrame,
	planted: CFrame,
	from: CFrame,
	-- 0 to 1 while the foot is in the air, nil on the ground.
	swing: number?,
}
type Spring = { value: number, speed: number }
type Data = {
	rig: Rig.Rig,
	rest: { [string]: CFrame },
	feet: { [string]: Foot },
	last: string,
	wait: number,
	-- 0 walking, 1 running, and the times of the step it is taking.
	pace: number,
	air: number,
	down: number,
	time: number,
	-- Seconds into the opening of the cannon.
	cannon: number,
	locked: boolean,
	spin: number,
	-- Set for one step when a foot comes down.
	landed: string?,
	-- How hard, 0 to 1.
	weight: number,
	dip: Spring,
	sway: Spring,
	surge: Spring,
	lean: Spring,
	twist: Spring,
	moving: Spring,
	-- The barrel up and to the left, and how far the shot throws everything back.
	pitch: Spring,
	side: Spring,
	recoil: Spring,
	-- The fight, all 0 to 1: drawn back, thrown forward, behind the shield, arms up after a win; and what a hit does.
	wind: Spring,
	strike: Spring,
	shield: Spring,
	cheer: Spring,
	flinch: Spring,
	roll: Spring,
	-- 0 standing, 1 on its knees.
	kneel: number,
	-- The speed that the feet expect: a hit changes the real one at once, a foot in the air can't follow that.
	expected: Vector3,
	-- Set for one step when the knees hit the ground.
	fell: boolean,
	drill: number,
	drillSpeed: number,
}
export type Motion = typeof(setmetatable({} :: Data, Motion))

local angles, rad = CFrame.Angles, math.rad
local IDENTITY = CFrame.new()

local HIPS = 16.4
local THIGH, SHIN = 6.5, 6.5
local HIP_DROP = 0.8
local REACH = THIGH + SHIN - 0.12

-- Steps: time in the air, time with both feet down, height. Above WALK studs per second the steps get quicker, not longer.
local AIR, DOWN, LIFT = 0.62, 0.16, 2.1
local QUICK_AIR, QUICK_DOWN = 0.44, 0.07
local WALK, RUN = 6.4, 11

-- The punch: when the arm is thrown and when it is pulled back, in seconds.
local THROW, PULL_BACK = 0.3, 0.74
-- On its knees: height of the hips, feet back and up, toes down.
local KNEEL_HIPS = 8.1
local KNEEL_FOOT = CFrame.new(0, 1.9, 6.3) * CFrame.Angles(-1.05, 0, 0)
local FALL_TIME, RISE_TIME = 0.95, Fight.RISE

local function smooth(t: number): number
	return t * t * t * (t * (t * 6 - 15) + 10)
end

-- Shoots a little past the end and comes back: the "clack" of a part that locks.
local function outBack(t: number): number
	local s = 2.1
	return 1 + (s + 1) * (t - 1) ^ 3 + s * (t - 1) ^ 2
end

local function spring(value: number): Spring
	return { value = value, speed = 0 }
end

local function pull(s: Spring, target: number, frequency: number, damping: number, dt: number): number
	local w = 2 * math.pi * frequency
	s.speed += (w * w * (target - s.value) - 2 * damping * w * s.speed) * dt
	s.value += s.speed * dt
	return s.value
end

local function flat(frame: CFrame): CFrame
	local look = frame.LookVector * Vector3.new(1, 0, 1)
	return CFrame.lookAlong(frame.Position, look.Unit)
end

-- Stands on `planted`, facing sideways as in the rest pose.
local function placeUnder(root: CFrame, home: CFrame): CFrame
	return root * home
end

function Motion.new(rig: Rig.Rig, root: CFrame): Motion
	local rest = rig:solve(CFrame.new(0, HIPS, 0), {})
	local feet = {}
	for side, stance in
		{
			-- With the cannon out: right foot back, left foot forward, both wider.
			R = CFrame.new(0.9, 0, 3.1) * angles(0, rad(-16), 0),
			L = CFrame.new(-0.5, 0, -2.6) * angles(0, rad(4), 0),
		} :: { [string]: CFrame }
	do
		local name = "Foot" .. side
		local sole = math.huge
		for _, solid in rig.byName[name].shape.paint do
			for _, p in solid.points do
				sole = math.min(sole, p.Y)
			end
		end
		local frame = flat(rest[name])
		local home = frame - Vector3.yAxis * (frame.Position.Y + sole)
		local place = placeUnder(root, home)
		feet[side] = {
			name = name,
			home = home,
			stance = stance,
			now = place,
			planted = place,
			from = place,
			swing = nil :: number?,
		}
	end

	local joints = {}
	for _, piece in rig.pieces do
		joints[piece.name] = piece.joint
	end

	return setmetatable(
		{
			rig = rig,
			rest = joints,
			feet = feet,
			last = "L",
			wait = 0,
			pace = 0,
			air = AIR,
			down = DOWN,
			time = 0,
			cannon = 0,
			locked = false,
			spin = 0,
			landed = nil :: string?,
			weight = 0,
			pitch = spring(0),
			side = spring(0),
			recoil = spring(0),
			wind = spring(0),
			strike = spring(0),
			shield = spring(0),
			cheer = spring(0),
			flinch = spring(0),
			roll = spring(0),
			kneel = 0,
			expected = Vector3.zero,
			fell = false,
			drill = 0,
			drillSpeed = 0,
			dip = spring(0),
			sway = spring(0),
			surge = spring(0),
			lean = spring(0),
			twist = spring(0),
			moving = spring(0),
		} :: Data,
		Motion
	)
end

-- Where a foot belongs when the mech stands on `root`.
local function homeOf(self: Motion, foot: Foot, root: CFrame): CFrame
	local wide = math.clamp(math.max(self.cannon / 0.5, self.shield.value * 0.8, self.strike.value * 0.6), 0, 1)
	if wide > 0 then
		local offset = IDENTITY:Lerp(foot.stance, wide)
		return placeUnder(root, CFrame.new(offset.Position) * foot.home * offset.Rotation)
	end
	return placeUnder(root, foot.home)
end

-- Falls on its knees, or gets up again. Returns whether the knees carry it.
local function kneel(self: Motion, dt: number, input: Input): boolean
	self.fell = false
	local before = self.kneel
	if input.down then
		if before == 0 then
			for _, foot in self.feet do
				foot.swing, foot.planted = nil, foot.now
			end
		end
		self.kneel = math.min(before + dt / FALL_TIME, 1)
		if before < 1 and self.kneel == 1 then
			self.fell = true
			self.lean.speed -= 1.6
			self.dip.speed -= 4
			-- From here it gets up on its own two feet.
			for _, foot in self.feet do
				foot.planted = homeOf(self, foot, input.root)
			end
		end
	else
		self.kneel = math.max(before - dt / RISE_TIME, 0)
	end
	if self.kneel == 0 then
		return false
	end
	local share = smooth(self.kneel)
	for _, foot in self.feet do
		foot.now = foot.planted:Lerp(placeUnder(input.root, foot.home) * KNEEL_FOOT, share)
	end
	return true
end

local function stepFeet(self: Motion, dt: number, input: Input)
	self.landed = nil
	self.expected = self.expected:Lerp(input.velocity, 1 - math.exp(-dt * 12))
	if kneel(self, dt, input) then
		return
	end
	local moving = input.velocity.Magnitude > 0.3 or math.abs(input.turn) > rad(4)

	local inAir: Foot?
	for _, foot in self.feet do
		if foot.swing then
			inAir = foot
		end
	end

	if not inAir then
		self.wait -= dt
		if self.wait <= 0 then
			-- Walking: the other foot. Standing: only a foot that is out of its place.
			local best, most = nil :: string?, 0.45
			for side, foot in self.feet do
				local home = homeOf(self, foot, input.root)
				local off = (home.Position - foot.planted.Position).Magnitude
					+ 2.5 * math.acos(math.clamp(home.LookVector:Dot(foot.planted.LookVector), -1, 1))
				if off > most then
					best, most = side, off
				end
			end
			if moving then
				best = if self.last == "L" then "R" else "L"
			end
			if best then
				local foot = self.feet[best]
				foot.swing = 0
				foot.from = foot.planted
				self.last = best
				self.pace = math.clamp((input.velocity.Magnitude - WALK) / (RUN - WALK), 0, 1)
				self.air = AIR + (QUICK_AIR - AIR) * self.pace
				self.down = DOWN + (QUICK_DOWN - DOWN) * self.pace
			end
		end
	end

	for side, foot in self.feet do
		local swing = foot.swing
		if swing then
			swing = math.min(swing + dt / self.air, 1)
			-- Put it down ahead, so that the body passes over it while it stands.
			local ahead = (1 - swing) * self.air + (self.air + 2 * self.down) / 2
			local future = CFrame.new(input.root.Position + self.expected * ahead)
				* input.root.Rotation
				* angles(0, input.turn * ahead, 0)
			local target = homeOf(self, foot, future)
			local t = smooth(swing)
			local height = if swing < 0.6
				then math.sin(swing / 0.6 * math.pi / 2)
				else math.cos((swing - 0.6) / 0.4 * math.pi / 2)
			-- Long steps go higher; a small correction is only a short lift.
			local span = (target.Position - foot.from.Position).Magnitude
			local lift = LIFT * math.clamp(0.4 + span / 7, 0.4, 1)
			local tilt = -0.42 * math.sin(math.clamp(swing / 0.45, 0, 1) * math.pi)
				+ 0.2 * math.sin(math.clamp((swing - 0.4) / 0.6, 0, 1) * math.pi)
			foot.now = (foot.from:Lerp(target, t) + Vector3.yAxis * (lift * height))
				* angles(tilt * math.clamp(span / 4, 0.2, 1), 0, 0)
			if swing >= 1 then
				foot.swing = nil
				foot.planted = target
				foot.now = target
				self.wait = self.down
				self.landed = side
				self.weight = math.clamp(span / 5, 0.35, 1)
				self.dip.speed -= 5.5 * math.clamp(span / 5, 0.35, 1)
				self.lean.speed -= 0.35 * math.clamp(span / 5, 0.3, 1)
			else
				foot.swing = swing
			end
		else
			foot.now = foot.planted
		end
	end
end

-- Turns a joint so that its piece gets the direction `wanted` in the world.
local function towards(frame: CFrame, wanted: CFrame): CFrame
	return frame.Rotation:Inverse() * wanted.Rotation
end

-- A bone that hangs along `down` with its front towards `front`.
local function bone(down: Vector3, front: Vector3): CFrame
	local y = -down
	local z = -(front - y * front:Dot(y)).Unit
	return CFrame.fromMatrix(Vector3.zero, y:Cross(z), y, z)
end

-- The same for a bone that turns around the axis `right`. It may point anywhere: on its knees the shin points back, where
-- a front would flip over.
local function hinged(down: Vector3, right: Vector3): CFrame
	return CFrame.fromMatrix(Vector3.zero, right, -down, right:Cross(-down))
end

local function leg(self: Motion, side: string, hips: CFrame, joints: { [string]: CFrame })
	local foot = self.feet[side]
	local rest = self.rest
	local hip = hips * rest["Thigh" .. side]
	local ankle = foot.now
	local front = ankle.LookVector * Vector3.new(1, 0, 1) + hips.LookVector * Vector3.new(0.6, 0, 0.6)

	local line = ankle.Position - hip.Position
	local distance = math.clamp(line.Magnitude, 4, REACH)
	local direction = line.Unit
	local toFront = (front - direction * front:Dot(direction)).Unit
	local bend = math.acos(math.clamp((THIGH ^ 2 + distance ^ 2 - SHIN ^ 2) / (2 * THIGH * distance), -1, 1))
	local thighDown = direction * math.cos(bend) + toFront * math.sin(bend)
	local knee = hip.Position + thighDown * THIGH
	local shinDown = (hip.Position + direction * distance - knee).Unit
	local right = direction:Cross(toFront)

	local thigh = towards(hip, hinged(thighDown, right))
	joints["Thigh" .. side] = thigh
	local shinFrame = hip * thigh * rest["Shin" .. side]
	local shin = towards(shinFrame, hinged(shinDown, right))
	joints["Shin" .. side] = shin
	local footFrame = shinFrame * shin * rest["Foot" .. side]
	joints["Foot" .. side] = towards(footFrame, ankle)

	-- The armour over the thigh makes room when the leg comes up.
	local inHips = hips:VectorToObjectSpace(thighDown)
	local raised = math.atan2(-inHips.Z, -inHips.Y)
	for name, share in { Skirt = 0.8, HipGuard = 0.45 } do
		local frame = rest[name .. side].Rotation
		local turn = math.clamp((raised - 0.12) * share, -0.1, 1)
		joints[name .. side] = frame:Inverse() * angles(turn, 0, 0) * frame
	end
end

local UP = Vector3.yAxis
local SHIELD_TURN = angles(0, rad(-90), 0)
-- From the middle of the shield to its joint.
local SHIELD_JOINT = CFrame.new(2.4, 0.8, 0)

-- What the arms do in a fight, laid over what they do anyway. Directions are seen from the mech: right, up, back.
local function fightArms(self: Motion, input: Input, chest: CFrame, joints: { [string]: CFrame }, breath: number)
	local rest = self.rest
	local root = input.root
	local knees = smooth(self.kneel)
	local wind, strike = math.clamp(self.wind.value, 0, 1), self.strike.value
	local cheer, shield = self.cheer.value, self.shield.value

	-- Turns the two bones of an arm towards `upper` and then towards what `lower` says for that elbow.
	local function reach(
		side: string,
		weight: number,
		upper: Vector3,
		front: Vector3,
		lower: (elbow: Vector3) -> Vector3
	)
		if math.abs(weight) < 1e-3 then
			return
		end
		local shoulder = chest * rest["UpperArm" .. side]
		local arm = towards(shoulder, root.Rotation * bone(upper.Unit, front))
		joints["UpperArm" .. side] = joints["UpperArm" .. side]:Lerp(arm, weight)
		local elbow = shoulder * joints["UpperArm" .. side] * rest["Forearm" .. side]
		local way = lower(root:PointToObjectSpace(elbow.Position)).Unit
		local forearm = towards(elbow, root.Rotation * bone(way, front))
		joints["Forearm" .. side] = joints["Forearm" .. side]:Lerp(forearm, weight)
	end

	-- Drawn back beside the body, then thrown at the chest of the enemy. Near an enemy the elbow stays back.
	reach("R", wind, Vector3.new(0.42, -0.6, 0.68), UP, function()
		return Vector3.new(0.04, 0.22, -1)
	end)
	local aim = Vector3.new(0, 21, -28)
	if input.target then
		local at = root:PointToObjectSpace(input.target)
		aim = Vector3.new(math.clamp(at.X, -9, 9), 21, math.min(at.Z, -14))
	end
	local near = math.clamp((29 + aim.Z) / 11, 0, 1)
	reach("R", strike, Vector3.new(-0.12, -0.1, -1):Lerp(Vector3.new(0.4, -0.7, 0.4), near), UP, function(elbow)
		return aim - elbow
	end)

	-- The left arm goes up in front of the chest and the plough blade slides from the shoulder in front of it.
	reach("L", shield, Vector3.new(0.18, -0.5, -0.85), -Vector3.xAxis, function()
		return Vector3.new(0.42, 0.9, -0.2)
	end)
	joints.HandL = joints.HandL:Lerp(angles(0, 0, 0.35), shield)
	if shield > 1e-3 then
		local shoulder = chest * rest.ShoulderL * rest.Plough
		local elbow = chest * rest.UpperArmL * joints.UpperArmL * rest.ForearmL * joints.ForearmL
		local middle = elbow * Vector3.new(0, -3.4, 0) + root:VectorToWorldSpace(Vector3.new(0.6, 0.1 * breath, -3.1))
		local place = CFrame.new(middle) * root.Rotation * angles(0.08, 0, 0) * SHIELD_TURN * SHIELD_JOINT
		joints.Plough = (joints.Plough or IDENTITY):Lerp(shoulder:ToObjectSpace(place), shield)
	end

	-- The winner lifts the drill to the sky.
	reach("R", cheer, Vector3.new(0.62, 0.42, -0.35), -Vector3.zAxis, function()
		return Vector3.new(0.1, 1, -0.12)
	end)
	reach("L", cheer * 0.8, Vector3.new(-0.6, -0.6, 0.1), -Vector3.zAxis, function()
		return Vector3.new(-0.1, -0.35, -0.8)
	end)

	-- A hit throws the arms out.
	local thrown = math.clamp(self.flinch.value, -0.4, 1) * (1 - knees)
	joints.UpperArmL *= angles(-0.2 * thrown, 0, -0.5 * thrown)
	joints.UpperArmR *= angles(-0.2 * thrown, 0, 0.4 * thrown)

	-- On its knees it leans on the drill, the other arm hangs.
	reach("R", knees, Vector3.new(0.5, -0.8, -0.35), -Vector3.zAxis, function(elbow)
		-- The tip of the drill rests on the ground.
		local fall = math.clamp(elbow.Y / 16.6, 0.1, 0.95)
		return Vector3.new(0.28 * math.sqrt(1 - fall * fall), -fall, -0.96 * math.sqrt(1 - fall * fall))
	end)
	reach("L", knees, Vector3.new(-0.18, -1, -0.05), -Vector3.zAxis, function()
		return Vector3.new(0.05, -1, -0.3)
	end)
end

-- The shot: throws the arm, the trunk and the hips back. The feet stay.
function Motion.kick(self: Motion)
	self.recoil.speed += 19
	self.surge.speed += 15
	self.lean.speed += 2.4
	self.dip.speed -= 7
end

-- A hit throws the body along `way` (in the world); `strength` 1 is a full one.
function Motion.hurt(self: Motion, root: CFrame, way: Vector3, strength: number)
	local push = root:VectorToObjectSpace(way) * strength
	self.lean.speed += push.Z * 3.4
	self.surge.speed += push.Z * 11
	self.sway.speed += push.X * 11
	self.roll.speed -= push.X * 4
	self.flinch.speed += 10 * strength
	self.dip.speed -= 5 * strength
end

function Motion.step(self: Motion, dt: number, input: Input): Pose
	self.time += dt
	local time = self.time
	local rest = self.rest
	local joints: { [string]: CFrame } = {}

	-- The cannon runs along one time line, forwards or backwards; Pilot.OPEN is its end.
	self.cannon = input.open
	local c = input.open
	local function part(from: number, length: number, ease: ((number) -> number)?): number
		return (ease or smooth)(math.clamp((c - from) / length, 0, 1))
	end

	-- Everything locks at once near the end: a jolt through the whole body.
	local locked = c > 2.55
	if locked ~= self.locked then
		self.locked = locked
		if locked then
			self.lean.speed += 0.9
			self.dip.speed -= 3
		end
	end

	stepFeet(self, dt, input)

	-- Charging: the whole mech crouches and trembles. Firing: `recoil` jumps to about 1 and swings out.
	local charge = input.charge
	local tremble = charge * charge
	local recoil = pull(self.recoil, 0, 1.6, 0.5, dt)

	local punch = input.punch
	local wind = pull(self.wind, if punch and punch < THROW then 1 else 0, 2.6, 0.9, dt)
	local strike = pull(self.strike, if punch and punch >= THROW and punch < PULL_BACK then 1 else 0, 3.4, 0.62, dt)
	local shield = pull(self.shield, if input.guard then 1 else 0, 3, 0.85, dt)
	local cheer = pull(self.cheer, if input.cheer then 1 else 0, 1.1, 0.8, dt)
	local flinch = pull(self.flinch, 0, 1.9, 0.5, dt)
	local roll = pull(self.roll, 0, 1.7, 0.45, dt)
	local knees = smooth(self.kneel)

	local root = input.root
	local right, left = root:ToObjectSpace(self.feet.R.now), root:ToObjectSpace(self.feet.L.now)
	local walking =
		pull(self.moving, if input.velocity.Magnitude > 0.3 or math.abs(input.turn) > rad(4) then 1 else 0, 1.2, 1, dt)
	local aiming = part(0.3, 0.85)
	local calm = 1 - math.clamp(math.max(walking, aiming, wind, strike, shield, knees), 0, 1)
	local breath = math.sin(time * 2 * math.pi / 3.8)

	-- The weight goes over the foot that stands.
	local onRight = if self.feet.R.swing then 0.12 elseif self.feet.L.swing then 0.88 else 0.5
	local over = right.Position:Lerp(left.Position, 1 - onRight)
	local sway = pull(self.sway, over.X * 0.42, 1.3, 0.9, dt)
	local surge = pull(
		self.surge,
		(1 - knees) * (((right.Z + left.Z) / 2) * 0.4 + 0.5 * aiming + 1.2 * wind - 2.4 * strike),
		1.3 + 1.6 * math.clamp(strike, 0, 1),
		0.9,
		dt
	)
	local dip = pull(self.dip, 0, 2.1, 0.42, dt)
	local stride = pull(self.twist, math.clamp((left.Z - right.Z) / 6, -1, 1) * (1 - aiming), 2.2, 1, dt)
	local lean = pull(
		self.lean,
		-0.075 * walking * (1 + self.pace) - 0.09 * aiming - 0.05 * charge - 0.05 * shield + 0.06 * cheer,
		1.8,
		0.4,
		dt
	)

	-- Hips: low enough for both feet to reach the ground.
	local height = HIPS
		- 1.15
		- 0.35 * walking
		- 0.75 * aiming
		- 0.35 * charge
		- 0.8 * shield
		- 0.5 * wind
		- 0.7 * strike
		+ 0.1 * breath * (1 - 0.7 * math.max(walking, aiming))
		+ dip
	local place = root * CFrame.new(sway, 0, surge)
	for _, side in { "R", "L" } do
		local foot = self.feet[side]
		local offset = place * angles(0, stride * 0.12, 0) * Vector3.new(rest["Thigh" .. side].X, 0, 0)
			- foot.now.Position
		local away = Vector3.new(offset.X, 0, offset.Z).Magnitude
		local highest = foot.now.Position.Y + math.sqrt(math.max(REACH ^ 2 - away ^ 2, 16)) + HIP_DROP - root.Y
		height = math.min(height, highest - 0.12)
	end
	height += (KNEEL_HIPS + 0.3 * dip - height) * knees
	local tilt = (onRight - 0.5) * 0.07 * walking + 0.3 * roll
	-- The whole body goes into a punch, and turns the left shoulder to the enemy behind the shield.
	local twist = -0.38 * wind + 0.5 * strike - 0.42 * shield
	local hips = place
		* CFrame.new(0, height, 0)
		* angles(lean * 0.35, stride * 0.14 - 0.16 * aiming + 0.25 * twist, tilt)

	leg(self, "R", hips, joints)
	leg(self, "L", hips, joints)

	-- Trunk: turns against the hips; with the cannon the right shoulder goes back.
	local windup = math.sin(math.clamp(c / 0.6, 0, 1) * math.pi)
	joints.Waist = angles(
		lean * 0.35 - 0.06 * strike - 0.24 * knees,
		-stride * 0.13 - 0.08 * aiming - 0.05 * windup + 0.35 * twist,
		-tilt + 0.3 * roll
	)
	joints.Chest = angles(
		lean * 0.6 + 0.022 * breath * calm - 0.05 * windup - 0.1 * strike - 0.42 * knees + 0.12 * cheer,
		-stride * 0.13 - 0.1 * aiming - 0.08 * windup - 0.13 * recoil + 0.75 * twist,
		-tilt * 0.6 + 0.5 * roll
	)
	local waist = hips * rest.Waist * joints.Waist
	local chest = waist * rest.Chest * joints.Chest

	-- The head keeps looking ahead while the body works, and looks around when there is nothing to do.
	local look = angles(
		0.03 * breath
			- 0.03 * aiming
			+ math.noise(time * 0.21, 4.2) * 0.14 * calm
			+ 0.5 * flinch
			- 0.75 * knees
			+ 0.2 * cheer,
		math.noise(time * 0.27, 1.7) * 0.75 * calm - 0.07 * aiming,
		0.05 * aiming
	)
	joints.Head = IDENTITY:Lerp(towards(chest * rest.Head, root.Rotation * look), 0.85)

	-- Left arm: swings against the legs, holds the balance behind the cannon.
	local swing = stride * 0.5
	local armL = angles(swing - 0.05 + 0.02 * breath, 0, -0.03 * breath)
	joints.UpperArmL = armL:Lerp(rest.UpperArmL.Rotation:Inverse() * angles(rad(-34), 0, rad(-40)), aiming)
	joints.ForearmL = angles(0.12 * walking + math.max(0, swing) * 0.7 + 0.03 * breath, 0, 0):Lerp(
		angles(rad(28), 0, rad(10)),
		aiming
	)
	joints.HandL = angles(0.05 * breath, 0, 0.06 * breath):Lerp(angles(rad(-18), 0, rad(-14)), aiming)
	for i = 1, 4 do
		local wave = math.sin(time * 2 * math.pi / 3.8 - i * 0.55)
		local curl = 0.07 * wave * calm + 0.35 * walking - 0.3 * aiming
		joints["FingerL" .. i] = angles(0, 0, curl)
		joints["ClawL" .. i] = angles(0, 0, curl * 0.8)
	end

	-- Right arm: back for a moment, then up until the barrel looks straight ahead.
	local heavy = angles(-stride * 0.2 + 0.015 * breath - 0.34 * windup, 0, 0.03 * walking + 0.012 * breath)
	joints.UpperArmR =
		heavy:Lerp(rest.UpperArmR.Rotation:Inverse() * angles(rad(33) - 0.2 * recoil, 0, rad(24)), aiming)
	local elbow = chest * rest.UpperArmR * joints.UpperArmR * rest.ForearmR
	-- The barrel points where the shot has to leave. Never quite still: it follows the breath, searches a little to the
	-- sides and trembles while it charges.
	local up, aside = rad(2), 0
	if input.target and aiming > 0.95 then
		-- Barrel and elbow lie on one line, and the elbow is what turns.
		local way = root:VectorToObjectSpace(Shot.direction(elbow.Position, input.target))
		up = math.clamp(math.asin(way.Y), -0.62, 0.6)
		aside = math.clamp(math.atan2(-way.X, -way.Z), -0.25, 0.25)
	end
	local pitch = pull(self.pitch, up, 1.4, 1, dt)
	local toSide = pull(self.side, aside, 1.4, 1, dt)
	local yaw = toSide + 0.03 * math.noise(time * 0.3, 7.1) * (1 - charge) + 0.02 * tremble * math.noise(time * 17, 2.3)
	local lift = pitch + lean * 0.25 + 0.009 * breath + 0.1 * recoil + 0.02 * tremble * math.noise(time * 17, 5.9)
	local ahead = (root.Rotation * angles(0, yaw, 0) * angles(lift, 0, 0)).LookVector
	local across = ahead:Cross(Vector3.yAxis).Unit
	local barrel = CFrame.fromMatrix(Vector3.zero, across, -ahead, across:Cross(-ahead))
	local relaxed = angles(0.06 * walking + 0.2 * windup + 0.02 * breath, 0, 0)
	joints.ForearmR = relaxed:Lerp(towards(elbow, barrel), aiming)

	joints.Plough = CFrame.new(0, 0.06 * breath * calm, 0) * angles(0, 0, -0.16 * part(1.9, 0.6, outBack))
	fightArms(self, input, chest, joints, breath)

	-- Shoulder: the three layers fan out to let the arm pass.
	local fan = math.max(part(0.5, 0.5, outBack), 0.7 * strike, cheer)
	local rise = 0.05 * breath * calm
	joints.ScaleR1 = CFrame.new(-0.15 * fan, 0.75 * fan + rise, 0.3 * fan) * angles(0, 0, 0.26 * fan)
	joints.ScaleR2 = CFrame.new(0.2 * fan, 0.45 * fan + rise * 0.6, 0.15 * fan) * angles(0, 0, 0.14 * fan)
	joints.ScaleR3 = CFrame.new(0.55 * fan, 0.15 * fan + rise * 0.3, 0) * angles(0, 0, 0.02 * fan)

	-- Armour plates: they lift in a wave from the front to the back, slide, and the front ones lock open like petals.
	for row = 1, 4 do
		local room = if row > 2 then 0.75 else 1
		for k = 1, 3 do
			local pop = part(0.95 + 0.1 * (3 - k) + 0.04 * row, 0.3, outBack)
			local lock = part(2.1 + 0.07 * k + 0.03 * row, 0.36, outBack)
			local rattle = 0.1 * tremble * math.sin(time * 55 + row * 2 + k)
			local out = 0.95 * pop
				+ 0.45 * recoil
				+ rattle
				- lock * (if k == 1 then 0.75 elseif k == 2 then 0.55 else 0.3)
			local slide = if k == 1 then 0.5 * lock elseif k == 2 then 0.25 * lock else -0.55 * lock
			local open = 0.1 * pop * (1 - math.min(lock, 1))
				+ lock * (if k == 3 then 0.36 elseif k == 2 then 0.1 else 0)
			joints[`Plate{row}{string.sub("ABC", k, k)}`] = CFrame.new(0, slide, -out * room)
				* angles(open * room, 0, 0)
		end
	end

	-- The drill spins, stops and splits; the barrel comes out of the middle.
	local fast = if punch and punch < PULL_BACK then 30 elseif input.cheer then 14 else 0
	self.drillSpeed += (fast - self.drillSpeed) * (1 - math.exp(-dt * (if fast > 0 then 14 else 3)))
	self.drill = (self.drill + self.drillSpeed * dt) % (2 * math.pi)
	local turns = angles(0, -4 * math.pi * part(0.1, 1.15) - self.drill, 0)
	-- The quarters gather around the mouth while it charges, and the shot throws them open.
	local split = part(1.22, 0.5, outBack) - 0.22 * charge + 0.3 * recoil
	for quarter = 1, 4 do
		local side = Vector3.new(math.sqrt(0.5), 0, -math.sqrt(0.5))
		local hinge = (-Vector3.yAxis):Cross(side).Unit
		joints["Drill" .. quarter] = turns
			* CFrame.new(side * (2.35 * split) + Vector3.yAxis * (0.15 * split))
			* CFrame.fromAxisAngle(hinge, rad(33) * split)
	end
	joints.Barrel1 = CFrame.new(0, -6.2 * part(1.5, 0.55, outBack) + 2.2 * recoil, 0)
	joints.Barrel2 = CFrame.new(0, -5 * part(1.85, 0.5, outBack) + 2.4 * recoil, 0)
	for flap = 1, 4 do
		joints["Flap" .. flap] =
			angles(rad(52) * part(2.25 + 0.05 * flap, 0.3, outBack) - 0.35 * charge + 0.45 * recoil, 0, 0)
	end

	-- The snow blower behind it runs up.
	self.spin += dt * (1.1 + 24 * part(1, 1.6) + 26 * charge)
	joints.Intake = CFrame.new(0, 0.55 * part(2, 0.45, outBack) + 0.5 * recoil, 0)
	joints.Impeller = angles(0, self.spin, 0)

	-- Blades on the back: always a little alive, spread wide when the cannon locks.
	local spread = part(2.05, 0.55, outBack) + 0.35 * recoil + 0.6 * strike + 0.8 * cheer - 0.7 * knees
	for i, by in { 9, 1, -11 } do
		local flutter = 0.018 * math.sin(time * 1.65 + i * 0.8) - dip * 0.05
		joints[`Blade{i}R`] = angles(0, -0.12 * spread, rad(by) * spread + flutter)
		joints[`Blade{i}L`] = angles(0, 0.12 * spread, -rad(by) * spread - flutter)
	end

	return { hips = hips, joints = joints }
end

return Motion
