--!strict
-- One shot of the cannon in numbers: the same on the server, which decides, and on every client, which draws it. It is a bolt
-- of energy: fast and straight, never thrown in an arc.

local Shot = {}

-- Seconds of charging before the bolt leaves, and from there until the next shot may start charging.
Shot.CHARGE = 1.3
Shot.COOLDOWN = 1.2
-- Everything this near to the hit is hit.
Shot.RADIUS = 15
Shot.NEAREST, Shot.FARTHEST = 45, 190
-- Where the muzzle is with the cannon out, seen from the ground under the mech.
Shot.MUZZLE = Vector3.new(11.1, 20, -20.5)

-- Studs per second.
Shot.SPEED = 420
local FLAT = Vector3.new(1, 0, 1)

-- Seconds in the air, for a mech that stands on `root`.
function Shot.flight(root: CFrame, target: Vector3): number
	return (root * Shot.MUZZLE - target).Magnitude / Shot.SPEED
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

function Shot.hits(center: Vector3, position: Vector3): boolean
	return ((position - center) * FLAT).Magnitude <= Shot.RADIUS
end

return Shot
