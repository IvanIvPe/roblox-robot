--!strict
-- Moves a mech on this client. The server only says where it goes and what it holds, in the attributes of the model:
-- `Goal` and `Root` (CFrame), `Cannon`, `Guard`, `Down`, `Cheer` (boolean), `Open` (seconds), `Target` (Vector3 or nothing),
-- `Health`. A shot comes through the RemoteEvent `Shot` in the model, before it is fired; a punch and a hit through `Act`.
-- Every client computes the pose and the effects itself. With `Driven` it goes where `Move` says; when the player of this
-- client is the driver (`Driver`, a user id), at once by the wishes in Helm.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Effects = require(script.Parent.Effects)
local Fight = require(script.Parent.Fight)
local Helm = require(script.Parent.Helm)
local Mech = require(script.Parent)
local Motion = require(script.Parent.Motion)
local Pilot = require(script.Parent.Pilot)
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
-- A punch is thrown at an enemy within this distance, otherwise straight on.
local NOTICES = Fight.PUNCH_REACH + 8
-- Where a hit is seen: height, and in front of the middle of the body or of the shield.
local HIT_HEIGHT, HIT_FRONT, SHIELD_FRONT = 21, 6, 12

-- Yields until every piece has arrived. Returns a function that lets go of the mech.
function Puppet.attach(model: Model): () -> ()
	local rig = Mech.rig()
	local joints: { [string]: Motor6D } = {}
	for _, piece in rig.pieces do
		if piece.parent then
			joints[piece.name] = model:WaitForChild(piece.name):WaitForChild("Joint") :: Motor6D
		end
	end
	local hips = model:WaitForChild("Hips") :: BasePart
	local center = CFrame.new(hips:GetAttribute("Center") :: Vector3)

	local effects = Effects.new(model)

	local start = model:GetAttribute("Root") :: CFrame
	local pilot = Pilot.new(start, model:GetAttribute("Open") :: number)
	local motion = Motion.new(rig, start)
	Puppet.mechs[model] = pilot

	local corrected = model:GetAttributeChangedSignal("Root"):Connect(function()
		local root, open = model:GetAttribute("Root") :: CFrame, model:GetAttribute("Open") :: number
		if Helm.model == model and model:GetAttribute("Stamp") then
			pilot:reconcile(model:GetAttribute("Stamp") :: number, root, open)
		else
			pilot:correct(root, open)
		end
	end)

	local shot: Effects.Fired?
	local charge = 0
	local announced = (model:WaitForChild("Shot") :: RemoteEvent).OnClientEvent:Connect(function(at, target, flight)
		shot = { at = at, target = target, flight = flight }
		charge = 0
		effects:charge()
	end)

	-- The time the punch started, and whether it has stepped forward.
	local punchAt: number?
	local stepped = false
	local acts = (model:WaitForChild("Act") :: RemoteEvent).OnClientEvent:Connect(function(name, ...)
		if name == "Punch" then
			punchAt, stepped = ..., false
			effects:punch()
		elseif name == "Hurt" then
			local push: Vector3, stun: number, damage: number, blocked: boolean = ...
			local way = if push.Magnitude > 0.01 then push.Unit else -pilot:root().LookVector
			local strength = if blocked then 0.4 else math.clamp(damage / Fight.PUNCH_DAMAGE, 0.5, 1.3)
			pilot:shove(push, stun)
			motion:hurt(pilot:root(), way, strength)
			if
				stun > 0
				and punchAt
				and workspace:GetServerTimeNow() - punchAt < Fight.PUNCH_HIT - Fight.PUNCH_COMMIT
			then
				punchAt = nil
			end
			local front = way * (if blocked then SHIELD_FRONT else HIT_FRONT)
			effects:hurt(pilot.position + Vector3.yAxis * HIT_HEIGHT - front, way, strength, blocked)
		end
	end)

	local function wounds()
		effects:wounds((model:GetAttribute("Health") :: number) / Fight.HEALTH)
	end
	local wounded = model:GetAttributeChangedSignal("Health"):Connect(wounds)
	wounds()

	-- The other mech that a punch would go for.
	local function foe(): Vector3?
		local best: Vector3?
		local nearest = NOTICES
		for other, theirs in Puppet.mechs do
			local offset = theirs.position - pilot.position
			if other ~= model and offset.Magnitude < nearest and offset:Dot(pilot:root().LookVector) > 0 then
				best, nearest = theirs.position, offset.Magnitude
			end
		end
		return best
	end

	local wasDown, guard = false, false
	-- The other mech that a shot on the ground at `target` would hit. Barrel and bolt go for its chest.
	local function victim(target: Vector3): Pilot.Pilot?
		for other, theirs in Puppet.mechs do
			if other ~= model and Fight.shotDamage(target, theirs.position) > 0 then
				return theirs
			end
		end
		return nil
	end
	local function chest(of: Pilot.Pilot): Vector3
		return of.position + Vector3.yAxis * Fight.CHEST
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
				shot, charge, punchAt = nil, 0, nil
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
			charge = math.clamp(1 - (shot.at - now) / Shot.CHARGE, 0, 1)
			if now >= shot.at then
				motion:kick()
				local hit = victim(shot.target)
				effects:fire(
					shot,
					if hit
						then function()
							return chest(hit)
						end
						else nil
				)
				shot = nil
				charge = 0
			end
		end

		local punch = if punchAt then math.max(now - punchAt, 0) else nil
		if punch and punch >= Fight.PUNCH_LENGTH then
			punch, punchAt = nil, nil
		elseif punch and punch >= Fight.PUNCH_STEP and not stepped then
			stepped = true
			pilot:shove(pilot:root().LookVector * Fight.PUNCH_LUNGE, 0)
		end

		local mine = Helm.model == model
		if mine then
			-- The same rule as on the server, without waiting for it.
			local energy = model:GetAttribute("Energy") :: number
			guard = Helm.guard
				and not (down or punch or shot)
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
			target = Shot.reach(pilot.position, Helm.aim)
		end
		local field = {
			center = model:GetAttribute("FieldCenter") :: Vector3,
			radius = model:GetAttribute("FieldRadius") :: number,
		}
		local driven = model:GetAttribute("Driven") == true
		local cheer = model:GetAttribute("Cheer") == true
		local goal = model:GetAttribute("Goal") :: CFrame
		local cannon = model:GetAttribute("Cannon") == true
		local pointed = if punch then foe() else target
		if cannon and pointed then
			local hit = victim(pointed)
			pointed = if hit then chest(hit) else pointed
		end
		-- After a freeze: several short steps, or the springs would jump.
		local steps = math.clamp(math.ceil(dt / LONGEST_STEP), 1, MOST_STEPS)
		local pose: Motion.Pose
		for _ = 1, steps do
			local short = math.min(dt / steps, LONGEST_STEP)
			if driven then
				pilot:drive(short, {
					move = move,
					cannon = cannon,
					target = target,
					guard = guard,
					punch = punch ~= nil,
				}, field)
			else
				pilot:step(short, goal, cannon, target)
			end
			for other, theirs in Puppet.mechs do
				if other ~= model then
					pilot:apart(theirs.position, Fight.APART)
				end
			end
			pose = motion:step(short, {
				root = pilot:root(),
				velocity = pilot:velocity(),
				turn = pilot.turn,
				open = pilot.open,
				target = pointed,
				charge = charge,
				punch = punch,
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
		hips.CFrame = pose.hips * center
		for name, transform in pose.joints do
			joints[name].Transform = transform
		end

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
		effects:update(dt, workspace:GetServerTimeNow(), charge, if shot then shot.target else nil, guard)
		local driver = model:GetAttribute("Driver") :: number?
		local rider = driver and Players:GetPlayerByUserId(driver)
		local body = rider and rider.Character and rider.Character.PrimaryPart
		if body and body.Anchored then
			body.CFrame = pilot:root() + Vector3.yAxis * NAME_HEIGHT
		end
	end)

	return function()
		for _, connection in { corrected, announced, acts, wounded, moved, drawn } do
			connection:Disconnect()
		end
		Puppet.mechs[model] = nil
		effects:destroy()
	end
end

return Puppet
