--!strict
-- The flight of a shot: the same on the server, which decides, and on every client, which draws it. It is a bolt of energy:
-- fast and straight, never thrown in an arc. How strong it is and how long it charges is written in Robots.

local Field = require(script.Parent.Field)
local Robots = require(script.Parent.Robots)

local Shot = {}

Shot.NEAREST, Shot.FARTHEST = 45, 190
-- Studs per second.
Shot.SPEED = 420
local FLAT = Vector3.new(1, 0, 1)
-- The foot of the wall, and the nearest that a mech in front of the wall shoots.
local BEFORE_WALL, AT_WALL = 3, 26

-- The mouth of the barrel of a mech that stands on `root`.
function Shot.muzzle(robot: Robots.Robot, root: CFrame): Vector3
	return root * (robot.muzzle * robot.scale)
end

-- Seconds in the air, for a mech that stands on `root`.
function Shot.flight(robot: Robots.Robot, root: CFrame, target: Vector3): number
	return (Shot.muzzle(robot, root) - target).Magnitude / Shot.SPEED
end

-- Where a shot from `from` at `goal` really lands: on the first cover in its way, or nil when nothing is there.
function Shot.stopped(field: Field.Field, from: Vector3, goal: Vector3): Vector3?
	local cover, far = Field.blocked(field, from, goal)
	local length = ((goal - from) * FLAT).Magnitude
	return if cover then from:Lerp(goal, far / math.max(length, 0.01)) else nil
end

-- The way it leaves the barrel.
function Shot.direction(from: Vector3, to: Vector3): Vector3
	return (to - from).Unit
end

-- What a client wishes to hit, as a point the cannon can reach inside the wall; nil when the wish is nonsense. Height is
-- not taken from it.
function Shot.reach(position: Vector3, wish: unknown, field: Field.Field): Vector3?
	if typeof(wish) ~= "Vector3" then
		return nil
	end
	local offset = (wish - position) * FLAT
	local distance = offset.Magnitude
	-- Written so that "not a number" fails too.
	if not (distance > 0.1 and distance < 10000) then
		return nil
	end
	local way = offset.Unit
	-- Straight on until the wall: pulled to the middle instead, it would go beside what the player points at.
	local out = (position - field.center) * FLAT
	local along = out:Dot(way)
	local wall = -along + math.sqrt(math.max(along * along - out:Dot(out) + field.wall * field.wall, 0)) - BEFORE_WALL
	distance = math.min(math.clamp(distance, Shot.NEAREST, Shot.FARTHEST), math.max(wall, AT_WALL))
	return position + way * distance
end

return Shot
