--!strict
-- One mech on the server: where it is, its weapons, its shield and its health. Whoever commands it (a player inside, a
-- player on foot, the computer) only writes wishes here; `update` does what the rules allow and tells the clients.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Fight = require(Shared.Mech.Fight)
local Pilot = require(Shared.Mech.Pilot)
local Shot = require(Shared.Mech.Shot)

local Ground = require(script.Parent.Ground)

local Fighter = {}
Fighter.__index = Fighter

local PUBLISH, PUBLISH_DRIVEN = 0.5, 0.1
-- Seconds the barrel gets to settle on the target.
local SETTLE, SETTLE_DRIVEN = 0.5, 0.15

type Fired = { at: number, target: Vector3, flight: number }
type Punch = { at: number, stepped: boolean, hit: boolean }
type Data = {
	model: Model,
	announce: RemoteEvent,
	act: RemoteEvent,
	pilot: Pilot.Pilot,
	field: Pilot.Field,

	-- With `driven` it goes where `move` says, otherwise it walks to `goal`.
	driven: boolean,
	move: Vector3,
	goal: CFrame,
	-- How long the wishes of the driver travel.
	lag: number,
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
	-- The punch waits until the cannon is closed.
	punchLater: boolean,
	-- Something asked for while the cannon charges; done right after the shot.
	later: (() -> ())?,

	guard: boolean,
	energy: number,
	energyWait: number,
	health: number,
	down: boolean,
	steadyUntil: number,
	wins: number,

	sincePublish: number,
	-- Set by the arena.
	onShot: (self: any, center: Vector3) -> (),
	onPunch: (self: any) -> (),
	onDown: (self: any) -> (),
}
export type Fighter = typeof(setmetatable({} :: Data, Fighter))

local function nothing() end

function Fighter.new(model: Model, home: CFrame, field: Pilot.Field): Fighter
	model:SetAttribute("FieldCenter", field.center)
	model:SetAttribute("FieldRadius", field.radius)
	return setmetatable(
		{
			model = model,
			announce = model:FindFirstChild("Shot") :: RemoteEvent,
			act = model:FindFirstChild("Act") :: RemoteEvent,
			pilot = Pilot.new(home),
			field = field,
			driven = false,
			move = Vector3.zero,
			goal = home,
			lag = 0,
			aim = nil :: Vector3?,
			cannon = false,
			firing = false,
			wantsGuard = false,
			cheer = false,
			shot = nil :: Fired?,
			readyAt = 0,
			punch = nil :: Punch?,
			punchAgain = 0,
			punchLater = false,
			later = nil :: (() -> ())?,
			guard = false,
			energy = Fight.ENERGY,
			energyWait = 0,
			health = Fight.HEALTH,
			down = false,
			steadyUntil = 0,
			wins = 0,
			sincePublish = 0,
			onShot = nothing,
			onPunch = nothing,
			onDown = nothing,
		} :: Data,
		Fighter
	)
end

function Fighter.charging(self: Fighter): boolean
	return self.shot ~= nil and self.shot.at > workspace:GetServerTimeNow()
end

-- Where the barrel or the body points, or nil.
local function targetOf(self: Fighter): Vector3?
	local shot = self.shot
	if shot and shot.at > workspace:GetServerTimeNow() then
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
	model:SetAttribute("Stamp", if self.driven then workspace:GetServerTimeNow() - self.lag else nil)
	model:SetAttribute("Open", self.pilot.open)
	model:SetAttribute("Root", self.pilot:root())
end

-- The point under the crosshair. With the cannon out: the place on the ground that the cannon can reach. False when the
-- wish is nonsense.
function Fighter.aimAt(self: Fighter, wish: unknown): boolean
	local point = Shot.reach(self.pilot.position, wish)
	if not point then
		return false
	end
	self.aim = Vector3.new(point.X, Ground.under(point), point.Z)
	return true
end

function Fighter.setCannon(self: Fighter, out: boolean)
	if self.down or out == self.cannon or out and self.punch then
		return
	end
	self.cannon, self.firing, self.punchLater = out, false, false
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

function Fighter.hit(self: Fighter)
	if self.down then
		return
	end
	if self.cannon or self.pilot.open > 0 then
		self:setCannon(false)
		self.punchLater = true
		return
	end
	local now = workspace:GetServerTimeNow()
	if now < self.punchAgain or self.pilot.stun > 0 then
		return
	end
	self.punchLater = false
	self.punch = { at = now, stepped = false, hit = false }
	self.punchAgain = now + Fight.PUNCH_NEXT
	self.act:FireAllClients("Punch", now)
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
	self.move, self.wantsGuard, self.firing, self.punchLater = Vector3.zero, false, false, false
	self.cannon, self.aim = false, nil
end

function Fighter.revive(self: Fighter)
	if self.down then
		self.pilot:shove(Vector3.zero, Fight.RISE)
	end
	self.health, self.energy, self.down, self.cheer = Fight.HEALTH, Fight.ENERGY, false, false
	self:publish()
end

-- A hit of `damage` that comes from the place `from`. Without `counts` it is only felt.
function Fighter.hurt(self: Fighter, damage: number, from: Vector3, counts: boolean)
	if self.down then
		return
	end
	local now = workspace:GetServerTimeNow()
	local root = self.pilot:root()
	local result = Fight.take(damage, root, from, self.guard)
	local stun = 0
	if result.blocked then
		self.energy -= result.energy
		self.energyWait = Fight.ENERGY_WAIT
		if self.energy <= 0 then
			self.energy, self.guard = 0, false
			stun = Fight.STUN_BROKEN
		end
	elseif now >= self.steadyUntil then
		stun = Fight.STUN
	end
	if stun > 0 then
		self.steadyUntil = now + stun + Fight.STEADY
		-- A punch that is nearly there still lands: with two at the same moment, both hit.
		if self.punch and now - self.punch.at < Fight.PUNCH_HIT - Fight.PUNCH_COMMIT then
			self.punch = nil
		end
	end

	local away = (root.Position - from) * Vector3.new(1, 0, 1)
	local way = if away.Magnitude > 0.1 then away.Unit else -root.LookVector
	local push = way
		* (if result.blocked then Fight.PUSH_BLOCKED else Fight.PUSH * math.min(damage / Fight.PUNCH_DAMAGE, 1.2))
	self.pilot:shove(push, stun)
	if counts then
		self.health = math.max(self.health - result.damage, 0)
	end
	self.act:FireAllClients("Hurt", push, stun, result.damage, result.blocked)

	if self.health <= 0 then
		self:rest()
		self.down, self.guard, self.punch, self.later = true, false, nil, nil
		if self:charging() then
			self.shot = nil
		end
		self:onDown()
	end
	self:publish()
end

local function updateGuard(self: Fighter, dt: number)
	local can = self.wantsGuard
		and not self.down
		and not self.punch
		and not self:charging()
		and self.pilot.stun <= 0
		and self.energy > (if self.guard then 0 else Fight.ENERGY_LEAST)
	if can ~= self.guard then
		self.guard = can
		self:publish()
	end
	if self.guard then
		self.energy = math.max(self.energy - Fight.ENERGY_DRAIN * dt, 0)
		self.energyWait = Fight.ENERGY_WAIT
	else
		self.energyWait -= dt
		if self.energyWait <= 0 then
			self.energy = math.min(self.energy + Fight.ENERGY_BACK * dt, Fight.ENERGY)
		end
	end
end

local function updatePunch(self: Fighter, now: number)
	if self.punchLater and self.pilot.open <= 0 then
		self:hit()
	end
	local punch = self.punch
	if not punch then
		return
	end
	local time = now - punch.at
	if not punch.stepped and time >= Fight.PUNCH_STEP then
		punch.stepped = true
		self.pilot:shove(self.pilot:root().LookVector * Fight.PUNCH_LUNGE, 0)
	end
	if not punch.hit and time >= Fight.PUNCH_HIT then
		punch.hit = true
		self:onPunch()
	end
	if time >= Fight.PUNCH_LENGTH then
		self.punch = nil
	end
end

local function updateShot(self: Fighter, now: number)
	local shot = self.shot
	if not shot then
		local settle = if self.driven then SETTLE_DRIVEN else SETTLE
		if self.firing and self.aim and not self.guard and now >= self.readyAt and self.pilot.aimed > settle then
			self.firing = false
			local at = now + Shot.CHARGE + 0.1
			local flight = Shot.flight(self.pilot:root(), self.aim)
			self.shot = { at = at, target = self.aim, flight = flight }
			self.readyAt = at + Shot.COOLDOWN
			self.announce:FireAllClients(at, self.aim, flight)
		end
		return
	end
	if now >= shot.at then
		if not self.driven and self.aim == shot.target then
			self.aim = nil
			self:publish()
		end
		local later = self.later
		if later then
			self.later = nil
			later()
		end
	end
	if now >= shot.at + shot.flight then
		self.shot = nil
		self:onShot(shot.target)
	end
end

function Fighter.update(self: Fighter, dt: number)
	local now = workspace:GetServerTimeNow()
	local pilot = self.pilot
	if self.down then
		pilot.stun = math.max(pilot.stun, 0.1)
	end
	updateGuard(self, dt)
	local target = targetOf(self)
	if self.driven then
		pilot:drive(dt, {
			move = self.move,
			cannon = self.cannon,
			target = target,
			guard = self.guard,
			punch = self.punch ~= nil,
		}, self.field)
	else
		pilot:step(dt, self.goal, self.cannon, target)
	end
	updatePunch(self, now)
	updateShot(self, now)

	self.sincePublish += dt
	if self.sincePublish > (if self.driven then PUBLISH_DRIVEN else PUBLISH) then
		self:publish()
	end
end

return Fighter
