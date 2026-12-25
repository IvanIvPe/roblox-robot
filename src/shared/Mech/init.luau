--!strict
-- Big fighting mechs made completely by code. `Mech.build()` makes the model of a robot; every plate that will move is a
-- piece with its own Motor6D, listed by Rig.luau and drawn in Bodies/.

local Meshes = require(script.Meshes)
local Rig = require(script.Rig)
local Robots = require(script.Robots)

local Mech = {}

-- Every model with this tag comes alive on the clients.
Mech.TAG = "Mech"
-- In ReplicatedStorage: one finished model of every robot, named after its id. The server copies its mechs from it, a
-- client may copy it to show a robot.
Mech.FOLDER = "MechRobots"

export type Built = { model: Model, pieces: number, parts: number, triangles: number }

local rigs: { [string]: Rig.Rig } = {}

-- The pieces of a robot, before its size. Drawn once, nobody changes them.
function Mech.rig(id: string): Rig.Rig
	local rig = rigs[id]
	if not rig then
		rig = Rig.new()
		require(script.Bodies[id])(rig)
		rigs[id] = rig
	end
	return rig
end

-- Builds the robot `id` standing on `ground`, looking along its -Z, in its own size. Yields: every mesh is made on the way.
function Mech.build(ground: CFrame, id: string): Built
	local robot = Robots.byId[id]
	local size = robot.scale
	local model = Instance.new("Model")
	model.Name = string.gsub(robot.name, " ", "")
	model:SetAttribute("Robot", id)

	local rig = Mech.rig(id)
	local joints: { [string]: CFrame } = {}
	local bodies: { [string]: BasePart } = {}
	local centers: { [string]: Vector3 } = {}
	local count, triangles = 0, 0

	-- Making a mesh waits for the engine, so all pieces wait side by side.
	local made: { [string]: { Meshes.Part } } = {}
	local waiting = #rig.pieces
	local failure: string?
	for _, piece in rig.pieces do
		task.spawn(function()
			local ok, parts, amount = pcall(Meshes.build, piece.shape, robot.glow)
			if ok then
				made[piece.name] = parts
				triangles += amount
			else
				failure = `{piece.name}: {parts}`
			end
			waiting -= 1
		end)
	end
	while waiting > 0 do
		task.wait()
	end
	assert(not failure, failure)

	for _, piece in rig.pieces do
		local joint = piece.joint.Rotation + piece.joint.Position * size
		local world = (if piece.parent then joints[piece.parent] else ground) * joint
		joints[piece.name] = world

		local parts = made[piece.name]
		local body = parts[1].part
		for i, entry in parts do
			local part = entry.part
			part.Name = if i == 1 then piece.name else `{piece.name}_{entry.kind}`
			part.Size *= size
			part.CFrame = world * CFrame.new(entry.center * size)
			part.Anchored = i == 1 and piece.parent == nil
			if i > 1 then
				local weld = Instance.new("Weld")
				weld.Part0, weld.Part1 = body, part
				weld.C0 = CFrame.new((entry.center - parts[1].center) * size)
				weld.Parent = part
			end
			part.Parent = model
			count += 1
		end

		local center = parts[1].center * size
		if piece.parent then
			local motor = Instance.new("Motor6D")
			motor.Name = "Joint"
			motor.Part0, motor.Part1 = bodies[piece.parent], body
			motor.C0 = CFrame.new(-centers[piece.parent]) * joint
			motor.C1 = CFrame.new(-center)
			motor.Parent = body
		else
			model.PrimaryPart = body
			-- Where the middle of this part is, seen from its joint: whoever moves the mech needs it.
			body:SetAttribute("Center", center)
		end
		bodies[piece.name], centers[piece.name] = body, center
	end

	-- Tells the clients about a shot before it is fired; see Puppet.
	local shot = Instance.new("RemoteEvent")
	shot.Name = "Shot"
	shot.Parent = model
	-- The same for a punch and a power, and for what a hit does to this mech.
	local act = Instance.new("RemoteEvent")
	act.Name = "Act"
	act.Parent = model

	return { model = model, pieces = #rig.pieces, parts = count, triangles = triangles }
end

return Mech
