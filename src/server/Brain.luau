--!strict
-- The computer in a mech. It holds the same things as a driver (where to go, what to aim at, shield, cannon, punch), so it
-- can do nothing that a player can't. How good it is, is written at the top.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Fight = require(Shared.Mech.Fight)
local Shot = require(Shared.Mech.Shot)

local Fighter = require(script.Parent.Fighter)

local Brain = {}
Brain.__index = Brain

-- Seconds between two thoughts, and how late it sees what the enemy starts.
local THINK = 0.1
local REACTION = 0.17
-- How often it raises the shield against a punch it sees, and how often it blocks or runs from a shot.
local BLOCKS_PUNCH, BLOCKS_SHOT, RUNS_FROM_SHOT = 0.45, 0.3, 0.4
-- Studs it aims beside a walking enemy at most.
local MISS = 9
-- Nearer than this it does not take out the cannon.
local NEAR, FAR = 46, 90
-- After shooting it nearly always runs up to punch, and after punching it often goes back to shooting.
local RUSHES, SHOOTS = 0.85, 0.65
local PUNCH_FROM = 26

local FLAT = Vector3.new(1, 0, 1)

type Plan = "shoot" | "rush" | "back"
type Data = {
	me: Fighter.Fighter,
	foe: Fighter.Fighter,
	plan: Plan,
	-- Until when it may follow this plan, and how many shots or punches are left in it.
	planUntil: number,
	left: number,
	side: number,
	sideUntil: number,
	guardUntil: number,
	dodgeUntil: number,
	dodge: Vector3,
	-- The attacks it has decided about already.
	seenPunch: any,
	seenShot: any,
	-- How well it leads the next shot, 0 to 1, and how far beside it aims.
	lead: number,
	miss: Vector3,
	-- Not every punch at the first moment it could.
	strikeAt: number,
	-- A new round: first some room.
	fresh: boolean,
	sinceThought: number,
	pauseUntil: number,
}
export type Brain = typeof(setmetatable({} :: Data, Brain))

function Brain.new(me: Fighter.Fighter, foe: Fighter.Fighter): Brain
	return setmetatable(
		{
			me = me,
			foe = foe,
			plan = "shoot",
			planUntil = 0,
			left = 0,
			side = 1,
			sideUntil = 0,
			guardUntil = 0,
			dodgeUntil = 0,
			dodge = Vector3.zero,
			seenPunch = nil,
			seenShot = nil,
			lead = 0.5,
			miss = Vector3.zero,
			strikeAt = 0,
			fresh = true,
			sinceThought = 0,
			pauseUntil = 0,
		} :: Data,
		Brain
	)
end

function Brain.pause(self: Brain, seconds: number)
	-- Not both at the same moment.
	self.pauseUntil = os.clock() + seconds + math.random() * 1.2
	self.fresh = true
end

local function choose(self: Brain, distance: number, now: number)
	local shoots = if self.plan == "shoot" then 1 - RUSHES elseif distance > FAR then 0.9 else SHOOTS
	if distance > NEAR and math.random() < shoots then
		self.plan, self.left, self.planUntil = "shoot", math.random(1, 2), now + 12
	else
		self.plan, self.left, self.planUntil = "rush", math.random(1, 3), now + 10 + distance / 10
	end
end

-- What the enemy starts: shield up, out of the way, or nothing.
local function defend(self: Brain, now: number, way: Vector3, distance: number)
	local me, foe = self.me, self.foe
	local serverNow = workspace:GetServerTimeNow()
	local punch = foe.punch
	if punch and punch ~= self.seenPunch and serverNow - punch.at > REACTION then
		self.seenPunch = punch
		if distance < Fight.PUNCH_REACH + 5 and math.random() < BLOCKS_PUNCH then
			self.guardUntil = now + 0.7 + math.random() * 0.5
		end
	end
	local shot = foe.shot
	if shot and shot ~= self.seenShot and serverNow > shot.at - Shot.CHARGE + REACTION then
		self.seenShot = shot
		if Fight.shotDamage(shot.target, me.pilot.position) > 0 then
			local roll = math.random()
			local lands = shot.at + shot.flight - serverNow
			if roll < BLOCKS_SHOT then
				self.guardUntil = now + lands + 0.2
			elseif roll < BLOCKS_SHOT + RUNS_FROM_SHOT then
				self.dodge = way:Cross(Vector3.yAxis) * (if math.random() < 0.5 then 1 else -1)
				self.dodgeUntil = now + lands
			end
		end
	end
end

local function think(self: Brain, now: number)
	local me, foe = self.me, self.foe
	local offset = (foe.pilot.position - me.pilot.position) * FLAT
	local distance = math.max(offset.Magnitude, 0.1)
	local way = offset / distance

	if now < self.pauseUntil or foe.down or me.down then
		me:rest()
		return
	end
	defend(self, now, way, distance)

	me.wantsGuard = now < self.guardUntil
	if me.wantsGuard then
		me.aim = foe.pilot.position
		me.move = Vector3.zero
		return
	end
	if now < self.dodgeUntil and not me:charging() then
		-- Without the cannon it is quick.
		me:setCannon(false)
		me.move = self.dodge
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
		me.move = (across - way * math.clamp((70 - distance) / 25, -1, 1)).Unit
		if me:charging() then
			-- Luck for the next one; if it changed all the time, the barrel would never settle.
			self.lead = math.random() * 0.8
			self.miss = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 2 * MISS
		else
			local quick = math.min(foe.pilot:velocity().Magnitude / 8, 1)
			local ahead = foe.pilot:velocity() * (Shot.CHARGE * self.lead)
			me:aimAt(foe.pilot.position + ahead + self.miss * quick)
			if self.left > 0 and not me.firing and not me.shot then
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
		if distance > PUNCH_FROM then
			me.move = way
			self.strikeAt = math.max(self.strikeAt, now + math.random() * 0.35)
		else
			me.move = across * 0.4
			if
				now >= self.strikeAt
				and not me.punch
				and workspace:GetServerTimeNow() >= me.punchAgain
				and me.pilot.open <= 0
				and me.pilot.stun <= 0
			then
				me:hit()
				self.left -= 1
				self.strikeAt = now + Fight.PUNCH_NEXT + math.random() * 0.7
				if self.left <= 0 then
					if math.random() < 0.6 then
						self.plan, self.left, self.planUntil = "back", 1, now + 3.2
					elseif math.random() < 0.5 then
						self.guardUntil = now + 1.7 + math.random() * 0.5
						self.planUntil = 0
					end
				end
			end
		end
	elseif not me.punch then
		me.move = (across * 0.5 - way).Unit
	end
end

function Brain.update(self: Brain, dt: number)
	self.sinceThought += dt
	if self.sinceThought >= THINK then
		self.sinceThought = 0
		think(self, os.clock())
	end
end

return Brain
