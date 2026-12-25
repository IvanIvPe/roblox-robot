--!strict
-- A big fighting mech made completely by code. `Mech.build()` makes the model; every plate that will move is a
-- piece with its own Motor6D, listed by Rig.luau and drawn in Pieces/.

local Meshes = require(script.Meshes)
local Rig = require(script.Rig)
local Themes = require(script.Themes)

local Mech = {}

-- Every model with this tag comes alive on the clients.
Mech.TAG = "Mech"

-- The parts of the first mech, for the next ones.
local twins: { [string]: { Meshes.Part } } = {}

export type Built = { model: Model, pieces: number, parts: number, triangles: number }

function Mech.rig(): Rig.Rig
	local rig = Rig.new()
	require(script.Pieces.Torso)(rig)
	require(script.Pieces.Head)(rig)
	require(script.Pieces.Legs)(rig)
	require(script.Pieces.Arms)(rig)
	require(script.Pieces.DrillArm)(rig)
	require(script.Pieces.Back)(rig)
	return rig
end

-- Builds the model standing on `ground`, looking along its -Z. Yields: every mesh is made on the way. `theme` is a name in
-- Themes. Build one after the other: the second one uses meshes of the first.
function Mech.build(ground: CFrame, theme: string?): Built
	local themeName = theme or "Frost"
	local model = Instance.new("Model")
	model.Name = string.gsub(Themes[themeName].name, " ", "")
	model:SetAttribute("Theme", themeName)

	local rig = Mech.rig()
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
			local ok, parts, amount = pcall(Meshes.build, piece.shape, Themes[themeName], twins[piece.name])
			if ok then
				made[piece.name] = parts
				twins[piece.name] = twins[piece.name] or parts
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
		local world = (if piece.parent then joints[piece.parent] else ground) * piece.joint
		joints[piece.name] = world

		local parts = made[piece.name]
		local body = parts[1].part
		for i, entry in parts do
			local part = entry.part
			part.Name = if i == 1 then piece.name else `{piece.name}_{entry.kind}`
			part.CFrame = world * CFrame.new(entry.center)
			part.Anchored = i == 1 and piece.parent == nil
			if i > 1 then
				local weld = Instance.new("Weld")
				weld.Part0, weld.Part1 = body, part
				weld.C0 = CFrame.new(entry.center - parts[1].center)
				weld.Parent = part
			end
			part.Parent = model
			count += 1
		end

		if piece.parent then
			local motor = Instance.new("Motor6D")
			motor.Name = "Joint"
			motor.Part0, motor.Part1 = bodies[piece.parent], body
			motor.C0 = CFrame.new(-centers[piece.parent]) * piece.joint
			motor.C1 = CFrame.new(-parts[1].center)
			motor.Parent = body
		else
			model.PrimaryPart = body
			-- Where the middle of this part is, seen from its joint: whoever moves the mech needs it.
			body:SetAttribute("Center", parts[1].center)
		end
		bodies[piece.name], centers[piece.name] = body, parts[1].center
	end

	-- Tells the clients about a shot before it is fired; see Puppet.
	local shot = Instance.new("RemoteEvent")
	shot.Name = "Shot"
	shot.Parent = model
	-- The same for a punch, and for what a hit does to this mech.
	local act = Instance.new("RemoteEvent")
	act.Name = "Act"
	act.Parent = model

	return { model = model, pieces = #rig.pieces, parts = count, triangles = triangles }
end

return Mech
