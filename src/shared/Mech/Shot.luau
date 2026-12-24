--!strict
-- One shot of the snow cannon in numbers: the same on the server, which decides, and on every client, which draws it.

local Shot = {}

-- Seconds of charging before the ball leaves, and from there until the next shot may start charging.
Shot.CHARGE = 1.3
Shot.COOLDOWN = 1.2
-- Everything this near to the hit is hit.
Shot.RADIUS = 15
Shot.NEAREST, Shot.FARTHEST = 45, 190
-- Where the muzzle is with the cannon out, seen from the ground under the mech.
Shot.MUZZLE = Vector3.new(11.1, 20, -20.5)

local SPEED = 100
-- The top of the arc above the straight line, as a share of the distance.
local ARCH = 0.07
local FLAT = Vector3.new(1, 0, 1)

-- Seconds in the air, for a mech that stands on `root`.
function Shot.flight(root: CFrame, target: Vector3): number
	return (root * Shot.MUZZLE - target).Magnitude / SPEED
end

-- The ball after `share` (0 to 1) of its flight.
function Shot.at(from: Vector3, to: Vector3, share: number): Vector3
	local height = (to - from).Magnitude * ARCH
	return from:Lerp(to, share) + Vector3.yAxis * (4 * height * share * (1 - share))
end

-- The way it leaves the barrel.
function Shot.direction(from: Vector3, to: Vector3): Vector3
	local line = to - from
	return (line + Vector3.yAxis * (4 * line.Magnitude * ARCH)).Unit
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

function Shot.hits(center: Vector3, position: Vector3): boolean
	return ((position - center) * FLAT).Magnitude <= Shot.RADIUS
end

return Shot
