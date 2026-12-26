--!strict
-- Snow or embers in the air in front of the camera, made of the simple particles that come with Roblox.

local RunService = game:GetService("RunService")

local Mech = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Mech")
local Detail = require(Mech:WaitForChild("Detail"))
local Helm = require(Mech:WaitForChild("Helm"))

local Weather = {}

local FLAT = Vector3.new(1, 0, 1)
-- The box they come from. It never reaches the camera, so that nothing flies through a cockpit.
local WIDE, AHEAD = 130, 85

type Kind = { height: number, rate: number, set: (ParticleEmitter) -> () }
local KINDS: { [string]: Kind } = {
	snow = {
		height = 34,
		rate = 70,
		set = function(emitter)
			emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			emitter.Color = ColorSequence.new(Color3.fromRGB(226, 240, 252))
			emitter.Size = NumberSequence.new(0.55, 0.4)
			emitter.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.15, 0.25),
				NumberSequenceKeypoint.new(0.85, 0.25),
				NumberSequenceKeypoint.new(1, 1),
			})
			emitter.LightEmission, emitter.LightInfluence = 0.2, 0.4
			emitter.Lifetime = NumberRange.new(5, 7)
			emitter.Speed = NumberRange.new(7, 12)
			emitter.EmissionDirection = Enum.NormalId.Bottom
			emitter.SpreadAngle = Vector2.new(24, 24)
			emitter.Acceleration = Vector3.new(1.2, 0, 0.6)
			emitter.Rotation = NumberRange.new(0, 360)
		end,
	},
	embers = {
		height = -8,
		rate = 34,
		set = function(emitter)
			emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			emitter.Color = ColorSequence.new(Color3.fromRGB(255, 170, 70), Color3.fromRGB(230, 60, 20))
			emitter.Size = NumberSequence.new(0.5, 0.1)
			emitter.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.12, 0.2),
				NumberSequenceKeypoint.new(0.7, 0.35),
				NumberSequenceKeypoint.new(1, 1),
			})
			emitter.LightEmission, emitter.LightInfluence = 0.7, 0
			emitter.Lifetime = NumberRange.new(4, 7)
			emitter.Speed = NumberRange.new(5, 11)
			emitter.EmissionDirection = Enum.NormalId.Top
			emitter.SpreadAngle = Vector2.new(30, 30)
			emitter.Acceleration = Vector3.new(1.5, 0.8, 0)
		end,
	},
}

local box: Part?
local emitter: ParticleEmitter?
local current: Kind?

local function update()
	local kind = current
	if not box or not emitter or not kind then
		return
	end
	emitter.Enabled = not Helm.choosing and Detail.weather() > 0
	local camera = workspace.CurrentCamera
	local look = camera.CFrame.LookVector * FLAT
	local ahead = if look.Magnitude > 0.05 then look.Unit * AHEAD else Vector3.zero
	-- Turned with the camera: the near side of the box stays away from it.
	local at = camera.CFrame.Position + ahead + Vector3.yAxis * kind.height
	box.CFrame = CFrame.lookAlong(at, if look.Magnitude > 0.05 then look.Unit else Vector3.zAxis)
end

-- Another weather from now on; nil is none.
function Weather.set(name: string?)
	if not box then
		local part = Instance.new("Part")
		part.Name = "Weather"
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
		part.CastShadow = false
		part.Transparency = 1
		part.Size = Vector3.new(WIDE, 1, WIDE)
		part.Parent = workspace
		box = part
		RunService.PreRender:Connect(update)
	end
	if emitter then
		emitter:Destroy()
		emitter = nil
	end
	current = if name then KINDS[name] else nil
	if current then
		local new = Instance.new("ParticleEmitter")
		current.set(new)
		new.Rate = current.rate * Detail.weather()
		new.Parent = box
		emitter = new
	end
end

return Weather
