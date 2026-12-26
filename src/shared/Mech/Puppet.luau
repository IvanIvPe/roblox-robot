--!strict
-- Moves a mech on this client. The server only says where it goes and what it holds, in the attributes of the model:
-- `Goal` and `Root` (CFrame), `Cannon`, `Guard`, `Down`, `Cheer` (boolean), `Open` (seconds), `Target` (Vector3 or nothing),
-- `Health`, and until when it is frozen or in its fortress (`ChillUntil`, `FortressUntil`, by the clock of the server). A shot
-- comes through the BindableEvent `Shot` in the model, before it is fired; a punch, a power and a hit through `Act`. The model
-- is only on this client: client/Seen makes it and brings the news of the server into it.
-- Every client computes the pose and the effects itself. With `Driven` it goes where `Move` says; when the player of this
-- client is the driver (`Driver`, a user id), at once by the wishes in Helm.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Effects = require(script.Parent.Effects)
local Field = require(script.Parent.Field)
local Fight = require(script.Parent.Fight)
local Helm = require(script.Parent.Helm)
local Mech = require(script.Parent)
local Motion = require(script.Parent.Motion)
local Pilot = require(script.Parent.Pilot)
local Pose = require(script.Parent.Pose)
local Robots = require(script.Parent.Robots)
local Shot = require(script.Parent.Shot)

local Puppet = {}

-- Every mech on this client, for the others: they don't walk through each other, and the crosshair finds them.
Puppet.mechs = {} :: { [Model]: Pilot.Pilot }

local LONGEST_STEP = 1 / 30
local MOST_STEPS = 6
-- Where the invisible driver waits, for the name above the mech.
local NAME_HEIGHT = 44
-- The driver feels every step; less than those who stand beside it.
local OWN_SHAKE = 0.4
-- A power goes for an enemy this much further than it reaches, otherwise straight on. For a punch see Fight.notices.
local NOTICES = 8
-- The driver's own client starts a boost before the server hears of it. For so long the news of it says nothing new, and the
-- number of boosts that the server sends may be the old one.
local AHEAD = 0.8
-- What is felt of a boost is gone after so many seconds.
local RUSH = 0.45
-- A dash is much faster than the news of it: so long around it, nothing pulls the mech to where the server saw it last.
local DASH_AFTER = 0.35
-- Where a hit is seen: height, and in front of the middle of the body or of the shield.
local HIT_HEIGHT, HIT_FRONT, SHIELD_FRONT = 21, 6, 12

-- Whether `other` is an enemy of `model` that still stands.
function Puppet.hostile(model: Model, other: Model): boolean
	return other:GetAttribute("Side") ~= model:GetAttribute("Side") and other:GetAttribute("Down") ~= true
end

-- Yields until every piece has arrived. Returns a function that lets go of the mech.
function Puppet.attach(model: Model): () -> ()
	local robot = Robots.of(model)
	local size = robot.scale
	local field: Field.Field = {
		center = model:GetAttribute("FieldCenter") :: Vector3,
		radius = model:GetAttribute("FieldRadius") :: number,
		wall = model:GetAttribute("FieldWall") :: number,
		covers = Field.seen(),
	}
	local show = Pose.bind(model)
	local effects = Effects.new(model)

	local start = model:GetAttribute("Root") :: CFrame
	local pilot = Pilot.new(start, robot, model:GetAttribute("Open") :: number)
	local motion = Motion.new((Mech :: any).rig(robot.id), Pose.scaled(start, 1 / size), robot)
	Puppet.mechs[model] = pilot

	-- The times a punch and a power started, and whether the punch has stepped forward.
	local punchAt: number?, powerAt: number?
	local stepped, released, struck = false, false, 0
	-- Whom the punch goes for.
	local punched: Model?
	local dashUntil = 0
	-- By the clock of this client, so that others see the whole boost, only later.
	local boostAt: number?, boostWay = nil, Vector3.zero
	local pressedAt, boostFull = -math.huge, 0
	local function boost(way: Vector3)
		boostAt, boostWay = workspace:GetServerTimeNow(), way
		effects:boost(pilot:root(), way)
	end

	local corrected = model:GetAttributeChangedSignal("Root"):Connect(function()
		if workspace:GetServerTimeNow() < dashUntil then
			return
		end
		local root, open = model:GetAttribute("Root") :: CFrame, model:GetAttribute("Open") :: number
		if Helm.model == model and model:GetAttribute("Stamp") then
			pilot:reconcile(model:GetAttribute("Stamp") :: number, root, open)
		else
			pilot:correct(root, open)
		end
	end)

	local shot: Effects.Fired?
	local charge = 0
	local announced = (model:WaitForChild("Shot") :: BindableEvent).Event:Connect(function(at, target, flight)
		shot = { at = at, target = target, flight = flight }
		charge = 0
		effects:charge()
	end)

	local acts = (model:WaitForChild("Act") :: BindableEvent).Event:Connect(function(name, ...)
		if name == "Punch" then
			punchAt, stepped, struck, punched = ..., false, 0, nil
			effects:punch()
		elseif name == "Power" then
			local at: number = ...
			powerAt, released = at, false
			if robot.power.speed then
				dashUntil = at + robot.power.till + DASH_AFTER
			end
			effects:gather()
		elseif name == "Boost" then
			if Helm.model ~= model or workspace:GetServerTimeNow() - pressedAt > AHEAD then
				boost(...)
			end
		elseif name == "Hurt" then
			local kind: string, push: Vector3, stun: number, damage: number, blocked: boolean = ...
			local way = if push.Magnitude > 0.01 then push.Unit else -pilot:root().LookVector
			local strength = if blocked then 0.4 else math.clamp(damage / Fight.FULL_HIT, 0.3, 1.3)
			pilot:shove(push, stun)
			motion:hurt(pilot:root(), way, strength)
			local now = workspace:GetServerTimeNow()
			if stun > 0 then
				boostAt = nil
			end
			if stun > 0 and punchAt and Fight.stopsPunch(robot, now - punchAt) then
				punchAt = nil
			end
			if stun > 0 and powerAt and Fight.stopsPower(robot, now - powerAt) then
				powerAt = nil
				effects:calm()
			end
			local front = way * (if blocked then SHIELD_FRONT else HIT_FRONT)
			effects:hurt(pilot.position + (Vector3.yAxis * HIT_HEIGHT - front) * size, way, strength, blocked, kind)
		end
	end)

	local function wounds()
		effects:wounds(Robots.left(model))
	end
	local wounded = model:GetAttributeChangedSignal("Health"):Connect(wounds)
	wounds()

	-- The enemy that a power would go for.
	local function foe(reach: number): Vector3?
		local best: Vector3?
		local nearest = reach + NOTICES
		for other, theirs in Puppet.mechs do
			local offset = theirs.position - pilot.position
			if
				offset.Magnitude < nearest
				and offset:Dot(pilot:root().LookVector) > 0
				and Puppet.hostile(model, other)
			then
				best, nearest = theirs.position, offset.Magnitude
			end
		end
		return best
	end

	-- The enemy that the punch goes for: the one nearest to where the driver looks, and then always the same one. The server works
	-- out the same.
	local function punchFoe(target: Vector3?): Vector3?
		if not punched or not Puppet.mechs[punched] or not Puppet.hostile(model, punched) then
			punched = nil
			local look = if target then target - pilot.position else pilot:root().LookVector
			local least = math.huge
			for other, theirs in Puppet.mechs do
				local beside = if Puppet.hostile(model, other)
					then Fight.notices(robot, pilot.position, look, theirs.position)
					else nil
				if beside and beside < least then
					punched, least = other, beside
				end
			end
		end
		local theirs = if punched then Puppet.mechs[punched] else nil
		return theirs and theirs.position
	end

	local wasDown, guard = false, false
	-- The enemy that is in the way of a shot on the ground at `target`, or else the one it would hit best there; and whether it is in
	-- the way. Barrel and bolt go for its chest.
	local function victim(target: Vector3): (Pilot.Pilot?, boolean)
		local best: Pilot.Pilot?, nearest = nil, math.huge
		for other, theirs in Puppet.mechs do
			local far = if Puppet.hostile(model, other)
				then Fight.inWay(theirs.robot, pilot.position, target, theirs.position)
				else nil
			if far and far < nearest then
				best, nearest = theirs, far
			end
		end
		if best then
			return best, true
		end
		local most = 0
		for other, theirs in Puppet.mechs do
			local damage = Fight.shotDamage(robot.shot, target, theirs.position)
			if damage > most and Puppet.hostile(model, other) then
				best, most = theirs, damage
			end
		end
		return best, false
	end
	local function chest(of: Pilot.Pilot): Vector3
		return Fight.chest(of.robot, of.position)
	end

	local lastOpen, wasLocked = pilot.open, motion.locked
	local moved = RunService.PreSimulation:Connect(function(dt)
		local now = workspace:GetServerTimeNow()
		local down = model:GetAttribute("Down") == true
		if down ~= wasDown then
			wasDown = down
			if down then
				if shot then
					effects:cancel()
				end
				shot, charge, punchAt, powerAt, boostAt = nil, 0, nil, nil, nil
				effects:calm()
				effects:fall()
			else
				pilot.stun = Fight.RISE
				effects:rise()
			end
		end
		if down then
			pilot.stun = math.max(pilot.stun, 0.1)
		end
		if shot then
			charge = math.clamp(1 - (shot.at - now) / robot.shot.charge, 0, 1)
			if now >= shot.at then
				motion:kick()
				local hit, inWay = victim(shot.target)
				local from = Shot.muzzle(robot, pilot:root())
				-- The server works out the same: whether a cover stands in the way.
				local stopped = Shot.stopped(field, from, if hit then chest(hit) else shot.target)
				if stopped then
					shot.target = Vector3.new(stopped.X, shot.target.Y, stopped.Z)
					shot.flight = (stopped - from).Magnitude / Shot.SPEED
				elseif hit and inWay then
					shot.target = Vector3.new(hit.position.X, shot.target.Y, hit.position.Z)
					shot.flight = (chest(hit) - from).Magnitude / Shot.SPEED
				end
				effects:fire(
					shot,
					if stopped
						then function()
							return stopped
						end
						elseif hit then function()
							return chest(hit)
						end
						else nil
				)
				shot = nil
				charge = 0
			end
		end

		local punch = if punchAt then math.max(now - punchAt, 0) else nil
		if punch and punch >= robot.punch.length then
			punch, punchAt = nil, nil
		elseif punch and punch >= robot.punch.step and not stepped then
			stepped = true
			pilot:shove(pilot:root().LookVector * robot.punch.lunge, 0)
		end
		if punch and struck < #robot.punch.hits and punch >= robot.punch.hits[struck + 1] then
			struck += 1
			effects:strike(pilot:root())
		end
		local power = if powerAt then math.max(now - powerAt, 0) else nil
		if power and power >= robot.power.length then
			power, powerAt = nil, nil
			effects:calm()
		elseif power and power >= robot.power.release and not released then
			released = true
			effects:release(pilot:root())
		end

		if boostAt and now - boostAt >= robot.boost.time + Fight.BOOST_REST then
			boostAt = nil
		end

		local mine = Helm.model == model
		if mine then
			-- The same rules as on the server, without waiting for it.
			local full = model:GetAttribute("BoostFull") :: number
			if now - pressedAt < AHEAD then
				full = math.max(full, boostFull)
			end
			if Helm.way then
				pressedAt, boostFull = now, Fight.boosted(robot, full, now)
				full = boostFull
				boost(Helm.way)
				Helm.way, Helm.rush = nil, 1
			end
			Helm.rush = math.max(Helm.rush - dt / RUSH, 0)
			Helm.boosts = Fight.boosts(robot, full, now)
			Helm.mayBoost = Fight.mayBoost(robot, full, now)
				and not Helm.held()
				and not (down or punch or power or shot or boostAt)
				and pilot.stun <= 0
			local energy = model:GetAttribute("Energy") :: number
			guard = Helm.guard
				and not Helm.held()
				and not (down or punch or power or shot or boostAt)
				and pilot.stun <= 0
				and energy > (if guard then 0 else Fight.ENERGY_LEAST)
		else
			guard = model:GetAttribute("Guard") == true
		end
		local move = if mine then Helm.move else (model:GetAttribute("Move") :: Vector3?) or Vector3.zero
		local target = model:GetAttribute("Target") :: Vector3?
		if shot then
			target = shot.target
		elseif mine then
			target = Shot.reach(pilot.position, Helm.aim, field)
		end
		local driven = model:GetAttribute("Driven") == true
		local cheer = model:GetAttribute("Cheer") == true
		local goal = model:GetAttribute("Goal") :: CFrame
		local cannon = model:GetAttribute("Cannon") == true
		local goesFor = if punch then punchFoe(target) else nil
		local pointed = if punch then goesFor elseif power then foe(robot.power.reach) else target
		pilot.chilled = now < (model:GetAttribute("ChillUntil") :: number)
		if cannon and pointed then
			local hit = victim(pointed)
			pointed = if hit then chest(hit) else pointed
		end
		-- After a freeze: several short steps, or the springs would jump.
		local steps = math.clamp(math.ceil(dt / LONGEST_STEP), 1, MOST_STEPS)
		local pose: Motion.Pose
		for part = 1, steps do
			local short = math.min(dt / steps, LONGEST_STEP)
			if driven then
				pilot:drive(short, {
					move = move,
					cannon = cannon,
					target = target,
					guard = guard,
					punch = punch,
					power = power,
					boost = if boostAt then now - boostAt + (part - 1) * short else nil,
					way = boostWay,
					foe = goesFor,
				}, field)
			else
				pilot:step(short, goal, cannon, target, field)
			end
			for other, theirs in Puppet.mechs do
				if other ~= model then
					pilot:apart(theirs.position, Fight.apart(robot, theirs.robot))
				end
			end
			pose = motion:step(short, {
				root = Pose.scaled(pilot:root(), 1 / size),
				velocity = pilot:velocity() / size,
				turn = pilot.turn,
				open = pilot.open,
				target = if pointed then pointed / size else nil,
				charge = charge,
				punch = punch,
				power = power,
				boost = if boostAt and now - boostAt < robot.boost.time then boostWay else nil,
				guard = guard,
				down = down,
				cheer = cheer,
			})
			if motion.fell then
				effects:knees(pilot.position)
			end
			if motion.landed then
				effects:step(motion.landed, motion.weight, if mine then OWN_SHAKE else 1)
			end
		end
		if mine then
			pilot:remember(now)
			Helm.root = pilot:root()
			Helm.ready = pilot.aimed > 0 and not shot
		end
		show(pose)
		effects:swing(motion.strike.value, motion.strikeL.value)

		if lastOpen <= 0 and pilot.open > 0 then
			effects:open()
		elseif lastOpen >= Pilot.OPEN and pilot.open < Pilot.OPEN then
			effects:close()
		end
		if motion.locked and not wasLocked then
			effects:lock()
		end
		lastOpen, wasLocked = pilot.open, motion.locked
	end)

	-- After the physics step, when the muzzle is where it will be drawn.
	local drawn = RunService.PreRender:Connect(function(dt)
		local now = workspace:GetServerTimeNow()
		local jets = if boostAt and now - boostAt < robot.boost.time then boostWay else nil
		effects:update(dt, now, charge, if shot then shot.target else nil, guard, pilot:root(), jets)
		local driver = model:GetAttribute("Driver") :: number?
		local rider = driver and Players:GetPlayerByUserId(driver)
		local body = rider and rider.Character and rider.Character.PrimaryPart
		if body and body.Anchored then
			body.CFrame = pilot:root() + Vector3.yAxis * (NAME_HEIGHT * size)
		end
	end)

	if model:GetAttribute("Arrives") then
		effects:arrive(pilot.position)
	end
	return function()
		for _, connection in { corrected, announced, acts, wounded, moved, drawn } do
			connection:Disconnect()
		end
		Puppet.mechs[model] = nil
		effects:destroy()
	end
end

return Puppet
