--!strict
-- Puts the poses of Motion on a model. Motion counts in the size that the pieces are drawn in; a robot is that times its
-- `scale`, so what goes into Motion is divided by it and what comes out multiplied.

local Mech = require(script.Parent)
local Motion = require(script.Parent.Motion)
local Robots = require(script.Parent.Robots)

local Pose = {}

function Pose.scaled(frame: CFrame, by: number): CFrame
	return frame.Rotation + frame.Position * by
end

-- Yields until every piece has arrived. The function it returns moves the hips (which must be anchored) and all joints;
-- call it before the physics step (`RunService.PreSimulation`), or the joints follow a frame later.
function Pose.bind(model: Model): (pose: Motion.Pose) -> ()
	local robot = Robots.of(model)
	local size = robot.scale
	local joints: { [string]: Motor6D } = {}
	for _, piece in Mech.rig(robot.id).pieces do
		if piece.parent then
			joints[piece.name] = model:WaitForChild(piece.name):WaitForChild("Joint") :: Motor6D
		end
	end
	local hips = model:WaitForChild("Hips") :: BasePart
	local center = CFrame.new(hips:GetAttribute("Center") :: Vector3)

	return function(pose)
		hips.CFrame = Pose.scaled(pose.hips, size) * center
		for name, transform in pose.joints do
			-- Not every robot has every piece.
			local joint = joints[name]
			if joint then
				joint.Transform = Pose.scaled(transform, size)
			end
		end
	end
end

return Pose
