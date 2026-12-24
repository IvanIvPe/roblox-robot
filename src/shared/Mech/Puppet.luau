--!strict
-- Moves a mech on this client. The server only says where it goes and whether the cannon is out, in the attributes of
-- the model: `Goal` and `Root` (CFrame), `Cannon` (boolean), `Open` (seconds). Every client computes the pose itself.

local RunService = game:GetService("RunService")

local Mech = require(script.Parent)
local Motion = require(script.Parent.Motion)
local Pilot = require(script.Parent.Pilot)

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

	local start = model:GetAttribute("Root") :: CFrame
	local pilot = Pilot.new(start, model:GetAttribute("Open") :: number)
	local motion = Motion.new(rig, start)

	local corrected = model:GetAttributeChangedSignal("Root"):Connect(function()
		pilot:correct(model:GetAttribute("Root") :: CFrame, model:GetAttribute("Open") :: number)
	end)

	local moved = RunService.PreSimulation:Connect(function(dt)
		local goal = model:GetAttribute("Goal") :: CFrame
		local cannon = model:GetAttribute("Cannon") == true
		-- After a freeze: several short steps, or the springs would jump.
		local steps = math.clamp(math.ceil(dt / LONGEST_STEP), 1, MOST_STEPS)
		local pose: Motion.Pose
		for _ = 1, steps do
			local short = math.min(dt / steps, LONGEST_STEP)
			pilot:step(short, goal, cannon)
			pose = motion:step(short, {
				root = pilot:root(),
				velocity = pilot:velocity(),
				turn = pilot.turn,
				open = pilot.open,
			})
		end
		hips.CFrame = pose.hips * center
		for name, transform in pose.joints do
			joints[name].Transform = transform
		end
	end)

	return function()
		corrected:Disconnect()
		moved:Disconnect()
	end
end

return Puppet
