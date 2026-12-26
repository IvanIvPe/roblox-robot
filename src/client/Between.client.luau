--!strict
-- A mech that comes between the camera and the mech of this player would hide the whole fight: it is drawn see-through until it is
-- gone. Only seen from outside; the cockpit has its own way for that (Cabin/Clear).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Mech = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Mech")
local Helm = require(Mech:WaitForChild("Helm"))
local Puppet = require(Mech:WaitForChild("Puppet"))

-- How near the middle of a mech must be to the line from the camera to the own one, in studs before its size; how much of it is gone
-- then, and how quickly (a share for each second).
local NEAR, GONE, FADES = 10, 0.86, 9
local FLAT = Vector3.new(1, 0, 1)

local shown: { [Model]: number } = {}

local function draw(model: Model, gone: number)
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			part.LocalTransparencyModifier = gone
		end
	end
end

local function between(at: Vector3, radius: number, from: Vector3, to: Vector3): boolean
	local way = (to - from) * FLAT
	local long = way.Magnitude
	if long < 1 then
		return false
	end
	local along = ((at - from) * FLAT):Dot(way / long)
	-- One that stands right behind the camera is not in the picture.
	if along < 0 or along > long then
		return false
	end
	return ((at - from) * FLAT - way / long * along).Magnitude < radius
end

RunService:BindToRenderStep("MechBetween", Enum.RenderPriority.Camera.Value + 6, function(dt)
	local own = Helm.model
	local from = workspace.CurrentCamera.CFrame.Position
	local looks = own ~= nil and not Helm.cockpit and not Helm.choosing
	for model, pilot in Puppet.mechs do
		local hides = looks
			and model ~= own
			and between(pilot.position, NEAR * pilot.robot.scale, from, Helm.root.Position)
		local wanted = if hides then GONE else 0
		local gone = shown[model] or 0
		if gone ~= wanted then
			gone += (wanted - gone) * (1 - math.exp(-FADES * dt))
			if math.abs(wanted - gone) < 0.03 then
				gone = wanted
			end
			shown[model] = gone
			draw(model, gone)
		end
	end
	for model in shown do
		if not Puppet.mechs[model] then
			shown[model] = nil
		end
	end
end)
