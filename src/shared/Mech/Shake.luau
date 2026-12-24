--!strict
-- Shakes the camera of this client. The shake is taken off again before the camera scripts run, or they would read it as
-- the player turning around.

local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

local Shake = {}

local MOST_ANGLE = math.rad(2.6)
local MOST_OFFSET = 0.9
local FADE = 1.35
local SPEED = 11

local power = 0
local time = 0
local running = false
local clean: CFrame?
local shaken: CFrame?

local function restore()
	local camera = workspace.CurrentCamera
	-- Only our own change: if somebody else moved the camera since, it stays.
	if camera and clean and camera.CFrame == shaken then
		camera.CFrame = clean
	end
	clean = nil
end

local function stop()
	running = false
	RunService:UnbindFromRenderStep("MechShakeOff")
	RunService:UnbindFromRenderStep("MechShakeOn")
end

local function shake(dt: number)
	power = math.max(power - FADE * dt, 0)
	if power <= 0 then
		stop()
		return
	end
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	time += dt * SPEED
	local strength = power * power
	local function wave(seed: number): number
		return math.noise(time, seed) * 2 * strength
	end
	clean = camera.CFrame
	camera.CFrame = camera.CFrame
		* CFrame.new(wave(1.3) * MOST_OFFSET, wave(5.7) * MOST_OFFSET, 0)
		* CFrame.Angles(wave(9.1) * MOST_ANGLE, wave(13.9) * MOST_ANGLE, wave(17.3) * MOST_ANGLE)
	shaken = camera.CFrame
end

-- `strength` 0 to 1 right beside it; nothing is felt from `range` studs on.
function Shake.hit(position: Vector3, strength: number, range: number)
	local camera = workspace.CurrentCamera
	if not camera or GuiService.ReducedMotionEnabled then
		return
	end
	local near = 1 - (camera.CFrame.Position - position).Magnitude / range
	if near <= 0 then
		return
	end
	power = math.min(math.max(power, strength * math.sqrt(near)) + 0.15 * strength * near, 1)
	if not running then
		running = true
		RunService:BindToRenderStep("MechShakeOff", Enum.RenderPriority.Camera.Value - 1, restore)
		RunService:BindToRenderStep("MechShakeOn", Enum.RenderPriority.Camera.Value + 1, shake)
	end
end

return Shake
