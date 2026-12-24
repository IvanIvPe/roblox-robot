--!strict
-- What the mech is doing: where it walks to, how far its cannon is open and what it aims at. It stops before the cannon
-- opens, and closes the cannon before it walks. Server and clients run the same numbers; Motion.luau turns them into a pose.

local Shot = require(script.Parent.Shot)

local Pilot = {}
Pilot.__index = Pilot

local SPEED = 6.4
local ACCELERATION = 5
local TURN = math.rad(38)
local TURN_ACCELERATION = math.rad(90)
local NEAR = 0.4
-- With the cannon out it turns on the spot, slower, until it points at the target this well.
local AIM_TURN = math.rad(30)
local AIMED = math.rad(1)

-- The whole opening of the cannon in seconds; closing runs the same way back, faster.
Pilot.OPEN = 3.2
local CLOSE_SPEED = 1.35

type Data = {
	position: Vector3,
	yaw: number,
	speed: number,
	turn: number,
	-- Seconds into the opening of the cannon, 0 to OPEN.
	open: number,
	-- Seconds it has been pointing at its target.
	aimed: number,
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

function Pilot.new(start: CFrame, open: number?): Pilot
	return setmetatable(
		{
			position = start.Position,
			yaw = yawOf(start.LookVector),
			speed = 0,
			turn = 0,
			open = open or 0,
			aimed = 0,
		} :: Data,
		Pilot
	)
end

function Pilot.root(self: Pilot): CFrame
	return CFrame.new(self.position) * CFrame.Angles(0, self.yaw, 0)
end

function Pilot.velocity(self: Pilot): Vector3
	return self:root().LookVector * self.speed
end

function Pilot.step(self: Pilot, dt: number, goal: CFrame, cannon: boolean, target: Vector3?)
	local offset = (goal.Position - self.position) * Vector3.new(1, 0, 1)
	local distance = offset.Magnitude
	local stay = cannon or self.open > 0

	local turn = 0
	local aimed = false
	if cannon and target and self.open >= Pilot.OPEN then
		-- The cannon is on the right of the body, so the body looks past the target on the left.
		local way = (target - self.position) * Vector3.new(1, 0, 1)
		local beside = math.asin(math.clamp(Shot.MUZZLE.X / math.max(way.Magnitude, 1), 0, 0.9))
		local off = difference(self.yaw, yawOf(way) + beside)
		turn = math.clamp(off * 3, -AIM_TURN, AIM_TURN)
		aimed = math.abs(off) < AIMED
	elseif not stay then
		local off = difference(self.yaw, yawOf(if distance > NEAR then offset else goal.LookVector))
		turn = math.clamp(off * 2.2, -TURN, TURN)
	end
	self.aimed = if aimed then self.aimed + dt else 0
	self.turn = approach(self.turn, turn, TURN_ACCELERATION * dt)
	self.yaw += self.turn * dt

	local speed = 0
	if not stay and distance > NEAR then
		-- Slower while it still looks elsewhere, and early enough to stop at the goal.
		local ahead = math.max(0, math.cos(difference(self.yaw, yawOf(offset))))
		speed = math.min(SPEED * ahead ^ 3, math.sqrt(2 * ACCELERATION * 0.6 * distance))
	end
	self.speed = approach(self.speed, speed, ACCELERATION * dt)
	local place = self.position + self:root().LookVector * (self.speed * dt)
	self.position = Vector3.new(place.X, goal.Position.Y, place.Z)

	if not cannon then
		self.open = math.max(self.open - dt * CLOSE_SPEED, 0)
	elseif self.speed < 0.1 and math.abs(self.turn) < 0.02 then
		self.open = math.min(self.open + dt, Pilot.OPEN)
	end
end

-- Pulls a client's copy towards what the server says; far off, it jumps there.
function Pilot.correct(self: Pilot, root: CFrame, open: number)
	local offset = root.Position - self.position
	local share = if offset.Magnitude > 12 then 1 else 0.25
	self.position += offset * share
	self.yaw += difference(self.yaw, yawOf(root.LookVector)) * share
	if math.abs(open - self.open) > 0.6 then
		self.open = open
	end
end

return Pilot
