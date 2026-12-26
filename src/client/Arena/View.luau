--!strict
-- The camera of a player on foot stays inside the arena: Roblox lets it go through the wall and the covers, because their
-- looks collide with nothing and their colliders can't be seen. A driver's camera hangs above the wall and needs no help.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Plan = require(Shared:WaitForChild("Arena"):WaitForChild("Plan"))
local Mech = Shared:WaitForChild("Mech")
local Field = require(Mech:WaitForChild("Field"))
local Helm = require(Mech:WaitForChild("Helm"))

local FLAT = Vector3.new(1, 0, 1)
-- It keeps this far from what is solid, looks for it in such steps, and stays at least NEAREST from the head.
local AIR, STEP, NEAREST = 1.2, 0.5, 0.5

local View = {}

function View.start(at: CFrame)
	local floor = at.Position

	local function solid(point: Vector3, covers: { { at: Vector3, radius: number } }): boolean
		local height = point.Y - floor.Y
		local out = ((point - floor) * FLAT).Magnitude
		if out > Plan.WALL - AIR and height < math.max(Plan.free(out), Plan.free(Plan.WALL + 6)) then
			return true
		end
		if height < Plan.COVER_HEIGHT + AIR then
			for _, cover in covers do
				if ((point - cover.at) * FLAT).Magnitude < cover.radius + AIR then
					return true
				end
			end
		end
		return false
	end

	RunService:BindToRenderStep("MechArenaView", Enum.RenderPriority.Camera.Value + 1, function()
		if Helm.model or Helm.choosing then
			return
		end
		local camera = workspace.CurrentCamera
		local from = camera.Focus.Position
		local way = camera.CFrame.Position - from
		local length = way.Magnitude
		if length < NEAREST or camera.CameraType ~= Enum.CameraType.Custom then
			return
		end
		local covers = {}
		for _, model in CollectionService:GetTagged(Field.TAG) do
			if model:GetAttribute("Standing") then
				local radius = model:GetAttribute("Radius") :: number
				table.insert(covers, { at = (model :: Model):GetPivot().Position, radius = radius })
			end
		end
		for far = NEAREST, length, STEP do
			if solid(from + way * (far / length), covers) then
				camera.CFrame = camera.CFrame.Rotation + from + way * (math.max(far - STEP, NEAREST) / length)
				return
			end
		end
	end)
end

return View
