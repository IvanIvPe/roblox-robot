--!strict
-- The rules of a fight that are the same for every robot: who is hit, what a shield does, what a hit leaves behind. The
-- numbers of each robot are in Robots. The server decides with them, the clients draw with them.

local Robots = require(script.Parent.Robots)

local Fight = {}

local FLAT = Vector3.new(1, 0, 1)

-- Below this share of its health a mech smokes.
Fight.HURT = 0.35

-- So long before it hits, nothing stops a punch or a power any more.
local COMMIT = 0.12
-- Damage of a hit that throws a mech with full strength.
Fight.FULL_HIT = 14

-- A punch goes for an enemy this much farther than it reaches, and this many degrees beside the crosshair: the body turns to
-- it, and the mech lunges until it reaches it with so much to spare.
local NOTICES, BESIDE = 8, math.rad(60)
local SPARE = 3
Fight.LUNGE = 30

-- A shot: full damage within this share of its radius, the least at this distance outside of it.
local SHOT_FULL, SHOT_OUTSIDE = 0.6, 4

-- The shield helps against what comes from the front, and pays for it with energy.
local GUARD_ARC = math.cos(math.rad(75))
Fight.ENERGY = 100
Fight.ENERGY_BACK = 24
-- Seconds without the shield before the energy comes back, and the least it takes to raise it again.
Fight.ENERGY_WAIT = 0.8
Fight.ENERGY_LEAST = 15

-- A hit throws a mech back and stops it for a moment. Then it can't be stopped again for a while, or the first hit wins.
Fight.STUN = 0.55
Fight.STUN_BROKEN = 1.4
Fight.STEADY = 1.7
Fight.PUSH_BLOCKED = 7

-- What is left of the speed of a mech that is frozen, and what fire takes each second.
Fight.CHILLED = 0.55
Fight.BURNING = 2.4
-- A power starts the round with this share of its cooldown; when it was stopped before it began, it waits this share.
Fight.POWER_START, Fight.POWER_STOPPED = 0.45, 0.35
-- How far the push of a hit still moves a mech in its fortress.
Fight.FORTRESS_PUSH = 0.2
-- How fast a mech turns while its power acts, compared with a punch.
local POWER_TURN = 0.2

-- A boost starts with this much of its middle speed and ends with that.
local BOOST_START, BOOST_END = 1.6, 0.4
-- Seconds on its feet after a boost, until it can do something else.
Fight.BOOST_REST = 0.1

-- For the crosshair and for walking around each other, a mech is an upright cylinder.
local THICK = 9.5
local BODY_RADIUS, BODY_HEIGHT = 8, 37
local CHEST = 19

-- Thrown against the wall or a cover with more than this speed, it gets hurt once more. Slower than any throw of a
-- punch, faster than its own step into one.
Fight.SLAM, Fight.SLAM_DAMAGE = 11, 3
Fight.SLAM_PUSH = 5
-- What a cover takes when a mech is thrown against it, and when one dashes into it.
Fight.SLAM_COVER, Fight.DASH_COVER = 9, 100

-- Seconds on the knees until both start again, and to get up.
Fight.DOWN = 6
Fight.RISE = 1.5

-- What hits a mech, and where it comes from.
export type Blow = {
	kind: "punch" | "shot" | "power" | "wall",
	damage: number,
	from: Vector3,
	push: number,
	stun: number,
	chill: number?,
	burn: number?,
	shock: number?,
}
export type Result = { damage: number, blocked: boolean, energy: number }

local function flatUnit(offset: Vector3): Vector3?
	local flat = offset * FLAT
	return if flat.Magnitude > 0.01 then flat.Unit else nil
end

-- Whether a mech on `root` reaches one that stands at `position`; `arc` is in degrees to each side.
function Fight.reaches(root: CFrame, position: Vector3, reach: number, arc: number): boolean
	local offset = (position - root.Position) * FLAT
	local way = flatUnit(offset)
	return way == nil or offset.Magnitude <= reach and way:Dot(root.LookVector) >= math.cos(math.rad(arc)) - 1e-4
end

-- How far (as an angle) an enemy at `position` is beside the way that the driver of a mech at `from` looks, or nil when a punch does
-- not go for it. Of several it goes for the least.
function Fight.notices(robot: Robots.Robot, from: Vector3, look: Vector3, position: Vector3): number?
	local offset = (position - from) * FLAT
	local way, ahead = flatUnit(offset), flatUnit(look)
	if not way or not ahead then
		return 0
	end
	local beside = way:Angle(ahead)
	return if offset.Magnitude <= robot.punch.reach + NOTICES and beside <= BESIDE then beside else nil
end

-- Into a punch that began `time` seconds ago, with its enemy `distance` away: the seconds until it hits (nil when it has), and how
-- fast the mech has to lunge until then.
function Fight.lunges(robot: Robots.Robot, time: number, distance: number): (number?, number)
	for _, moment in robot.punch.hits do
		local left = moment - time
		if left > 0 then
			local gap = math.max(distance - robot.punch.reach + SPARE, 0)
			return left, math.min(gap / math.max(left, 1 / 60), Fight.LUNGE)
		end
	end
	return nil, 0
end

-- How far a shot from `from` to `goal` flies until the body of a mech at `position` is in its way, or nil.
function Fight.inWay(robot: Robots.Robot, from: Vector3, goal: Vector3, position: Vector3): number?
	local line = (goal - from) * FLAT
	if line.Magnitude < 0.01 then
		return nil
	end
	local offset = (position - from) * FLAT
	local along = offset:Dot(line.Unit)
	local beside = (offset - line.Unit * along).Magnitude
	return if along > 0 and along < line.Magnitude and beside < BODY_RADIUS * robot.scale then along else nil
end

-- What a shot that lands on `center` does to a mech at `position`; 0 is a miss.
function Fight.shotDamage(shot: Robots.Shot, center: Vector3, position: Vector3): number
	local distance = ((position - center) * FLAT).Magnitude
	local full, farthest = shot.radius * SHOT_FULL, shot.radius + SHOT_OUTSIDE
	if distance > farthest then
		return 0
	end
	return shot.damage + (shot.edge - shot.damage) * math.clamp((distance - full) / (farthest - full), 0, 1)
end

-- A hit on a mech that stands on `root`, with or without its shield up.
function Fight.take(shield: Robots.Shield, blow: Blow, root: CFrame, guard: boolean): Result
	local way = flatUnit(blow.from - root.Position)
	if guard and (way == nil or way:Dot(root.LookVector) >= GUARD_ARC) then
		return {
			damage = blow.damage * (1 - shield.stops),
			blocked = true,
			energy = blow.damage * shield.perDamage + (blow.shock or 0),
		}
	end
	return { damage = blow.damage, blocked = false, energy = blow.shock or 0 }
end

-- Whether a hit that stops the mech also stops the punch it has begun `time` seconds ago.
function Fight.stopsPunch(robot: Robots.Robot, time: number): boolean
	local hits = robot.punch.hits
	return time < hits[#hits] - COMMIT
end

-- The same for its power. Only the breath of fire can be stopped halfway.
function Fight.stopsPower(robot: Robots.Robot, time: number): boolean
	local power = robot.power
	return time < (if power.kind == "inferno" then power.till else power.release) - COMMIT
end

-- What a punch or a power (seconds into it, or nil) does to the way the mech moves: whether it looks at its enemy, how
-- fast it turns there (1 is as in a punch) and the speed of the dash.
function Fight.moves(robot: Robots.Robot, punch: number?, power: number?): (boolean, number, number)
	if not power then
		return punch ~= nil, 1, 0
	end
	local acts = power >= robot.power.release and power < robot.power.till
	return true, if power < robot.power.release then 1 else POWER_TURN, if acts then robot.power.speed or 0 else 0
end

-- The share of its way that a boost has made after this share of its time.
local function boostWent(share: number): number
	share = math.clamp(share, 0, 1)
	return BOOST_START * share + (BOOST_END - BOOST_START) / 2 * share * share
end

-- The speed of a boost in the `dt` seconds from `time` on, 0 when it is over. It goes equally far with steps of any length.
function Fight.boostSpeed(robot: Robots.Robot, time: number, dt: number): number
	local rules = robot.boost
	return rules.distance * (boostWent((time + dt) / rules.time) - boostWent(time / rules.time)) / dt
end

-- The speed at the end of a boost.
function Fight.boostEnd(robot: Robots.Robot): number
	return BOOST_END * robot.boost.distance / robot.boost.time
end

-- How many boosts a mech has now, when all of them are loaded again at `full`: 1.5 is one, and half of the next.
function Fight.boosts(robot: Robots.Robot, full: number, now: number): number
	return math.max(robot.boost.count - math.max(full - now, 0) / robot.boost.reload, 0)
end

function Fight.mayBoost(robot: Robots.Robot, full: number, now: number): boolean
	return Fight.boosts(robot, full, now) > 0.999
end

-- When all are loaded again after one more was used.
function Fight.boosted(robot: Robots.Robot, full: number, now: number): number
	return math.max(full, now) + robot.boost.reload
end

-- Where a boost goes: the way that is wished for, or back without one. The wish may come from a client.
function Fight.boostWay(wish: unknown, root: CFrame): Vector3
	if typeof(wish) == "Vector3" then
		local flat = wish * FLAT
		-- "Not a number" fails the comparisons.
		if flat.Magnitude > 0.1 and flat.Magnitude < 10 then
			return flat.Unit
		end
	end
	return -root.LookVector
end

-- Half the width of a mech, for everything it can't walk through.
function Fight.thick(robot: Robots.Robot): number
	return THICK * robot.scale
end

-- Two mechs never stand nearer to each other than this.
function Fight.apart(a: Robots.Robot, b: Robots.Robot): number
	return Fight.thick(a) + Fight.thick(b)
end

-- Where a bolt hits a mech that stands at `position`.
function Fight.chest(robot: Robots.Robot, position: Vector3): Vector3
	return position + Vector3.yAxis * (CHEST * robot.scale)
end

-- How far along a ray the body of a mech at `position` is, or nil when the ray passes it.
function Fight.along(robot: Robots.Robot, origin: Vector3, direction: Vector3, position: Vector3): number?
	local flat = direction * FLAT
	local speed = flat.Magnitude
	if speed < 1e-4 then
		return nil
	end
	local radius = BODY_RADIUS * robot.scale
	local offset = (position - origin) * FLAT
	local middle = offset:Dot(flat) / speed
	local beside = offset.Magnitude ^ 2 - middle ^ 2
	if beside > radius ^ 2 then
		return nil
	end
	local distance = (middle - math.sqrt(radius ^ 2 - beside)) / speed
	local height = origin.Y + direction.Y * distance - position.Y
	return if distance > 0 and height > -1 and height < BODY_HEIGHT * robot.scale then distance else nil
end

return Fight
