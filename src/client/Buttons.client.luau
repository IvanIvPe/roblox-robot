--!strict
-- The buttons on the right edge, with keys and a gamepad. In the training only those that were learned already.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Commands = require(Shared:WaitForChild("Demo"):WaitForChild("Commands"))
local Helm = require(Shared:WaitForChild("Mech"):WaitForChild("Helm"))
local Keys = require(script.Parent:WaitForChild("Keys"))
local Lessons = require(Shared:WaitForChild("Mech"):WaitForChild("Lessons"))
local Letters = require(script.Parent:WaitForChild("Letters"))
local Mine = require(script.Parent:WaitForChild("Mine"))
local Robots = require(Shared:WaitForChild("Mech"):WaitForChild("Robots"))
local TAG = (require(Shared:WaitForChild("Mech")) :: any).TAG
local remote = ReplicatedStorage:WaitForChild("MechCommand") :: RemoteEvent

local NAVY, ICE, SNOW = Color3.fromRGB(20, 28, 58), Color3.fromRGB(70, 205, 245), Color3.fromRGB(235, 245, 255)

-- Around the button that the training asks for.
local GOLD, PULSE = Color3.fromRGB(255, 208, 70), 7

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

-- What the player points at. Only a wish: the server decides where the cannon can shoot.
local function aimPoint(): Vector3?
	return if Helm.model then Helm.aim else nil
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
		local aims = command.name == "Attack" or command.name == "Power"
		action.Pressed:Connect(function()
			remote:FireServer(command.name, if aims then aimPoint() else nil)
		end)
	end
	action.Parent = context
	actions[command.name] = action
end

-- The mech this player drives, or else the first one.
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

-- The power of the robot is not ready before this time.
local powerAt = 0
local wasWatching, wasInside = false, false

local function refresh()
	local mine = model ~= nil and model:GetAttribute("Driver") == Players.LocalPlayer.UserId
	local place = Commands.placeOf(ReplicatedStorage:GetAttribute("MechPlace") :: string?, mine)
	wasWatching, wasInside = Helm.watching, Helm.cockpit
	local step = Players.LocalPlayer:GetAttribute("MechLesson") :: string?
	local hides = if ReplicatedStorage:GetAttribute("MechFight") == "lesson" then step else nil
	local count = 0
	for _, command in Commands.list do
		local on = if command.name == "Watch"
			then Helm.watching
			elseif command.name == "View" then Helm.cockpit
			else model ~= nil and model:GetAttribute(command.state or command.name) == true
		local text = if on and command.on then command.on else command.text
		-- Punch and power have the names of this robot.
		if model and not on and (command.name == "Attack" or command.name == "Power") then
			local robot = Robots.of(model)
			text = if command.name == "Attack" then robot.punch.name else robot.power.name
		end
		if command.name == "Power" then
			loading = text
		elseif command.name == "Choose" then
			local doing = Players.LocalPlayer:GetAttribute("MechDoing")
			text = if doing == "lobby" then "Back to the lobby" elseif Mine.canUnlock() then "New color!" else text
		end
		if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
			text ..= `  [{Keys.of(command, mine)}]`
		end
		if command.name == "Power" then
			ready = text
		else
			buttons[command.name].Text = text
		end
		local usable = command.places[place] == true
			and (not command.needs or Players.LocalPlayer:GetAttribute(command.needs) ~= nil)
			-- The robot stays the same for a whole cup.
			and (command.name ~= "Choose" or not Players.LocalPlayer:GetAttribute("MechCup"))
			and (
				not hides
				or Lessons.shows(hides, command.name) and command.name ~= "Choose" and command.name ~= "View"
			)
		buttons[command.name].Visible = usable
		actions[command.name].Enabled = usable
		count += if usable then 1 else 0
	end
	for binding, action in inside do
		binding.Parent = if mine then action else nil
	end
	arrange(UserInputService.PreferredInput == Enum.PreferredInput.Touch, math.max(count, 1))
	powerAt = if model then (model:GetAttribute("PowerAt") :: number?) or 0 else 0
	-- Nothing to press until the mech is built, and while the player chooses a robot.
	gui.Enabled = model ~= nil and not Helm.choosing
	context.Enabled = not Helm.choosing
end

local letters = Letters.new(buttons.Power, SIZE, FONT)
local edge = buttons.Power:FindFirstChildWhichIsA("UIStroke") :: UIStroke
-- The seconds on the button, and when and how strongly the letters were kicked.
local shown, kickedAt, kick = 0, 0, 0

-- The button that the training asks for.
local asked: TextButton?
local function glow()
	local id = Players.LocalPlayer:GetAttribute("MechLesson") :: string?
	local step = if id then Lessons.list[Lessons.index[id]] else nil
	local new = if step and step.command then buttons[step.command] else nil
	if asked and asked ~= new then
		local line = asked:FindFirstChildWhichIsA("UIStroke") :: UIStroke
		line.Color, line.Thickness = ICE, 2
	end
	asked = new
	if new then
		local line = new:FindFirstChildWhichIsA("UIStroke") :: UIStroke
		line.Color, line.Thickness = GOLD, 3.5 + 1.5 * math.sin(os.clock() * PULSE)
	end
end

-- Counts down on the button of the power, with letters that shake.
local canBoost = true
local function countDown()
	local button = buttons.Power
	if Helm.choosing == gui.Enabled or Helm.watching ~= wasWatching or Helm.cockpit ~= wasInside then
		refresh()
	end
	glow()
	if canBoost ~= (Helm.boosts > 0.999) then
		canBoost = not canBoost
		buttons.Boost.TextTransparency = if canBoost then 0 else 0.55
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
		if
			mine
			or mech:GetAttribute("Side") == -1
				and not Helm.model
				and not (model and model.Parent and model:GetAttribute("Side") == -1)
		then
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
for _, name in { "MechPlace", "MechFight" } do
	ReplicatedStorage:GetAttributeChangedSignal(name):Connect(refresh)
end
Players.LocalPlayer:GetAttributeChangedSignal("MechLesson"):Connect(refresh)
Players.LocalPlayer:GetAttributeChangedSignal("MechDoing"):Connect(refresh)
Players.LocalPlayer:GetAttributeChangedSignal("MechCup"):Connect(refresh)
CollectionService:GetInstanceAddedSignal(TAG):Connect(follow)
for _, mech in CollectionService:GetTagged(TAG) do
	follow(mech)
end
refresh()
RunService.PreRender:Connect(countDown)

context.Parent = ReplicatedStorage
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
