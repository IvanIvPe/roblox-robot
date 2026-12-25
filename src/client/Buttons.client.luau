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
local Letters = require(script.Parent:WaitForChild("Letters"))
local Mine = require(script.Parent:WaitForChild("Mine"))
local Points = require(Shared:WaitForChild("Mech"):WaitForChild("Points"))
local Robots = require(Shared:WaitForChild("Mech"):WaitForChild("Robots"))
local TAG = (require(Shared:WaitForChild("Mech")) :: any).TAG
local remote = ReplicatedStorage:WaitForChild("MechCommand") :: RemoteEvent

local NAVY, ICE, SNOW = Color3.fromRGB(20, 28, 58), Color3.fromRGB(70, 205, 245), Color3.fromRGB(235, 245, 255)

local HEIGHT, GAP = 44, 6
local SIZE, FONT = 17, Font.fromEnum(Enum.Font.GothamBold)

-- While the power loads, the letters on its button shake (owner's wish): a little all the time, KICK stronger whenever the
-- number changes, and FIRED stronger when it was just used. A kick is over after about KICK_TIME seconds.
local KICK, FIRED, KICK_TIME = 1.5, 3, 0.35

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
	params.FilterDescendantsInstances = Helm.people()
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
	return if hit then hit.Position else ray.Origin + ray.Direction * 200
end

for i, command in Commands.list do
	local button = Instance.new("TextButton")
	button.Name = command.name
	button.LayoutOrder = i
	button.BackgroundColor3 = NAVY
	button.BackgroundTransparency = 0.15
	button.TextColor3 = SNOW
	button.TextSize = SIZE
	button.FontFace = FONT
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
	elseif command.fires then
		local event = (Helm :: any)[command.fires] :: BindableEvent
		action.Pressed:Connect(function()
			event:Fire()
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

-- The mech this player drives, or else the one that players on foot give orders to.
local model: Instance?
-- What is written on the button of the power: when it is ready, and before the seconds when it is not.
local ready, loading = "", ""

-- One column on the right edge; with touch two columns at the top, or they would lie on the jump button of a small phone.
local function arrange(touch: boolean, count: number)
	local columns = if touch then 2 else 1
	local width = if touch then 132 else 190
	local rows = math.ceil(count / columns)
	grid.FillDirectionMaxCells = columns
	grid.CellSize = UDim2.fromOffset(width, HEIGHT)
	list.Size = UDim2.fromOffset(columns * (width + GAP) - GAP, rows * (HEIGHT + GAP) - GAP)
	list.AnchorPoint = Vector2.new(1, if touch then 0 else 0.5)
	list.Position = if touch then UDim2.new(1, -16, 0, 8) else UDim2.new(1, -16, 0.42, 0)
end

-- Whether the player has enough points for the next paint of the robot they fought with last.
local function newColor(): boolean
	local save = Mine.save
	local goal = if save and Robots.byId[save.Robot] then Points.goal(save, save.Robot) else nil
	return goal ~= nil and not goal.wins and goal.missing == 0
end

-- The power of the robot is not ready before this time.
local powerAt = 0
local wasWatching = false

local function refresh()
	local input = UserInputService.PreferredInput
	local mine = model ~= nil and model:GetAttribute("Driver") == Players.LocalPlayer.UserId
	local mode = ReplicatedStorage:GetAttribute("MechMode") :: string?
	local place = Commands.placeOf(mode, mine, Players.LocalPlayer:GetAttribute("MechPlace") ~= nil)
	wasWatching = Helm.watching
	local count = 0
	for _, command in Commands.list do
		local on = if command.name == "Duel"
			then mode == "duel"
			elseif command.name == "Watch" then Helm.watching
			else model ~= nil and model:GetAttribute(command.state or command.name) == true
		local text = if on and command.on then command.on else command.text
		-- Punch and power have the names of this robot.
		if model and not on and (command.name == "Attack" or command.name == "Power") then
			local robot = Robots.of(model)
			text = if command.name == "Attack" then robot.punch.name else robot.power.name
		end
		if command.name == "Power" then
			loading = text
		elseif command.name == "Choose" and newColor() then
			text = "New color!"
		end
		if input == Enum.PreferredInput.KeyboardAndMouse then
			local key = if mine and command.inside == Enum.KeyCode.MouseLeftButton
				then "Click"
				elseif mine and command.inside == Enum.KeyCode.MouseRightButton then "Right click"
				else UserInputService:GetStringForKeyCode(command.key)
			text ..= `  [{key}]`
		end
		if command.name == "Power" then
			ready = text
		else
			buttons[command.name].Text = text
		end
		local usable = command.places[place] == true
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

local letters = Letters.new(buttons.Power, SIZE, FONT)
local edge = buttons.Power:FindFirstChildWhichIsA("UIStroke") :: UIStroke
-- The seconds on the button, and when and how strongly the letters were kicked.
local shown, kickedAt, kick = 0, 0, 0

-- Counts down on the button of the power, with letters that shake.
local function countDown()
	local button = buttons.Power
	if Helm.choosing == gui.Enabled or Helm.watching ~= wasWatching then
		refresh()
	end
	if not button.Visible then
		return
	end
	local left = powerAt - workspace:GetServerTimeNow()
	local seconds = math.max(math.ceil(left), 0)
	local clock = os.clock()
	if seconds ~= shown then
		-- More seconds than before: the power was just used.
		kickedAt, kick = clock, if seconds > shown then FIRED else KICK
		shown = seconds
	end
	local rest = math.max(1 - (clock - kickedAt) / KICK_TIME, 0)
	if seconds > 0 then
		button.Text = ""
		local number = #loading + 2
		letters.write(`{loading}  {seconds}`, function(place)
			if place > number then
				return ICE, 0
			end
			return SNOW, 0.35
		end)
		letters.shake(1 + kick * rest * rest)
		edge.Color = ICE:Lerp(NAVY, 0.55)
	else
		letters.hide()
		button.Text = ready
		-- A flash when it is ready again.
		edge.Color = ICE:Lerp(Color3.new(1, 1, 1), rest)
	end
end

local function follow(mech: Instance)
	local function find()
		local mine = mech:GetAttribute("Driver") == Players.LocalPlayer.UserId
		if mine or mech:GetAttribute("Side") == -1 and not Helm.model then
			model = mech
		end
		if model == mech then
			refresh()
		end
	end
	mech.AttributeChanged:Connect(find)
	find()
end

UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refresh)
Mine.changed.Event:Connect(refresh)
ReplicatedStorage:GetAttributeChangedSignal("MechMode"):Connect(refresh)
Players.LocalPlayer:GetAttributeChangedSignal("MechPlace"):Connect(refresh)
CollectionService:GetInstanceAddedSignal(TAG):Connect(follow)
for _, mech in CollectionService:GetTagged(TAG) do
	follow(mech)
end
refresh()
RunService.PreRender:Connect(countDown)

context.Parent = ReplicatedStorage
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
