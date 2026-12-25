--!strict
-- The training of one player: says when a step of Lessons is done. The computer stands there and does only what the player
-- learns to answer, and nobody can be knocked out. It lives on when the mechs are new (`use`).

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Fight = require(Shared.Mech.Fight)
local Lessons = require(Shared.Mech.Lessons)

local Clock = require(script.Parent.Clock)
local Fighter = require(script.Parent.Fighter)

local Lesson = {}
Lesson.__index = Lesson

-- Nobody gets stuck: after so many seconds the next step comes in any case.
local LONGEST = 25
-- The computer comes to a player who hasn't found it by then.
local COMES = 10
-- Its punches while the player learns the shield: the first one after they had time to read, then one after the other.
local FIRST_BLOW, NEXT_BLOW = 2.2, 2.4
-- The share of health that nobody loses in the training. What the enemy has lost stays lost: the first real fight is short.
local ENEMY_KEEPS, KEEPS = 0.4, 0.5
-- It stands this much nearer than its punch reaches, like Brain.
local ROOM = 4

local FLAT = Vector3.new(1, 0, 1)

type Data = {
	me: Fighter.Fighter,
	foe: Fighter.Fighter,
	step: number,
	since: number,
	-- What was counted when this step began.
	before: number,
	used: boolean,
	-- The last step ended because its time was up.
	missed: boolean,
	blowAt: number,
}
export type Lesson = typeof(setmetatable({} :: Data, Lesson))

local function begin(self: Lesson, step: number)
	local me, foe = self.me, self.foe
	self.step, self.since, self.used = step, Clock.now(), false
	self.blowAt = self.since + FIRST_BLOW
	local id = if Lessons.list[step] then Lessons.list[step].id else nil
	self.before = if id == "shoot"
		then foe.felt.shot
		elseif id == "punch" then foe.felt.punch
		elseif id == "shield" then me.blocked
		else 0
	if id == "power" then
		me.powerAgain = self.since
		me:publish()
	end
end

function Lesson.new(): Lesson
	return setmetatable({ step = 1, since = 0, before = 0, used = false, missed = false, blowAt = 0 } :: any, Lesson)
end

-- From now on with these two mechs. The step that was not done begins anew.
function Lesson.use(self: Lesson, me: Fighter.Fighter, foe: Fighter.Fighter)
	self.me, self.foe = me, foe
	me.least, foe.least = me.robot.health * KEEPS, foe.robot.health * ENEMY_KEEPS
	begin(self, self.step)
end

-- The step for the screen, or nil when there is nothing to do right now.
function Lesson.shown(self: Lesson): string?
	local step = Lessons.list[self.step]
	if not step then
		return nil
	end
	local id = step.id
	if id == "power" and not self.used and Clock.now() < self.me.powerAgain then
		return nil
	end
	return id
end

local function distance(self: Lesson): number
	return ((self.foe.pilot.position - self.me.pilot.position) * FLAT).Magnitude
end

-- How near `one` goes to the other to punch.
local function near(one: Fighter.Fighter, other: Fighter.Fighter): number
	return math.max(one.robot.punch.reach - ROOM, Fight.apart(one.robot, other.robot) + 1)
end

local function done(self: Lesson, id: string): boolean
	local me, foe = self.me, self.foe
	if id == "open" then
		return me.cannon
	elseif id == "shoot" then
		return foe.felt.shot > self.before
	elseif id == "close" then
		return not me.cannon
	elseif id == "boost" then
		return me.boost ~= nil
	elseif id == "walk" then
		return distance(self) <= near(me, foe) + 2
	elseif id == "punch" then
		-- Twice, also with the blades that cut twice in one punch.
		return foe.felt.punch >= self.before + 2 * #me.robot.punch.hits
	elseif id == "shield" then
		return me.blocked > self.before
	end
	-- Not before one has seen what it does.
	self.used = self.used or me.power ~= nil
	return self.used and me.power == nil
end

-- What the computer does meanwhile.
local function pose(self: Lesson, id: string, now: number)
	local me, foe = self.me, self.foe
	local offset = (me.pilot.position - foe.pilot.position) * FLAT
	foe:setCannon(false)
	foe.wantsGuard, foe.move = false, Vector3.zero
	foe.aim = me.pilot.position
	local comes = id == "shield" or id == "walk" and now - self.since > COMES
	if comes and offset.Magnitude > near(foe, me) then
		foe.move = offset.Unit
	elseif id == "shield" and now >= self.blowAt then
		foe:hit()
		self.blowAt = now + math.max(NEXT_BLOW, foe.robot.punch.next)
	end
end

-- Call it every frame. True when the last step is done.
function Lesson.update(self: Lesson): boolean
	local step = Lessons.list[self.step]
	if not step then
		return true
	end
	local now = Clock.now()
	pose(self, step.id, now)
	if step.id == "shoot" and not self.me.cannon and not self.me.shot then
		-- Closed it again without a shot.
		begin(self, self.step - 1)
	elseif done(self, step.id) then
		self.missed = false
		begin(self, self.step + 1)
	elseif now - self.since > LONGEST then
		self.missed = true
		-- Without the cannon out there is nothing to shoot with or to close.
		begin(self, math.max(self.step + 1, Lessons.index.boost))
	end
	return self.step > #Lessons.list
end

-- The training is over: the player is whole again, the enemy keeps the health it has.
function Lesson.finish(self: Lesson)
	self.step = #Lessons.list + 1
	local me, foe = self.me, self.foe
	local left = foe.health
	me.least, foe.least = 0, 0
	for _, fighter in { me, foe } do
		fighter:rest()
		fighter:revive()
	end
	foe.health = left
	foe:publish()
end

return Lesson
