--!strict
-- Moves a mech on this client. The server only says where it goes and whether the cannon is out, in the attributes of
-- the model: `Goal` and `Root` (CFrame), `Cannon` (boolean), `Open` (seconds), `Target` (Vector3 or nothing). A shot comes
-- through the RemoteEvent `Shot` in the model, before it is fired. Every client computes the pose and the effects itself.

local RunService = game:GetService("RunService")

local Effects = require(script.Parent.Effects)
local Mech = require(script.Parent)
local Motion = require(script.Parent.Motion)
local Pilot = require(script.Parent.Pilot)
local Shot = require(script.Parent.Shot)

local Puppet = {}

local LONGEST_STEP = 1 / 30
local MOST_STEPS = 6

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

	local corrected = model:GetAttributeChangedSignal("Root"):Connect(function()
		pilot:correct(model:GetAttribute("Root") :: CFrame, model:GetAttribute("Open") :: number)
	end)

	local shot: Effects.Fired?
	local charge = 0
	local announced = (model:WaitForChild("Shot") :: RemoteEvent).OnClientEvent:Connect(function(at, target, flight)
		shot = { at = at, target = target, flight = flight }
		charge = 0
		effects:charge()
	end)

	local lastOpen, wasLocked = pilot.open, motion.locked
	local moved = RunService.PreSimulation:Connect(function(dt)
		local now = workspace:GetServerTimeNow()
		if shot then
			charge = math.clamp(1 - (shot.at - now) / Shot.CHARGE, 0, 1)
			if now >= shot.at then
				motion:kick()
				effects:fire(shot)
				shot = nil
				charge = 0
			end
		end

		local target = model:GetAttribute("Target") :: Vector3?
		local goal = model:GetAttribute("Goal") :: CFrame
		local cannon = model:GetAttribute("Cannon") == true
		-- After a freeze: several short steps, or the springs would jump.
		local steps = math.clamp(math.ceil(dt / LONGEST_STEP), 1, MOST_STEPS)
		local pose: Motion.Pose
		for _ = 1, steps do
			local short = math.min(dt / steps, LONGEST_STEP)
			pilot:step(short, goal, cannon, target)
			pose = motion:step(short, {
				root = pilot:root(),
				velocity = pilot:velocity(),
				turn = pilot.turn,
				open = pilot.open,
				target = target,
				charge = charge,
			})
			if motion.landed then
				effects:step(motion.landed, motion.weight)
			end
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
		effects:update(dt, workspace:GetServerTimeNow(), charge, if shot then shot.target else nil)
	end)

	return function()
		for _, connection in { corrected, announced, moved, drawn } do
			connection:Disconnect()
		end
		effects:destroy()
	end
end

return Puppet
