--!strict
-- The rules of a fight in numbers: what a punch, a shot and the shield do. The server decides with them, the clients draw
-- with them.

local Shot = require(script.Parent.Shot)

local Fight = {}

local FLAT = Vector3.new(1, 0, 1)

Fight.HEALTH = 100
-- Below this share of its health a mech smokes.
Fight.HURT = 0.35

-- The punch with the drill: seconds from the start until it hits, until it is over, and until the next one may start.
Fight.PUNCH_HIT = 0.46
Fight.PUNCH_LENGTH = 1.05
-- So long before it hits, nothing stops it any more.
Fight.PUNCH_COMMIT = 0.12
Fight.PUNCH_NEXT = 1.5
Fight.PUNCH_DAMAGE = 14
-- From middle to middle; the arc is to each side.
Fight.PUNCH_REACH = 30
local PUNCH_ARC = math.cos(math.rad(42))
-- It steps into the punch with this speed, at this moment.
Fight.PUNCH_LUNGE, Fight.PUNCH_STEP = 9, 0.26

-- The shot of the cannon: most in the middle, less at the edge of the hit.
local SHOT_DAMAGE, SHOT_EDGE = 16, 6
local SHOT_FULL, SHOT_FARTHEST = 9, Shot.RADIUS + 4

-- The shield stops this share of a hit that comes from the front, and pays for it with energy.
local GUARD_STOPS = 0.85
local GUARD_ARC = math.cos(math.rad(75))
Fight.ENERGY = 100
Fight.ENERGY_PER_DAMAGE = 2.3
Fight.ENERGY_DRAIN, Fight.ENERGY_BACK = 9, 24
-- Seconds without the shield before the energy comes back, and the least it takes to raise it again.
Fight.ENERGY_WAIT = 0.8
Fight.ENERGY_LEAST = 15

-- A hit throws a mech back and stops it for a moment. Then it can't be stopped again for a while, or the first hit wins.
Fight.STUN = 0.55
Fight.STUN_BROKEN = 1.4
Fight.STEADY = 1.7
Fight.PUSH, Fight.PUSH_BLOCKED = 20, 7

-- Two mechs never stand nearer to each other than this.
Fight.APART = 19
-- The body for the crosshair: an upright cylinder.
local BODY_RADIUS, BODY_HEIGHT = 8, 37
-- How high a bolt hits a mech.
Fight.CHEST = 19

-- Seconds on the knees until both start again, and to get up.
Fight.DOWN = 6
Fight.RISE = 1.5

export type Result = { damage: number, blocked: boolean, energy: number }

local function flatUnit(offset: Vector3): Vector3?
	local flat = offset * FLAT
	return if flat.Magnitude > 0.01 then flat.Unit else nil
end

-- Whether the punch of a mech on `root` reaches a mech that stands at `position`.
function Fight.reaches(root: CFrame, position: Vector3): boolean
	local offset = (position - root.Position) * FLAT
	local way = flatUnit(offset)
	return way == nil or offset.Magnitude <= Fight.PUNCH_REACH and way:Dot(root.LookVector) >= PUNCH_ARC
end

-- What a shot that lands on `center` does to a mech at `position`; 0 is a miss.
function Fight.shotDamage(center: Vector3, position: Vector3): number
	local distance = ((position - center) * FLAT).Magnitude
	if distance > SHOT_FARTHEST then
		return 0
	end
	local share = math.clamp((distance - SHOT_FULL) / (SHOT_FARTHEST - SHOT_FULL), 0, 1)
	return SHOT_DAMAGE + (SHOT_EDGE - SHOT_DAMAGE) * share
end

-- `from` is where the hit comes from.
function Fight.take(damage: number, root: CFrame, from: Vector3, guard: boolean): Result
	local way = flatUnit(from - root.Position)
	if guard and (way == nil or way:Dot(root.LookVector) >= GUARD_ARC) then
		return { damage = damage * (1 - GUARD_STOPS), blocked = true, energy = damage * Fight.ENERGY_PER_DAMAGE }
	end
	return { damage = damage, blocked = false, energy = 0 }
end

-- How far along a ray the body of a mech at `position` is, or nil when the ray passes it.
function Fight.along(origin: Vector3, direction: Vector3, position: Vector3): number?
	local flat = direction * FLAT
	local speed = flat.Magnitude
	if speed < 1e-4 then
		return nil
	end
	local offset = (position - origin) * FLAT
	local middle = offset:Dot(flat) / speed
	local beside = offset.Magnitude ^ 2 - middle ^ 2
	if beside > BODY_RADIUS ^ 2 then
		return nil
	end
	local distance = (middle - math.sqrt(BODY_RADIUS ^ 2 - beside)) / speed
	local height = origin.Y + direction.Y * distance - position.Y
	return if distance > 0 and height > -1 and height < BODY_HEIGHT then distance else nil
end

return Fight
