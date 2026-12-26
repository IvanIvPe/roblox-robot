--!strict
-- One mech on the server: where it is, its weapons, its power, its shield and its health. Whoever commands it (a player
-- inside, a player on foot, the computer) only writes wishes here; `update` does what the rules allow and tells the clients.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Fight = require(Shared.Mech.Fight)
local Field = require(Shared.Mech.Field)
local Pilot = require(Shared.Mech.Pilot)
local Robots = require(Shared.Mech.Robots)
local Shot = require(Shared.Mech.Shot)

local Clock = require(script.Parent.Clock)
local Ground = require(script.Parent.Ground)
local Ring = require(script.Parent.Ring)

local Fighter = {}
Fighter.__index = Fighter

local PUBLISH, PUBLISH_DRIVEN = 0.5, 0.1
-- Seconds the barrel gets to settle on the target.
local SETTLE, SETTLE_DRIVEN = 0.5, 0.15
-- A blow waits this long at most for the wishes of the one it hits.
local LATEST = 0.2

-- `gone`: it has left the barrel.
type Fired = { at: number, target: Vector3, flight: number, gone: boolean }
-- `done` counts the hits it has already made.
-- `foe` is whom it goes for.
type Punch = { at: number, stepped: boolean, done: number, foe: any }
-- `struck`: whom a dash has hit already.
type Power = { at: number, done: number, struck: { [any]: boolean } }
type Boost = { at: number, way: Vector3 }
type Data = {
	-- Carries the attributes for the clients. On the server there is no model, only numbers.
	model: Instance,
	robot: Robots.Robot,
	pilot: Pilot.Pilot,
	ring: Ring.Ring,
	-- Everybody on the other side and on its own one, and whether hits take health now or are only felt. `hunts` is the enemy that the
	-- computer in it goes for.
	foes: { any },
	mates: { any },
	hunts: any,
	counts: boolean,

	-- With `driven` it goes where `move` says, otherwise it walks to `goal`.
	driven: boolean,
	move: Vector3,
	goal: CFrame,
	-- How long the wishes of the driver travel; 0 for the computer.
	lag: number,
	-- What is about to hit it, and when that is decided.
	blows: { { at: number, land: () -> () } },
	-- What the crosshair points at.
	aim: Vector3?,
	cannon: boolean,
	-- Shoot as soon as the cannon points there.
	firing: boolean,
	wantsGuard: boolean,
	cheer: boolean,

	shot: Fired?,
	readyAt: number,
	punch: Punch?,
	punchAgain: number,
	power: Power?,
	powerAgain: number,
	boost: Boost?,
	-- When all boosts are loaded again.
	boostFull: number,
	-- The punch or the power waits until the cannon is closed, or until a boost is over.
	next: "punch" | "power" | nil,
	-- Something asked for while the cannon charges; done right after the shot.
	later: (() -> ())?,

	guard: boolean,
	energy: number,
	energyWait: number,
	health: number,
	-- The health it starts with.
	full: number,
	-- Damage never takes the health below this: 0, more in the training.
	least: number,
	-- Hits that were felt, by kind, and blows that the shield stopped. For the training.
	felt: { [string]: number },
	blocked: number,
	down: boolean,
	steadyUntil: number,
	-- What hits left behind: until when it is slow, and the damage that the fire still does.
	chillUntil: number,
	burning: number,
	fortressUntil: number,
	wins: number,

	sincePublish: number,
	-- Set by the arena: that it is down.
	onDown: () -> (),
	-- Set by the arena: tells the clients of a `Shot` or an `Act`, see Puppet.
	tell: (event: string, ...any) -> (),
}
export type Fighter = typeof(setmetatable({} :: Data, Fighter))

local function nothing() end

-- `most`: with this share of the usual health.
function Fighter.new(model: Instance, robot: Robots.Robot, home: CFrame, ring: Ring.Ring, most: number?): Fighter
	local full = math.round(robot.health * (most or 1))
	model:SetAttribute("Full", full)
	model:SetAttribute("FieldCenter", ring.field.center)
	model:SetAttribute("FieldRadius", ring.field.radius)
	model:SetAttribute("FieldWall", ring.field.wall)
	return setmetatable(
		{
			model = model,
			robot = robot,
			pilot = Pilot.new(home, robot),
			ring = ring,
			foes = {},
			mates = {},
			hunts = nil :: any,
			counts = false,
			driven = false,
			move = Vector3.zero,
			goal = home,
			lag = 0,
			blows = {},
			aim = nil :: Vector3?,
			cannon = false,
			firing = false,
			wantsGuard = false,
			cheer = false,
			shot = nil :: Fired?,
			readyAt = 0,
			punch = nil :: Punch?,
			punchAgain = 0,
			power = nil :: Power?,
			powerAgain = 0,
			boost = nil :: Boost?,
			boostFull = 0,
			next = nil :: ("punch" | "power")?,
			later = nil :: (() -> ())?,
			guard = false,
			energy = Fight.ENERGY,
			energyWait = 0,
			health = full,
			full = full,
			least = 0,
			felt = { punch = 0, shot = 0, power = 0, wall = 0 },
			blocked = 0,
			down = false,
			steadyUntil = 0,
			chillUntil = 0,
			burning = 0,
			fortressUntil = 0,
			wins = 0,
			sincePublish = 0,
			onDown = nothing,
			tell = nothing,
		} :: Data,
		Fighter
	)
end

function Fighter.charging(self: Fighter): boolean
	return self.shot ~= nil and self.shot.at > Clock.now()
end

-- Where the barrel or the body points, or nil.
local function targetOf(self: Fighter): Vector3?
	local shot = self.shot
	if shot and shot.at > Clock.now() then
		return shot.target
	end
	return self.aim
end

function Fighter.publish(self: Fighter)
	local model = self.model
	self.sincePublish = 0
	model:SetAttribute("Goal", self.goal)
	model:SetAttribute("Driven", self.driven)
	model:SetAttribute("Cannon", self.cannon)
	model:SetAttribute("Target", targetOf(self))
	model:SetAttribute("Move", if self.driven then self.move else nil)
	model:SetAttribute("Guard", self.guard)
	model:SetAttribute("Down", self.down)
	model:SetAttribute("Cheer", self.cheer)
	model:SetAttribute("Health", math.ceil(self.health))
	model:SetAttribute("Energy", math.round(self.energy))
	model:SetAttribute("Wins", self.wins)
	-- Times by the clock of the server.
	model:SetAttribute("PowerAt", self.powerAgain)
	model:SetAttribute("BoostFull", self.boostFull)
	model:SetAttribute("ChillUntil", self.chillUntil)
	model:SetAttribute("FortressUntil", self.fortressUntil)
	model:SetAttribute("Burning", self.burning > 0)
	model:SetAttribute("Stamp", if self.driven then Clock.now() - self.lag else nil)
	model:SetAttribute("Open", self.pilot.open)
	model:SetAttribute("Root", self.pilot:root())
end

-- The point under the crosshair. With the cannon out: the place on the ground that the cannon can reach. False when the
-- wish is nonsense.
function Fighter.aimAt(self: Fighter, wish: unknown): boolean
	local point = Shot.reach(self.pilot.position, wish, self.ring.field)
	if not point then
		return false
	end
	self.aim = Vector3.new(point.X, Ground.under(point), point.Z)
	return true
end

function Fighter.setCannon(self: Fighter, out: boolean)
	if self.down or out == self.cannon or out and (self.punch or self.power) then
		return
	end
	self.cannon, self.firing, self.next = out, false, nil
	if not self.driven then
		-- It opens where it stands.
		self.goal = self.pilot:root()
		self.aim = nil
	end
end

function Fighter.fire(self: Fighter)
	if not self.down and self.aim then
		if not self.cannon then
			local aim = self.aim
			self:setCannon(true)
			self.aim = aim
		end
		self.firing = true
	end
end

-- Whether its hands are free for `kind`; when only the cannon is in the way, that goes in first.
local function free(self: Fighter, kind: "punch" | "power"): boolean
	if self.down or self.punch or self.power then
		return false
	end
	if self.cannon or self.pilot.open > 0 then
		self:setCannon(false)
		self.next = kind
		return false
	elseif self.boost then
		self.next = kind
		return false
	end
	return self.pilot.stun <= 0
end

function Fighter.hit(self: Fighter)
	local now = Clock.now()
	if free(self, "punch") and now >= self.punchAgain then
		self.next = nil
		self.punch = { at = now, stepped = false, done = 0, foe = nil :: any }
		self.punchAgain = now + self.robot.punch.next
		self.tell("Act", "Punch", now)
	end
end

function Fighter.special(self: Fighter)
	local now = Clock.now()
	if now >= self.powerAgain and free(self, "power") then
		self.next = nil
		self.power = { at = now, done = 0, struck = {} }
		self.powerAgain = now + self.robot.power.cooldown
		self.tell("Act", "Power", now)
		self:publish()
	end
end

-- A boost to the side `wish`, or back without one. The cannon may be out, but not while it charges. The driver's client knows the
-- same rule and is ahead, see Drive.
function Fighter.dodge(self: Fighter, wish: unknown)
	local now = Clock.now()
	if
		self.driven
		and not (self.down or self.punch or self.power or self.boost)
		and not self:charging()
		and self.pilot.stun <= 0
		and Fight.mayBoost(self.robot, self.boostFull, now)
	then
		local way = Fight.boostWay(wish, self.pilot:root())
		self.boost = { at = now, way = way }
		self.boostFull = Fight.boosted(self.robot, self.boostFull, now)
		self.tell("Act", "Boost", way)
	end
end

-- Calls `act` now, or right after the shot when the cannon is charging.
function Fighter.after(self: Fighter, act: () -> ())
	if self:charging() then
		self.later = act
	else
		act()
	end
end

-- Stands still, weapons away.
function Fighter.rest(self: Fighter)
	self.move, self.wantsGuard, self.firing, self.next = Vector3.zero, false, false, nil
	self.cannon, self.aim = false, nil
end

function Fighter.revive(self: Fighter)
	if self.down then
		self.pilot:shove(Vector3.zero, Fight.RISE)
	end
	self.health, self.energy, self.down, self.cheer = self.full, Fight.ENERGY, false, false
	self.chillUntil, self.burning, self.fortressUntil, self.boostFull = 0, 0, 0, 0
	self.powerAgain = Clock.now() + self.robot.power.cooldown * Fight.POWER_START
	self:publish()
end

-- Between two waves: gets this share of its health back; one that lies on the ground gets up with `up`.
function Fighter.mend(self: Fighter, share: number, up: number)
	if self.down then
		self.pilot:shove(Vector3.zero, Fight.RISE)
		self.down, self.health = false, self.full * up
	else
		self.health = math.min(self.health + self.full * share, self.full)
	end
	self.energy, self.burning = Fight.ENERGY, 0
	self:publish()
end

-- Knocked out.
function Fighter.fall(self: Fighter)
	self:rest()
	self.health = 0
	self.down, self.guard, self.later = true, false, nil
	self.punch, self.power, self.boost = nil, nil, nil
	self.chillUntil, self.burning, self.fortressUntil = 0, 0, 0
	if self:charging() then
		self.shot = nil
	end
end

local function lose(self: Fighter, damage: number)
	if not self.counts then
		return
	end
	self.health = math.max(self.health - damage, math.min(self.least, self.health))
	if self.health <= 0 then
		self:fall()
		self.onDown()
	end
end

function Fighter.hurt(self: Fighter, blow: Fight.Blow)
	if self.down then
		return
	end
	local now = Clock.now()
	local root = self.pilot:root()
	local result = Fight.take(self.robot.shield, blow, root, self.guard)
	local fortress = now < self.fortressUntil
	local damage, stun, push = result.damage, 0, blow.push

	if result.energy > 0 then
		self.energy = math.max(self.energy - result.energy, 0)
		self.energyWait = Fight.ENERGY_WAIT
	end
	self.felt[blow.kind] += 1
	if result.blocked then
		self.blocked += 1
		push = math.min(push, Fight.PUSH_BLOCKED)
		if self.energy <= 0 then
			self.guard = false
			stun = Fight.STUN_BROKEN
		end
	else
		if now >= self.steadyUntil then
			stun = blow.stun
		end
		if not fortress then
			if blow.chill then
				self.chillUntil = math.max(self.chillUntil, now + blow.chill)
			end
			self.burning = math.max(self.burning, blow.burn or 0)
		end
	end
	if fortress then
		damage *= self.robot.power.takes or 1
		stun, push = 0, push * Fight.FORTRESS_PUSH
	end

	if stun > 0 then
		self.steadyUntil = now + stun + Fight.STEADY
		self.boost = nil
		-- A punch that is nearly there still lands: with two at the same moment, both hit.
		if self.punch and Fight.stopsPunch(self.robot, now - self.punch.at) then
			self.punch = nil
		end
		if self.power and Fight.stopsPower(self.robot, now - self.power.at) then
			if self.power.done == 0 then
				self.powerAgain = now + self.robot.power.cooldown * Fight.POWER_STOPPED
			end
			self.power = nil
		end
	end

	local away = (root.Position - blow.from) * Vector3.new(1, 0, 1)
	local thrown = (if away.Magnitude > 0.1 then away.Unit else -root.LookVector) * push
	self.pilot:shove(thrown, stun)
	self.tell("Act", "Hurt", blow.kind, thrown, stun, damage, result.blocked)
	lose(self, damage)
	self:publish()
end

-- `land` decides whether something hits this mech. It does so as its driver saw that moment: a shield raised and a step
-- made in time count, although the news of them is still on its way. Otherwise a slow connection could block nothing.
function Fighter.meet(self: Fighter, land: () -> ())
	if self.lag <= 0 then
		land()
	else
		table.insert(self.blows, { at = Clock.now() + math.min(self.lag, LATEST), land = land })
	end
end

local function updateGuard(self: Fighter, dt: number)
	local can = self.wantsGuard
		and not (self.down or self.punch or self.power or self.boost)
		and not self:charging()
		and self.pilot.stun <= 0
		and self.energy > (if self.guard then 0 else Fight.ENERGY_LEAST)
	if can ~= self.guard then
		self.guard = can
		self:publish()
	end
	if self.guard then
		self.energy = math.max(self.energy - self.robot.shield.drain * dt, 0)
		self.energyWait = Fight.ENERGY_WAIT
	else
		self.energyWait -= dt
		if self.energyWait <= 0 then
			self.energy = math.min(self.energy + Fight.ENERGY_BACK * dt, Fight.ENERGY)
		end
	end
end

-- Whom the punch goes for: the enemy nearest to the crosshair, and then always the same one. Puppet works out the same.
local function chooseFoe(self: Fighter)
	local punch = self.punch
	if not punch or punch.foe and not punch.foe.down then
		return
	end
	punch.foe = nil
	local from = self.pilot.position
	local look = if self.aim then self.aim - from else self.pilot:root().LookVector
	local least = math.huge
	for _, foe in self.foes do
		local beside = if foe.down then nil else Fight.notices(self.robot, from, look, foe.pilot.position)
		if beside and beside < least then
			punch.foe, least = foe, beside
		end
	end
end

local function updatePunch(self: Fighter, now: number)
	if self.next and self.pilot.open <= 0 then
		if self.next == "punch" then
			self:hit()
		else
			self:special()
		end
	end
	local punch, rules = self.punch, self.robot.punch
	if not punch then
		return
	end
	local time = now - punch.at
	if not punch.stepped and time >= rules.step then
		punch.stepped = true
		self.pilot:shove(self.pilot:root().LookVector * rules.lunge, 0)
	end
	local moment = rules.hits[punch.done + 1]
	if moment and time >= moment then
		punch.done += 1
		local root = self.pilot:root()
		self.ring:strike(root, rules.reach, rules.arc, rules.damage)
		for _, foe in self.foes do
			foe:meet(function()
				if Fight.reaches(root, foe.pilot.position, rules.reach, rules.arc) then
					foe:hurt({
						kind = "punch",
						damage = rules.damage,
						from = root.Position,
						push = rules.push,
						stun = Fight.STUN,
						burn = rules.burn,
					})
				end
			end)
		end
	end
	if time >= rules.length then
		self.punch = nil
	end
end

-- Whether the power, let out on `root`, gets to this enemy.
local function reached(self: Fighter, root: CFrame, foe: any): boolean
	local rules = self.robot.power
	return Fight.reaches(root, foe.pilot.position, rules.reach, rules.arc)
		-- The breath does not go through a cover.
		and not (rules.kind == "inferno" and Field.blocked(self.ring.field, root.Position, foe.pilot.position))
end

local function burst(self: Fighter, root: CFrame, foe: any)
	local rules = self.robot.power
	foe:meet(function()
		-- The dash has touched it already.
		if rules.kind == "dash" or reached(self, root, foe) then
			foe:hurt({
				kind = "power",
				damage = rules.damage,
				from = root.Position,
				push = rules.push,
				stun = rules.stun,
				chill = rules.chill,
				burn = rules.burn,
			})
		end
	end)
end

local function updatePower(self: Fighter, now: number)
	local power, rules = self.power, self.robot.power
	if not power then
		return
	end
	local time = now - power.at
	if rules.kind == "fortress" then
		if power.done == 0 and time >= rules.release then
			power.done = 1
			self.fortressUntil = now + (rules.lasts or 0)
			self:publish()
		end
	elseif time >= rules.release and time < rules.till + 0.1 then
		local root = self.pilot:root()
		if rules.kind == "dash" then
			-- It hits everybody once, as soon as it is there.
			for _, foe in self.foes do
				if not power.struck[foe] and reached(self, root, foe) then
					power.struck[foe], power.done = true, 1
					burst(self, root, foe)
				end
			end
		elseif power.done < rules.hits then
			-- Several hits are spread over the time it acts.
			if time >= rules.release + power.done * (rules.till - rules.release) / rules.hits then
				power.done += 1
				self.ring:strike(root, rules.reach, rules.arc, rules.damage)
				for _, foe in self.foes do
					burst(self, root, foe)
				end
			end
		end
	end
	if rules.kind == "dash" and time >= rules.release and time < rules.till then
		-- Nothing stops the dash: it breaks what stands in its way.
		self.ring:touch(self.pilot.position, Fight.thick(self.robot), Fight.DASH_COVER)
	end
	if time >= rules.length then
		self.power = nil
	end
end

local function land(self: Fighter, center: Vector3)
	local rules = self.robot.shot
	for i, cover in self.ring.covers do
		self.ring:hurt(i, Fight.shotDamage(rules, center, cover.position), center)
	end
	-- Felt from where it was shot, so that a shield in front helps.
	local from = self.pilot.position
	for _, foe in self.foes do
		foe:meet(function()
			local damage = Fight.shotDamage(rules, center, foe.pilot.position)
			if damage > 0 then
				foe:hurt({
					kind = "shot",
					damage = damage,
					from = from,
					push = rules.push * damage / rules.damage,
					stun = Fight.STUN,
					chill = rules.chill,
					burn = rules.burn,
					shock = rules.shock,
				})
			end
		end)
	end
end

-- The enemy that stops a shot on its way to the ground at `target`, or else the one that it hits best there; and whether it was on
-- the way. Puppet works out the same.
local function victim(self: Fighter, target: Vector3): (any, boolean)
	local best: any, nearest = nil, math.huge
	for _, foe in self.foes do
		local far = if foe.down then nil else Fight.inWay(foe.robot, self.pilot.position, target, foe.pilot.position)
		if far and far < nearest then
			best, nearest = foe, far
		end
	end
	if best then
		return best, true
	end
	local most = 0
	for _, foe in self.foes do
		local damage = if foe.down then 0 else Fight.shotDamage(self.robot.shot, target, foe.pilot.position)
		if damage > most then
			best, most = foe, damage
		end
	end
	return best, false
end

local function updateShot(self: Fighter, now: number)
	local shot = self.shot
	if not shot then
		local settle = if self.driven then SETTLE_DRIVEN else SETTLE
		if
			self.firing
			and self.aim
			and not (self.guard or self.boost)
			and now >= self.readyAt
			and self.pilot.aimed > settle
		then
			self.firing = false
			local at = now + self.robot.shot.charge + 0.1
			local flight = Shot.flight(self.robot, self.pilot:root(), self.aim)
			self.shot = { at = at, target = self.aim, flight = flight, gone = false }
			self.readyAt = at + self.robot.shot.cooldown
			self.tell("Shot", at, self.aim, flight)
		end
		return
	end
	if now >= shot.at then
		if not self.driven and self.aim == shot.target then
			self.aim = nil
			self:publish()
		end
		if not shot.gone then
			-- Now it is clear what stands in its way.
			shot.gone = true
			local foe, inWay = victim(self, shot.target)
			local from = Shot.muzzle(self.robot, self.pilot:root())
			local stopped = Shot.stopped(self.ring.field, from, if foe then foe.pilot.position else shot.target)
			if not stopped and inWay then
				-- Nothing flies through a mech.
				stopped = foe.pilot.position
			end
			if stopped then
				shot.target = stopped
				shot.flight = ((stopped - from) * Vector3.new(1, 0, 1)).Magnitude / Shot.SPEED
			end
		end
		local later = self.later
		if later then
			self.later = nil
			later()
		end
	end
	if now >= shot.at + shot.flight then
		self.shot = nil
		land(self, shot.target)
	end
end

function Fighter.update(self: Fighter, dt: number)
	local now = Clock.now()
	local pilot = self.pilot
	if self.down then
		pilot.stun = math.max(pilot.stun, 0.1)
	end
	if self.burning > 0 then
		local fire = math.min(Fight.BURNING * dt, self.burning)
		self.burning -= fire
		lose(self, fire)
	end
	pilot.chilled = now < self.chillUntil
	local boost = self.boost
	if boost and now - boost.at >= self.robot.boost.time + Fight.BOOST_REST then
		boost, self.boost = nil, nil
	end
	updateGuard(self, dt)
	local target = targetOf(self)
	chooseFoe(self)
	if self.driven then
		pilot:drive(dt, {
			move = self.move,
			cannon = self.cannon,
			target = target,
			guard = self.guard,
			punch = if self.punch then now - self.punch.at else nil,
			power = if self.power then now - self.power.at else nil,
			boost = if boost then now - boost.at else nil,
			way = if boost then boost.way else nil,
			foe = if self.punch and self.punch.foe then self.punch.foe.pilot.position else nil,
		}, self.ring.field)
	else
		pilot:step(dt, self.goal, self.cannon, target, self.ring.field)
	end
	if pilot.slam > Fight.SLAM and not self.down then
		self.ring:touch(pilot.position, Fight.thick(self.robot), Fight.SLAM_COVER)
		self:hurt({
			kind = "wall",
			damage = Fight.SLAM_DAMAGE,
			from = pilot.position + pilot.against * 10,
			push = Fight.SLAM_PUSH,
			stun = 0,
		})
	end
	while self.blows[1] and now >= self.blows[1].at do
		(table.remove(self.blows, 1) :: any).land()
	end
	updatePunch(self, now)
	updatePower(self, now)
	updateShot(self, now)

	self.sincePublish += dt
	if self.sincePublish > (if self.driven then PUBLISH_DRIVEN else PUBLISH) then
		self:publish()
	end
end

return Fighter
