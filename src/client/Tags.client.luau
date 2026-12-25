--!strict
-- Signs over the heads when more than two mechs fight: a green arrow and a green bar over friends, a red bar over enemies. In a duel
-- there is nothing to tell apart. Drawn flat on the screen: a BillboardGui was never drawn in our place (2026-12-25), we don't know why.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Mech = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Mech")
local Helm = require(Mech:WaitForChild("Helm"))
local Puppet = require(Mech:WaitForChild("Puppet"))
local Robots = require(Mech:WaitForChild("Robots"))

local INK = Color3.fromRGB(13, 17, 34)
local FRIEND, ENEMY = Color3.fromRGB(110, 226, 120), Color3.fromRGB(255, 92, 78)
-- Studs over the ground, for a mech of size 1.
local HEIGHT = 42
local WIDTH, HIGH, ARROW = 74, 7, 24
-- From this distance on they get smaller, down to a share.
local NEAR, SMALLEST = 90, 0.6

type Tag = { box: Frame, scale: UIScale, bar: Frame, arrow: TextLabel }
local tags: { [Model]: Tag } = {}

local gui = Instance.new("ScreenGui")
gui.Name = "MechTags"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.None
gui.DisplayOrder = -1
gui.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")

local function new(): Tag
	local box = Instance.new("Frame")
	box.Name = "Tag"
	box.AnchorPoint = Vector2.new(0.5, 1)
	box.Size = UDim2.fromOffset(WIDTH, ARROW + 4 + HIGH)
	box.BackgroundTransparency = 1
	local scale = Instance.new("UIScale")
	scale.Parent = box
	local back = Instance.new("Frame")
	back.Size = UDim2.new(1, 0, 0, HIGH)
	back.BackgroundColor3, back.BorderSizePixel = INK, 0
	local edge = Instance.new("UIStroke")
	edge.Color, edge.Thickness = INK, 2
	edge.Parent = back
	local bar = Instance.new("Frame")
	bar.Size, bar.BorderSizePixel = UDim2.fromScale(1, 1), 0
	bar.Parent = back
	back.Parent = box
	local arrow = Instance.new("TextLabel")
	arrow.BackgroundTransparency = 1
	arrow.Position, arrow.Size = UDim2.fromOffset(0, HIGH + 4), UDim2.new(1, 0, 0, ARROW)
	arrow.FontFace = Font.fromEnum(Enum.Font.GothamBlack)
	arrow.TextSize = ARROW
	arrow.Text = "\u{25BC}"
	arrow.TextColor3 = FRIEND
	local line = Instance.new("UIStroke")
	line.Color, line.Thickness = INK, 2
	line.Parent = arrow
	arrow.Parent = box
	box.Parent = gui
	return { box = box, scale = scale, bar = bar, arrow = arrow }
end

-- After the camera, or they would swim behind the mechs.
RunService:BindToRenderStep("MechTags", Enum.RenderPriority.Last.Value, function()
	local count = 0
	for _ in Puppet.mechs do
		count += 1
	end
	local own = Helm.model
	-- Whoever watches is for the players.
	local side = if own then own:GetAttribute("Side") else -1
	local camera = workspace.CurrentCamera
	gui.Enabled = count > 2 and not Helm.choosing
	for model, pilot in Puppet.mechs do
		local tag = tags[model]
		if not tag then
			tag = new()
			tags[model] = tag
		end
		local top = pilot.position + Vector3.yAxis * HEIGHT * pilot.robot.scale
		local at, visible = camera:WorldToViewportPoint(top)
		tag.box.Visible = visible and model ~= own and model:GetAttribute("Down") ~= true
		if tag.box.Visible then
			local friend = model:GetAttribute("Side") == side
			tag.box.Position = UDim2.fromOffset(at.X, at.Y)
			tag.scale.Scale = math.clamp(NEAR / at.Z, SMALLEST, 1)
			tag.arrow.Visible = friend
			tag.bar.BackgroundColor3 = if friend then FRIEND else ENEMY
			tag.bar.Size = UDim2.fromScale(Robots.left(model), 1)
		end
	end
	for model, tag in tags do
		if not Puppet.mechs[model] then
			tag.box:Destroy()
			tags[model] = nil
		end
	end
end)
