--!strict
-- The demo's buttons on the right edge, with keys and a gamepad.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Commands = require(Shared:WaitForChild("Demo"):WaitForChild("Commands"))
local Helm = require(Shared:WaitForChild("Mech"):WaitForChild("Helm"))
local Robots = require(Shared:WaitForChild("Mech"):WaitForChild("Robots"))
local TAG = (require(Shared:WaitForChild("Mech")) :: any).TAG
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
local actions: { [string]: InputAction } = {}
-- Bindings that only the driver has, with their actions.
local inside: { [InputBinding]: InputAction } = {}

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
	if Helm.model and Helm.aim then
		return Helm.aim
	end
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
	if command.inside then
		local binding = Instance.new("InputBinding")
		binding.KeyCode = command.inside
		inside[binding] = action
	end
	if command.hold then
		-- It goes with the other things the driver holds.
		action.StateChanged:Connect(function(pressed)
			Helm.guard = pressed == true
		end)
	elseif command.chooses then
		action.Pressed:Connect(function()
			Helm.choose:Fire()
		end)
	else
		local aims = command.name == "Fire" or command.name == "Attack" or command.name == "Power"
		action.Pressed:Connect(function()
			remote:FireServer(command.name, if aims then aimPoint() else nil)
		end)
	end
	action.Parent = context
	actions[command.name] = action
end

local model: Instance?
-- What is written on the buttons.
local names: { [string]: string } = {}

-- One column on the right edge; with touch two columns at the top, or they would lie on the jump button of a small phone.
local function arrange(touch: boolean, count: number)
	local columns = if touch then 2 else 1
	local width = if touch then 132 else 176
	local rows = math.ceil(count / columns)
	grid.FillDirectionMaxCells = columns
	grid.CellSize = UDim2.fromOffset(width, HEIGHT)
	list.Size = UDim2.fromOffset(columns * (width + GAP) - GAP, rows * (HEIGHT + GAP) - GAP)
	list.AnchorPoint = Vector2.new(1, if touch then 0 else 0.5)
	list.Position = if touch then UDim2.new(1, -16, 0, 8) else UDim2.new(1, -16, 0.42, 0)
end

-- The power of the robot is not ready before this time.
local powerAt = 0

local function refresh()
	local input = UserInputService.PreferredInput
	local driver = model and model:GetAttribute("Driver")
	local mine = driver == Players.LocalPlayer.UserId
	local duel = model and model:GetAttribute("Duel") == true
	local count = 0
	for _, command in Commands do
		local on = command.on and model and model:GetAttribute(command.state or command.name) == true
		local text = if on then command.on :: string else command.text
		-- Punch and power have the names of this robot.
		if model and not on and (command.name == "Attack" or command.name == "Power") then
			local robot = Robots.of(model)
			text = if command.name == "Attack" then robot.punch.name else robot.power.name
		end
		if input == Enum.PreferredInput.KeyboardAndMouse then
			local key = if mine and command.inside == Enum.KeyCode.MouseLeftButton
				then "Click"
				elseif mine and command.inside == Enum.KeyCode.MouseRightButton then "Right click"
				else UserInputService:GetStringForKeyCode(command.key)
			text ..= `  [{key}]`
		end
		names[command.name] = text
		buttons[command.name].Text = text
		-- While somebody else drives there is nothing to press, and in a duel only its end.
		local usable = if mine
			then command.seat ~= "outside"
			else not driver and command.seat ~= "inside" and (not duel or command.name == "Duel")
		buttons[command.name].Visible = usable
		actions[command.name].Enabled = usable
		count += if usable then 1 else 0
	end
	for binding, action in inside do
		binding.Parent = if mine then action else nil
	end
	arrange(input == Enum.PreferredInput.Touch, math.max(count, 1))
	powerAt = if model then (model:GetAttribute("PowerAt") :: number?) or 0 else 0
	-- Nothing to press until the mech is built, and while the player chooses a robot.
	gui.Enabled = model ~= nil and not Helm.choosing
	context.Enabled = not Helm.choosing
end

-- Counts down on the button of the power.
local function countDown()
	local button = buttons.Power
	if Helm.choosing == gui.Enabled then
		refresh()
	end
	if not button.Visible then
		return
	end
	local left = powerAt - workspace:GetServerTimeNow()
	button.Text = if left > 0 then `{names.Power}  {math.ceil(left)}` else names.Power
	button.TextTransparency = if left > 0 then 0.5 else 0
end

local function follow(mech: Instance)
	if not mech:GetAttribute("Drivable") then
		return
	end
	model = mech
	mech.AttributeChanged:Connect(function()
		if model == mech then
			refresh()
		end
	end)
	refresh()
end

UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refresh)
CollectionService:GetInstanceAddedSignal(TAG):Connect(follow)
for _, mech in CollectionService:GetTagged(TAG) do
	follow(mech)
end
refresh()
RunService.PreRender:Connect(countDown)

context.Parent = ReplicatedStorage
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
