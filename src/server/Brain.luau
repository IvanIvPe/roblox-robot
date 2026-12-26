--!strict
-- The computer in a mech. It holds the same things as a driver (where to go, what to aim at, shield, cannon, punch, power),
-- so it can do nothing that a player can't. How good it is, is written in Levels. With several enemies it goes for the nearest one
-- that its friends leave free, and defends itself against all of them.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Field = require(Shared.Mech.Field)
local Fight = require(Shared.Mech.Fight)
local Levels = require(Shared.Mech.Levels)
local Shot = require(Shared.Mech.Shot)

local Clock = require(script.Parent.Clock)
local Fighter = require(script.Parent.Fighter)

local Brain = {}
Brain.__index = Brain

-- Seconds between two thoughts.
local THINK = 0.1
-- Nearer than this it does not take out the cannon.
local NEAR, FAR = 46, 90
-- After shooting it nearly always runs up to punch, and after punching it often goes back to shooting.
local RUSHES, SHOOTS = 0.85, 0.65
-- It punches from this much nearer than the punch reaches.
local PUNCH_ROOM = 4

-- How often it hides behind a cover: after a shot, when it is nearly down, and when its shield is empty. It goes only to one
-- that is this near, waits there this long at most, and not when the enemy is nearer than HIDE_CLEAR. With these numbers it
-- gets behind a cover about once a round.
local HIDES, HIDES_HURT, HIDES_EMPTY = 0.5, 0.85, 0.7
local HIDE_NEAR, HIDE_WAIT, HIDE_CLEAR = 70, 2.4, 32
-- How often it shoots at the cover that the enemy stands behind, instead of looking for another place.
local BREAKS = 0.45
-- How far ahead it looks for what stands in its way.
local LOOK = 26
-- How likely it is in one thought to boost while it rushes, compared with `boosts` of its level.
local RUSH_BOOSTS = 0.12
-- Nobody walks quicker than this. What is quicker is a boost, and that is over before a shot is there.
local WALKS = 15

-- How long it goes for the same enemy at least. One that a friend goes for already seems this much further away, its own one this
-- much nearer.
local SWITCHES, TAKEN, KEEPS = 1.5, 45, 25

local FLAT = Vector3.new(1, 0, 1)

type Plan = "shoot" | "rush" | "back" | "hide"
type Data = {
	me: Fighter.Fighter,
	foe: any,
	switchAt: number,
	level: Levels.Level,
	plan: Plan,
	-- Until when it may follow this plan, and how many shots or punches are left in it.
	planUntil: number,
	left: number,
	side: number,
	sideUntil: number,
	guardUntil: number,
	-- Whose attack the shield is for.
	guardFrom: any,
	dodgeUntil: number,
	dodge: Vector3,
	-- The attacks it has decided about already.
	seen: { [any]: boolean },
	-- How well it leads the next shot, 0 to 1, and how far beside it aims.
	lead: number,
	miss: Vector3,
	-- Not every punch at the first moment it could.
	strikeAt: number,
	-- A new round: first some room.
	fresh: boolean,
	sinceThought: number,
	pauseUntil: number,
	-- The cover it hides behind, and until when it waits there.
	cover: Field.Cover?,
	waitUntil: number?,
	-- Whether it breaks a cover that is in the way of this shot.
	breaks: boolean,
	-- It boosts away after its last punch.
	leaves: boolean,
}
export type Brain = typeof(setmetatable({} :: Data, Brain))

-- Its enemies are those of `me`, also when they change.
function Brain.new(me: Fighter.Fighter, level: Levels.Level): Brain
	return setmetatable(
		{
			me = me,
			foe = nil,
			switchAt = 0,
			level = level,
			plan = "shoot",
			planUntil = 0,
			left = 0,
			side = 1,
			sideUntil = 0,
			guardUntil = 0,
			guardFrom = nil,
			dodgeUntil = 0,
			dodge = Vector3.zero,
			-- They are gone when nobody else knows them any more.
			seen = setmetatable({}, { __mode = "k" }) :: any,
			lead = 0.5,
			miss = Vector3.zero,
			strikeAt = 0,
			fresh = true,
			sinceThought = 0,
			pauseUntil = 0,
			cover = nil :: Field.Cover?,
			waitUntil = nil :: number?,
			breaks = false,
			leaves = false,
		} :: Data,
		Brain
	)
end

function Brain.pause(self: Brain, seconds: number)
	-- Not both at the same moment.
	self.pauseUntil = Clock.now() + seconds + math.random() * 1.2
	self.fresh = true
end

-- Whom to go for now. The last one again when nobody stands any more.
local function pick(self: Brain, now: number)
	local me, foe = self.me, self.foe
	local there = foe and table.find(me.foes, foe) ~= nil
	if there and not foe.down and now < self.switchAt then
		return
	end
	self.switchAt = now + SWITCHES
	local best, cheapest = nil, math.huge
	for _, other in me.foes do
		if not other.down then
			local cost = ((other.pilot.position - me.pilot.position) * FLAT).Magnitude
			if other == foe then
				cost -= KEEPS
			end
			for _, mate in me.mates do
				cost += if mate.hunts == other and not mate.down then TAKEN else 0
			end
			if cost < cheapest then
				best, cheapest = other, cost
			end
		end
	end
	self.foe = best or (if there then foe else me.foes[1])
	me.hunts = self.foe
end

-- The nearest cover to hide behind, or nil.
local function refuge(self: Brain): Field.Cover?
	local me, foe = self.me, self.foe
	local field, thick = me.ring.field, Fight.thick(me.robot)
	local best: Field.Cover?
	local nearest = HIDE_NEAR
	for _, cover in field.covers do
		local place = Field.behind(cover, foe.pilot.position, thick)
		local far = ((place - me.pilot.position) * FLAT).Magnitude
		local inside = ((place - field.center) * FLAT).Magnitude < field.radius
		-- Not one that the enemy is at already.
		local free = ((place - foe.pilot.position) * FLAT).Magnitude > HIDE_CLEAR
		if cover.standing and inside and free and far < nearest then
			best, nearest = cover, far
		end
	end
	return best
end

local function choose(self: Brain, distance: number, now: number)
	local me = self.me
	if self.level.rests > 0 and self.plan ~= "back" then
		self.plan, self.left, self.planUntil = "back", 1, now + self.level.rests * (0.4 + 0.6 * math.random())
		return
	end
	local hides = if self.plan == "shoot" then HIDES else 0
	if me.health < me.full * Fight.HURT then
		hides = HIDES_HURT
	end
	if me.energy < Fight.ENERGY * 0.3 then
		hides = math.max(hides, HIDES_EMPTY)
	end
	if self.plan ~= "hide" and distance > HIDE_CLEAR and math.random() < hides then
		local cover = refuge(self)
		if cover then
			self.plan, self.left, self.planUntil = "hide", 1, now + 10
			self.cover, self.waitUntil = cover, nil
			return
		end
	end
	self.breaks = math.random() < BREAKS
	local shoots = if self.plan == "shoot" then 1 - RUSHES elseif distance > FAR then 0.9 else SHOOTS
	if distance > NEAR and math.random() < shoots then
		self.plan, self.left, self.planUntil = "shoot", math.random(1, 2), now + 12
	else
		self.plan, self.left, self.planUntil = "rush", math.random(1, 3), now + 10 + distance / 10
	end
end

-- A boost the way `wish`, around what stands there; to the other side when that would end at the wall.
local function leap(self: Brain, wish: Vector3)
	local me, field = self.me, self.me.ring.field
	if not Fight.mayBoost(me.robot, me.boostFull, Clock.now()) then
		return
	end
	local from, far = me.pilot.position, me.robot.boost.distance
	local function outside(way: Vector3): number
		return ((from + way * far - field.center) * FLAT).Magnitude - field.radius
	end
	local way = wish.Unit
	if outside(way) > 0 then
		local away = (self.foe.pilot.position - from) * FLAT
		local across = away.Unit:Cross(Vector3.yAxis)
		way = if outside(across) < outside(-across) then across else -across
	end
	me:dodge(Field.way(field, from, from + way * LOOK, Fight.thick(me.robot)))
end

-- What an enemy starts: shield up, out of the way, or nothing.
local function defend(self: Brain, foe: any, now: number)
	local me, level, seen = self.me, self.level, self.seen
	local offset = (foe.pilot.position - me.pilot.position) * FLAT
	local distance = math.max(offset.Magnitude, 0.1)
	local way = offset / distance
	local punch, power = foe.punch, foe.power
	local function guard(till: number)
		self.guardUntil, self.guardFrom = till, foe
	end
	local across = way:Cross(Vector3.yAxis) * (if math.random() < 0.5 then 1 else -1)
	if punch and not seen[punch] and now - punch.at > level.reaction then
		seen[punch] = true
		local hits = foe.robot.punch.hits
		if distance < foe.robot.punch.reach + 5 then
			if math.random() < level.blocks then
				guard(punch.at + hits[#hits] + 0.25 + math.random() * 0.5)
			elseif math.random() < level.boosts then
				leap(self, across * 0.6 - way)
			end
		end
	end
	if power and not seen[power] and now - power.at > level.reaction then
		seen[power] = true
		local rules = foe.robot.power
		local far = rules.reach + (rules.speed or 0) * (rules.till - rules.release)
		if rules.kind ~= "fortress" and distance < far + 5 then
			if math.random() < level.blocks then
				guard(power.at + rules.till + 0.2)
			elseif math.random() < level.boosts then
				-- Out of a ring straight away, out of a breath or a dash to the side.
				leap(self, if rules.kind == "nova" then -way else across)
			end
		end
	end
	local shot = foe.shot
	if shot and not seen[shot] and now > shot.at - foe.robot.shot.charge + level.reaction then
		seen[shot] = true
		local from = Shot.muzzle(foe.robot, foe.pilot:root())
		if
			(
				Fight.shotDamage(foe.robot.shot, shot.target, me.pilot.position) > 0
				or Fight.inWay(me.robot, foe.pilot.position, shot.target, me.pilot.position)
			) and not Shot.stopped(me.ring.field, from, me.pilot.position)
		then
			local roll = math.random()
			local lands = shot.at + shot.flight - now
			if roll < level.blocksShot then
				guard(now + lands + 0.2)
			elseif roll < level.blocksShot + level.runs then
				self.dodge, self.dodgeUntil = across, now + lands
				if math.random() < level.boosts then
					leap(self, across)
				end
			end
		end
	end
end

-- Whether its power would do something now.
local function useful(self: Brain, now: number, way: Vector3, distance: number): boolean
	local me, foe = self.me, self.foe
	local rules = me.robot.power
	if now < me.powerAgain or me.punch or me.power or me.shot or me.pilot.stun > 0 then
		return false
	end
	if rules.kind == "fortress" then
		return distance < 80 and (foe.shot ~= nil or foe.punch ~= nil or foe.power ~= nil or distance < NEAR)
	elseif foe.guard then
		return false
	elseif rules.kind ~= "nova" and Field.blocked(me.ring.field, me.pilot.position, foe.pilot.position) then
		return false
	elseif rules.kind == "nova" then
		return distance < rules.reach * 0.85
	elseif rules.kind == "inferno" then
		return distance < rules.reach * 0.75
	end
	-- The dash: as far as it goes, and not when it already stands there.
	local far = rules.reach + (rules.speed or 0) * (rules.till - rules.release)
	return distance > rules.reach and distance < far * 0.9 and way:Dot(me.pilot:root().LookVector) > 0.5
end

-- Walks the way `wish`, around what stands there.
local function walk(self: Brain, wish: Vector3)
	local me = self.me
	local speed = math.min(wish.Magnitude, 1)
	if speed < 0.05 then
		me.move = Vector3.zero
		return
	end
	local from = me.pilot.position
	me.move = Field.way(me.ring.field, from, from + wish.Unit * LOOK, Fight.thick(me.robot)) * speed
end

local function think(self: Brain, now: number)
	pick(self, now)
	local me, foe = self.me, self.foe
	if not foe or now < self.pauseUntil or foe.down or me.down then
		me:rest()
		return
	end
	local field, thick = me.ring.field, Fight.thick(me.robot)
	local offset = (foe.pilot.position - me.pilot.position) * FLAT
	local distance = math.max(offset.Magnitude, 0.1)
	local way = offset / distance
	-- Around the covers.
	local toFoe = Field.way(field, me.pilot.position, foe.pilot.position, thick)

	for _, other in me.foes do
		if not other.down then
			defend(self, other, now)
		end
	end

	me.wantsGuard = now < self.guardUntil
	if me.wantsGuard then
		me.aim = (self.guardFrom or foe).pilot.position
		me.move = Vector3.zero
		return
	end
	if now < self.dodgeUntil and not me:charging() then
		-- Without the cannon it is quick.
		me:setCannon(false)
		walk(self, self.dodge)
		return
	end

	if useful(self, now, way, distance) and math.random() < self.level.power then
		me.aim = foe.pilot.position
		me:special()
		-- The next thing is a punch: the enemy is frozen, or right in front of it.
		self.plan, self.left, self.planUntil = "rush", math.random(1, 2), now + 8
		return
	end
	if me.power or me.next == "power" then
		me.aim = foe.pilot.position
		me.move = toFoe
		return
	end

	if now > self.sideUntil then
		self.side = -self.side
		self.sideUntil = now + 1.2 + math.random() * 1.8
	end
	local across = way:Cross(Vector3.yAxis) * self.side
	if self.fresh then
		self.fresh = false
		self.plan, self.left, self.planUntil = "back", 1, now + (if distance < FAR then 3 else 0)
	end
	if now > self.planUntil or self.left <= 0 and not (me.shot or me.firing) then
		choose(self, distance, now)
	end

	if self.plan == "shoot" then
		if distance < NEAR * 0.85 and not me:charging() then
			-- Too near for the cannon.
			self.plan, self.left, self.planUntil = "rush", math.random(1, 3), now + 10
			return
		end
		if not me.cannon then
			me:setCannon(true)
		end
		local wall = Field.blocked(field, Shot.muzzle(me.robot, me.pilot:root()), foe.pilot.position)
		if wall and not self.breaks then
			-- To the side where the cover ends first.
			local beside = (me.pilot.position - wall.position):Dot(way:Cross(Vector3.yAxis))
			across = way:Cross(Vector3.yAxis) * (if beside >= 0 then 1 else -1)
		end
		walk(self, across - way * math.clamp((70 - distance) / 25, -1, 1))
		if me:charging() then
			-- Luck for the next one; if it changed all the time, the barrel would never settle.
			self.lead = self.level.leadLeast + math.random() * (self.level.leadMost - self.level.leadLeast)
			self.miss = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 2 * self.level.miss
		else
			local velocity = foe.pilot:velocity()
			local quick = math.min(velocity.Magnitude / 8, 1)
			velocity *= math.min(WALKS / math.max(velocity.Magnitude, 0.01), 1)
			local ahead = velocity * (me.robot.shot.charge * self.lead)
			me:aimAt(foe.pilot.position + ahead + self.miss * quick)
			if wall and not self.breaks then
				me.firing = false
			elseif self.left > 0 and not me.firing and not me.shot then
				me:fire()
				self.left -= 1
			end
		end
	elseif self.plan == "rush" then
		if me:charging() then
			return
		end
		me:setCannon(false)
		me.aim = foe.pilot.position
		if distance > math.max(me.robot.punch.reach - PUNCH_ROOM, Fight.apart(me.robot, foe.robot) + 1) then
			me.move = toFoe
			if distance > me.robot.punch.reach + PUNCH_ROOM and math.random() < self.level.boosts * RUSH_BOOSTS then
				leap(self, toFoe)
			end
			self.strikeAt = math.max(self.strikeAt, now + math.random() * 0.35)
		else
			walk(self, across * 0.4)
			if
				now >= self.strikeAt
				and not me.punch
				and now >= me.punchAgain
				and me.pilot.open <= 0
				and me.pilot.stun <= 0
			then
				me:hit()
				self.left -= 1
				self.strikeAt = now + me.robot.punch.next + math.random() * self.level.lazy
				if self.left <= 0 then
					if math.random() < 0.6 then
						self.plan, self.left, self.planUntil = "back", 1, now + 3.2
						self.leaves = math.random() < self.level.boosts
					elseif math.random() < 0.5 then
						self.guardUntil, self.guardFrom = now + 1.7 + math.random() * 0.5, foe
						self.planUntil = 0
					end
				end
			end
		end
	elseif self.plan == "hide" then
		if me:charging() then
			return
		end
		me:setCannon(false)
		me.aim = foe.pilot.position
		local cover = self.cover
		if not cover or not cover.standing or distance < HIDE_CLEAR then
			self.planUntil = 0
			return
		end
		local place = Field.behind(cover, foe.pilot.position, thick)
		if ((place - me.pilot.position) * FLAT).Magnitude > 3 then
			me.move = Field.way(field, me.pilot.position, place, thick)
		else
			me.move = Vector3.zero
			local waits = self.waitUntil or now + HIDE_WAIT * (0.4 + 0.6 * math.random())
			self.waitUntil = waits
			if now > waits then
				self.planUntil = 0
			end
		end
	elseif not me.punch then
		walk(self, across * 0.5 - way)
		if self.leaves and distance < NEAR then
			self.leaves = false
			leap(self, across * 0.5 - way)
		end
	end
end

function Brain.update(self: Brain, dt: number)
	self.sinceThought += dt
	if self.sinceThought >= THINK then
		self.sinceThought = 0
		think(self, Clock.now())
	end
end

return Brain
