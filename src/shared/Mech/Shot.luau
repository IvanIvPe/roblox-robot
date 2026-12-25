--!strict
-- The flight of a shot: the same on the server, which decides, and on every client, which draws it. It is a bolt of energy:
-- fast and straight, never thrown in an arc. How strong it is and how long it charges is written in Robots.

local Robots = require(script.Parent.Robots)

local Shot = {}

Shot.NEAREST, Shot.FARTHEST = 45, 190
-- Studs per second.
Shot.SPEED = 420
local FLAT = Vector3.new(1, 0, 1)

-- Seconds in the air, for a mech that stands on `root`.
function Shot.flight(robot: Robots.Robot, root: CFrame, target: Vector3): number
	return (root * (robot.muzzle * robot.scale) - target).Magnitude / Shot.SPEED
end

-- The way it leaves the barrel.
function Shot.direction(from: Vector3, to: Vector3): Vector3
	return (to - from).Unit
end

-- What a client wishes to hit, as a point the cannon can reach; nil when the wish is nonsense. Height is not taken from it.
function Shot.reach(position: Vector3, wish: unknown): Vector3?
	if typeof(wish) ~= "Vector3" then
		return nil
	end
	local offset = (wish - position) * FLAT
	local distance = offset.Magnitude
	-- Written so that "not a number" fails too.
	if not (distance > 0.1 and distance < 10000) then
		return nil
	end
	return position + offset.Unit * math.clamp(distance, Shot.NEAREST, Shot.FARTHEST)
end

-- Everything this near to the middle of a hit is hit.
function Shot.hits(robot: Robots.Robot, center: Vector3, position: Vector3): boolean
	return ((position - center) * FLAT).Magnitude <= robot.shot.radius
end

return Shot
