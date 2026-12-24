--!strict
-- The demo's buttons on the right edge, with keys and a gamepad.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Commands = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Demo"):WaitForChild("Commands"))
local remote = ReplicatedStorage:WaitForChild("MechCommand") :: RemoteEvent

local NAVY, ICE, SNOW = Color3.fromRGB(20, 28, 58), Color3.fromRGB(70, 205, 245), Color3.fromRGB(235, 245, 255)

local gui = Instance.new("ScreenGui")
gui.Name = "MechButtons"
gui.ResetOnSpawn = false

local list = Instance.new("Frame")
list.AnchorPoint = Vector2.new(1, 0.5)
list.Position = UDim2.new(1, -16, 0.42, 0)
list.Size = UDim2.fromOffset(176, 0)
list.AutomaticSize = Enum.AutomaticSize.Y
list.BackgroundTransparency = 1
list.Parent = gui
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 8)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

local context = Instance.new("InputContext")
context.Name = "MechDemo"

local buttons: { [string]: TextButton } = {}

local function bind(action: InputAction, key: Enum.KeyCode)
	local binding = Instance.new("InputBinding")
	binding.KeyCode = key
	binding.Parent = action
end

for i, command in Commands do
	local button = Instance.new("TextButton")
	button.Name = command.name
	button.LayoutOrder = i
	button.Size = UDim2.new(1, 0, 0, 48)
	button.BackgroundColor3 = NAVY
	button.BackgroundTransparency = 0.15
	button.TextColor3 = SNOW
	button.TextSize = 18
	button.FontFace = Font.fromEnum(Enum.Font.GothamBold)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = button
	local stroke = Instance.new("UIStroke")
	stroke.Color = ICE
	stroke.Thickness = 2
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = button
	button.Parent = list
	buttons[command.name] = button

	local action = Instance.new("InputAction")
	action.Name = command.name
	action.Type = Enum.InputActionType.Bool
	bind(action, command.key)
	bind(action, command.pad)
	local press = Instance.new("InputBinding")
	press.UIButton = button
	press.Parent = action
	action.Pressed:Connect(function()
		remote:FireServer(command.name)
	end)
	action.Parent = context
end

local model: Instance?

local function refresh()
	local input = UserInputService.PreferredInput
	for _, command in Commands do
		local on = command.on and model and model:GetAttribute(command.name) == true
		local text = if on then command.on :: string else command.text
		if input == Enum.PreferredInput.KeyboardAndMouse then
			text ..= `  [{UserInputService:GetStringForKeyCode(command.key)}]`
		end
		buttons[command.name].Text = text
	end
	-- Nothing to press until the mech is built.
	gui.Enabled = model ~= nil
end

local function follow(mech: Instance)
	model = mech
	mech.AttributeChanged:Connect(refresh)
	refresh()
end

UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refresh)
CollectionService:GetInstanceAddedSignal("SnowDigger"):Connect(follow)
for _, mech in CollectionService:GetTagged("SnowDigger") do
	follow(mech)
end
refresh()

context.Parent = ReplicatedStorage
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
