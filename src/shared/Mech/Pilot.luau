--!strict
-- What the mech is doing: where it walks to, how far its cannon is open and what it aims at. It stops before the cannon
-- opens, and closes the cannon before it walks; with a driver it also walks slowly behind the open cannon. Server and
-- clients run the same numbers; Motion.luau turns them into a pose. The speeds here are those of a robot of pace 1.

local Field = require(script.Parent.Field)
local Fight = require(script.Parent.Fight)
local Robots = require(script.Parent.Robots)

local Pilot = {}
Pilot.__index = Pilot

local SPEED = 6.4
local ACCELERATION = 5
-- Gentler than it could, to stop at the goal.
local BRAKING = 0.6 * ACCELERATION
local TURN = math.rad(38)
local TURN_ACCELERATION = math.rad(90)
local NEAR = 0.4
-- With the cannon out it turns on the spot, slower, until it points at the target this well.
local AIM_TURN = math.rad(30)
local AIMED = math.rad(1)

-- With a driver: quicker, and with the cannon out it walks to all sides while the body follows the aim. The barrel makes up
-- for what the body is off.
local DRIVE_SPEED, DRIVE_CANNON_SPEED = 11, 4.5
local DRIVE_ACCELERATION = 16
local DRIVE_TURN, DRIVE_AIM_TURN = math.rad(75), math.rad(55)
local DRIVE_TURN_ACCELERATION = math.rad(220)
local DRIVE_AIMED = math.rad(5)
-- Behind the shield it looks at the target too; into a punch it turns fast.
local GUARD_SPEED = 5
local GUARD_TURN, PUNCH_TURN = math.rad(110), math.rad(190)
local TURN_ACCELERATION_FIGHT = math.rad(700)
-- With an enemy to punch it turns as fast as it must to look at it after this share of the time until the hit.
local FACES = 0.6
local TURN_ACCELERATION_PUNCH = math.rad(4000)
-- After a dash it goes on with this speed.
local DASH_END = 14
-- Quicker than this it only is on its thrusters: when they go out, it comes to its usual speed at this rate.
local QUICKEST, SKID = 15, 110
-- What a hit adds to the speed is gone at this rate.
local PUSH_DRAG = 17

local FLAT = Vector3.new(1, 0, 1)
-- A client remembers this many seconds of its own way.
local MEMORY = 2
-- Further off than this it jumps to where the server says.
local LOST = 12

-- The whole opening of the cannon in seconds; closing runs the same way back, faster.
Pilot.OPEN = 3.2
local CLOSE_SPEED = 1.35

type Data = {
	robot: Robots.Robot,
	-- Frozen: everything goes slower.
	chilled: boolean,
	dashing: boolean,
	boosting: boolean,
	lunging: boolean,
	position: Vector3,
	yaw: number,
	speed: number,
	flow: Vector3,
	turn: number,
	-- Thrown by a hit or by its own punch; while `stun` runs it does not obey.
	push: Vector3,
	stun: number,
	-- How fast it was thrown against the wall or a cover in this step, and on which side of it that stands.
	slam: number,
	against: Vector3,
	-- Seconds into the opening of the cannon, 0 to OPEN.
	open: number,
	-- Seconds it has been pointing at its target.
	aimed: number,
	trail: { { at: number, position: Vector3, yaw: number } },
}
-- What the driver holds. `move` is where to go, flat and up to 1 long; `punch`, `power` and `boost` are the seconds since they
-- began, `way` is where the boost goes, and `foe` stands where the punch goes.
export type Order = {
	move: Vector3,
	cannon: boolean,
	target: Vector3?,
	guard: boolean,
	punch: number?,
	power: number?,
	boost: number?,
	way: Vector3?,
	foe: Vector3?,
}
export type Pilot = typeof(setmetatable({} :: Data, Pilot))

local function yawOf(direction: Vector3): number
	return math.atan2(-direction.X, -direction.Z)
end

local function difference(from: number, to: number): number
	return (to - from + math.pi) % (2 * math.pi) - math.pi
end

local function approach(value: number, target: number, step: number): number
	return if math.abs(target - value) <= step then target else value + math.sign(target - value) * step
end

local function nudge(value: Vector3, target: Vector3, step: number): Vector3
	local change = target - value
	return if change.Magnitude <= step then target else value + change.Unit * step
end

function Pilot.new(start: CFrame, robot: Robots.Robot, open: number?): Pilot
	return setmetatable(
		{
			robot = robot,
			chilled = false,
			dashing = false,
			boosting = false,
			lunging = false,
			position = start.Position,
			yaw = yawOf(start.LookVector),
			speed = 0,
			flow = Vector3.zero,
			turn = 0,
			push = Vector3.zero,
			stun = 0,
			slam = 0,
			against = Vector3.zero,
			open = open or 0,
			aimed = 0,
			trail = {},
		} :: Data,
		Pilot
	)
end

function Pilot.root(self: Pilot): CFrame
	return CFrame.new(self.position) * CFrame.Angles(0, self.yaw, 0)
end

function Pilot.velocity(self: Pilot): Vector3
	return self.flow + self.push
end

function Pilot.shove(self: Pilot, speed: Vector3, stun: number)
	self.push += speed * FLAT
	self.stun = math.max(self.stun, stun)
end

-- How quick it is now, 1 for the first robot: on its feet, and in turning, where the slow ones are not that slow.
local function pace(self: Pilot): (number, number)
	local quick = self.robot.pace * (if self.chilled then Fight.CHILLED else 1)
	return quick, (1 + quick) / 2
end

local function moveCannon(self: Pilot, dt: number, out: boolean)
	local time = dt * self.robot.opening * (if self.chilled then Fight.CHILLED else 1)
	self.open = if out then math.min(self.open + time, Pilot.OPEN) else math.max(self.open - time * CLOSE_SPEED, 0)
end

local function fade(self: Pilot, dt: number)
	self.stun = math.max(self.stun - dt, 0)
	self.push = nudge(self.push, Vector3.zero, PUSH_DRAG * dt)
end

-- Something hard stands on the other side of `out`: only what moves along it is left.
local function stop(self: Pilot, out: Vector3)
	self.flow -= out * math.min(self.flow:Dot(out), 0)
	self.push -= out * math.min(self.push:Dot(out), 0)
end

-- Out of the covers and not over the edge.
local function contain(self: Pilot, field: Field.Field, before: Vector3)
	local thick = Fight.thick(self.robot)
	local function hit(out: Vector3)
		local speed = -self.push:Dot(out)
		if speed > self.slam then
			self.slam, self.against = speed, -out
		end
		stop(self, out)
	end
	for _, cover in field.covers do
		local offset = (self.position - cover.position) * FLAT
		if cover.standing and offset.Magnitude < cover.radius + thick then
			local out = if offset.Magnitude > 0.01 then offset.Unit else -self:root().LookVector
			local place = cover.position + out * (cover.radius + thick)
			self.position = Vector3.new(place.X, self.position.Y, place.Z)
			hit(out)
		end
	end
	-- Once outside, it only can't go further.
	local most = math.max(field.radius, ((before - field.center) * FLAT).Magnitude)
	local out = (self.position - field.center) * FLAT
	if out.Magnitude > most then
		self.position += out.Unit * (most - out.Magnitude)
		hit(-out.Unit)
	end
end

-- Not into another mech: it slides along it instead.
function Pilot.apart(self: Pilot, other: Vector3, distance: number)
	local offset = (self.position - other) * FLAT
	if offset.Magnitude >= distance then
		return
	end
	local out = if offset.Magnitude > 0.01 then offset.Unit else -self:root().LookVector
	self.position = Vector3.new(other.X, self.position.Y, other.Z) + out * distance
	stop(self, out)
end

-- Where it comes to stand when nobody drives it any more.
function Pilot.rest(self: Pilot, field: Field.Field): CFrame
	local walking = math.min(self.speed, SPEED * pace(self))
	local distance = walking ^ 2 / (2 * BRAKING) + (self.speed ^ 2 - walking ^ 2) / (2 * DRIVE_ACCELERATION)
	local place = Field.open(field, self:root() * Vector3.new(0, 0, -distance), Fight.thick(self.robot))
	return self:root().Rotation + place
end

-- How far the body has to turn until the cannon points at the target.
local function offTarget(self: Pilot, target: Vector3): number
	-- The cannon is on the right of the body, so the body looks past the target on the left.
	local way = (target - self.position) * FLAT
	local beside = math.asin(math.clamp(self.robot.muzzle.X * self.robot.scale / math.max(way.Magnitude, 1), 0, 0.9))
	return difference(self.yaw, yawOf(way) + beside)
end

function Pilot.step(self: Pilot, dt: number, goal: CFrame, cannon: boolean, target: Vector3?, field: Field.Field)
	fade(self, dt)
	self.slam = 0
	local before = self.position
	local quick, agile = pace(self)
	local distance = ((goal.Position - self.position) * FLAT).Magnitude
	local way = Field.way(field, self.position, goal.Position, Fight.thick(self.robot))
	local stay = cannon or self.open > 0

	local turn = 0
	local aimed = false
	if self.stun > 0 then
		stay = true
	elseif cannon and target and self.open >= Pilot.OPEN then
		local off = offTarget(self, target)
		turn = math.clamp(off * 3, -AIM_TURN * agile, AIM_TURN * agile)
		aimed = math.abs(off) < AIMED
	elseif not stay then
		local off = difference(self.yaw, yawOf(if distance > NEAR then way else goal.LookVector))
		turn = math.clamp(off * 2.2, -TURN * agile, TURN * agile)
	end
	self.aimed = if aimed then self.aimed + dt else 0
	self.turn = approach(self.turn, turn, TURN_ACCELERATION * dt)
	self.yaw += self.turn * dt

	local speed = 0
	if not stay and distance > NEAR then
		-- Slower while it still looks elsewhere, and early enough to stop at the goal.
		local ahead = math.max(0, math.cos(difference(self.yaw, yawOf(way))))
		speed = math.min(SPEED * quick * ahead ^ 3, math.sqrt(2 * BRAKING * distance))
	end
	-- A driver may have left it running.
	local rate = if self.speed > SPEED * quick then DRIVE_ACCELERATION else ACCELERATION
	self.speed = approach(self.speed, speed, rate * dt)
	self.flow = nudge(self.flow, self:root().LookVector * self.speed, DRIVE_ACCELERATION * dt)
	local place = self.position + self:velocity() * dt
	self.position = Vector3.new(place.X, goal.Position.Y, place.Z)
	contain(self, field, before)

	if not cannon or self.speed < 0.1 and math.abs(self.turn) < 0.02 then
		moveCannon(self, dt, cannon)
	end
end

-- The same with a driver, a player or the computer.
function Pilot.drive(self: Pilot, dt: number, order: Order, field: Field.Field)
	fade(self, dt)
	self.slam = 0
	local before = self.position
	local quick, agile = pace(self)
	local strikes, turning, dash = Fight.moves(self.robot, order.punch, order.power)
	local cannon, target = order.cannon, order.target
	local foe = if order.punch and not cannon and self.stun <= 0 then order.foe else nil
	local lunge = Vector3.zero
	local way = order.way
	local boost = if order.boost
			and way
			and self.stun <= 0
		then Fight.boostSpeed(self.robot, order.boost, dt) * (if self.chilled then Fight.CHILLED else 1)
		else 0
	local wish = if self.stun > 0 then Vector3.zero else order.move * FLAT
	if wish.Magnitude > 1 then
		wish = wish.Unit
	end

	local turn, flow = 0, Vector3.zero
	local aimed = false
	local turnRate = DRIVE_TURN_ACCELERATION
	if cannon or order.guard or strikes then
		flow = wish * (quick * (if cannon then DRIVE_CANNON_SPEED else GUARD_SPEED))
		if foe then
			local offset = (foe - self.position) * FLAT
			local left, speed = Fight.lunges(self.robot, order.punch :: number, offset.Magnitude)
			local off = difference(self.yaw, yawOf(offset))
			local most = if left then math.max(PUNCH_TURN, math.abs(off) / math.max(left * FACES, 0.05)) else PUNCH_TURN
			turnRate = TURN_ACCELERATION_PUNCH
			turn = math.clamp(off * 8, -most, most)
			if speed > 0 then
				lunge = offset.Unit * speed
			end
		elseif target and self.stun <= 0 then
			local off, most
			if cannon then
				off, most = offTarget(self, target), DRIVE_AIM_TURN * agile
			else
				off = difference(self.yaw, yawOf(target - self.position))
				most = if strikes then PUNCH_TURN * turning else GUARD_TURN * agile
				turnRate = TURN_ACCELERATION_FIGHT
			end
			turn = math.clamp(off * (if strikes then 8 else 4), -most, most)
			-- After a boost the barrel has to settle again.
			aimed = cannon and boost <= 0 and self.open >= Pilot.OPEN and math.abs(off) < DRIVE_AIMED
		end
	elseif boost <= 0 and wish.Magnitude > 0.1 then
		local off = difference(self.yaw, yawOf(wish))
		turn = math.clamp(off * 3.5, -DRIVE_TURN * agile, DRIVE_TURN * agile)
		local slower = math.max(0, math.cos(off)) ^ 2 * (1 - 0.5 * self.open / Pilot.OPEN)
		flow = self:root().LookVector * (DRIVE_SPEED * quick * wish.Magnitude * slower)
	end
	self.aimed = if aimed then self.aimed + dt else 0
	self.turn = approach(self.turn, turn, turnRate * dt)
	self.yaw += self.turn * dt

	-- Brakes in front of the edge of the field.
	local out = (self.position - field.center) * FLAT
	if out.Magnitude > 1 then
		local room = math.max(field.radius - out.Magnitude, 0)
		local tooFast = flow:Dot(out.Unit) - math.sqrt(DRIVE_ACCELERATION * room)
		if tooFast > 0 then
			flow -= out.Unit * tooFast
		end
	end

	if dash > 0 then
		self.flow = self:root().LookVector * dash
	elseif self.dashing then
		self.flow = self:root().LookVector * math.min(self.flow.Magnitude, DASH_END)
	elseif boost > 0 and way then
		-- To any side, without turning.
		self.flow = way * boost
	elseif lunge.Magnitude > flow.Magnitude then
		self.flow = lunge
	else
		if self.boosting and self.flow.Magnitude > 0 then
			-- Also when a hit has cut it off: never on with the speed of the jets.
			self.flow = self.flow.Unit * math.min(self.flow.Magnitude, Fight.boostEnd(self.robot))
		end
		local rate = if self.lunging or self.flow.Magnitude > QUICKEST
			then SKID
			else DRIVE_ACCELERATION * math.max(quick, 1)
		self.flow = nudge(self.flow, flow, rate * dt)
	end
	self.dashing, self.boosting = dash > 0, boost > 0
	self.lunging = lunge.Magnitude > flow.Magnitude or self.lunging and self.flow ~= flow
	self.position += self:velocity() * dt
	contain(self, field, before)
	self.speed = math.max(self.flow:Dot(self:root().LookVector), 0)

	moveCannon(self, dt, cannon)
end

-- The driver's own client: writes down where it is now, by the clock of the server.
function Pilot.remember(self: Pilot, now: number)
	table.insert(self.trail, { at = now, position = self.position, yaw = self.yaw })
	while self.trail[1].at < now - MEMORY do
		table.remove(self.trail, 1)
	end
end

-- The driver's own client is ahead of the server. So it compares what the server says with where it was itself at that
-- moment (`stamp`), and moves only by the difference.
function Pilot.reconcile(self: Pilot, stamp: number, root: CFrame, open: number)
	local trail = self.trail
	local i = #trail
	while i > 0 and trail[i].at > stamp do
		i -= 1
	end
	if i == 0 or i == #trail then
		self:correct(root, open)
		return
	end
	local a, b = trail[i], trail[i + 1]
	local share = (stamp - a.at) / math.max(b.at - a.at, 1e-6)
	local offset = root.Position - a.position:Lerp(b.position, share)
	local turned = difference(a.yaw + difference(a.yaw, b.yaw) * share, yawOf(root.LookVector))
	local part = if offset.Magnitude > LOST then 1 else 0.3
	offset *= part
	turned *= part
	self.position += offset
	self.yaw += turned
	for _, step in trail do
		step.position += offset
		step.yaw += turned
	end
	if math.abs(open - self.open) > 0.6 then
		self.open = open
	end
end

-- Pulls a client's copy towards what the server says; far off, it jumps there.
function Pilot.correct(self: Pilot, root: CFrame, open: number)
	local offset = root.Position - self.position
	local share = if offset.Magnitude > LOST then 1 else 0.25
	self.position += offset * share
	self.yaw += difference(self.yaw, yawOf(root.LookVector)) * share
	if math.abs(open - self.open) > 0.6 then
		self.open = open
	end
end

return Pilot
