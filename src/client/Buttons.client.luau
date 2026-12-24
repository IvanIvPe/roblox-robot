--!strict
-- The demo's buttons on the right edge, with keys and a gamepad.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Commands = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Demo"):WaitForChild("Commands"))
local remote = ReplicatedStorage:WaitForChild("MechCommand") :: RemoteEvent

local NAVY, ICE, SNOW = Color3.fromRGB(20, 28, 58), Color3.fromRGB(70, 205, 245), Color3.fromRGB(235, 245, 255)

local HEIGHT, GAP = 44, 6

local gui = Instance.new("ScreenGui")
gui.Name = "MechButtons"
gui.ResetOnSpawn = false

local list = Instance.new("Frame")
list.BackgroundTransparency = 1
list.Parent = gui
local grid = Instance.new("UIGridLayout")
grid.CellPadding = UDim2.fromOffset(GAP, GAP)
grid.FillDirectionMaxCells = 1
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.Parent = list

local context = Instance.new("InputContext")
context.Name = "MechDemo"

local buttons: { [string]: TextButton } = {}

local function bind(action: InputAction, key: Enum.KeyCode)
	local binding = Instance.new("InputBinding")
	binding.KeyCode = key
	binding.Parent = action
end

local function isOver(area: GuiObject, point: Vector2): boolean
	local low = area.AbsolutePosition
	local high = low + area.AbsoluteSize
	return point.X >= low.X and point.X <= high.X and point.Y >= low.Y and point.Y <= high.Y
end

-- What the player points at: with a mouse the place under it, otherwise (or when it is on our buttons) the middle of the
-- screen. Only a wish: the server decides where the cannon can shoot.
local function aimPoint(): Vector3
	local camera = workspace.CurrentCamera
	local point = camera.ViewportSize / 2
	if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
		local mouse = UserInputService:GetMouseLocation()
		if not isOver(list, mouse - GuiService:GetGuiInset()) then
			point = mouse
		end
	end
	local ray = camera:ViewportPointToRay(point.X, point.Y)
	local params = RaycastParams.new()
	local character = Players.LocalPlayer.Character
	params.FilterDescendantsInstances = if character then { character } else {}
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
	return if hit then hit.Position else ray.Origin + ray.Direction * 200
end

for i, command in Commands do
	local button = Instance.new("TextButton")
	button.Name = command.name
	button.LayoutOrder = i
	button.BackgroundColor3 = NAVY
	button.BackgroundTransparency = 0.15
	button.TextColor3 = SNOW
	button.TextSize = 17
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
		remote:FireServer(command.name, if command.name == "Fire" then aimPoint() else nil)
	end)
	action.Parent = context
end

local model: Instance?

-- One column on the right edge; with touch two columns at the top, or they would lie on the jump button of a small phone.
local function arrange(touch: boolean)
	local columns = if touch then 2 else 1
	local width = if touch then 132 else 176
	local rows = math.ceil(#Commands / columns)
	grid.FillDirectionMaxCells = columns
	grid.CellSize = UDim2.fromOffset(width, HEIGHT)
	list.Size = UDim2.fromOffset(columns * (width + GAP) - GAP, rows * (HEIGHT + GAP) - GAP)
	list.AnchorPoint = Vector2.new(1, if touch then 0 else 0.5)
	list.Position = if touch then UDim2.new(1, -16, 0, 8) else UDim2.new(1, -16, 0.42, 0)
end

local function refresh()
	local input = UserInputService.PreferredInput
	arrange(input == Enum.PreferredInput.Touch)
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
