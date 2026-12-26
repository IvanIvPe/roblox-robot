--!strict
-- What the player can press in a fight, with keys and a gamepad. On a computer a list on the right edge; on a phone round buttons
-- under the right thumb (Round), and what is not for fighting small at the top left. In the training only those that were learned
-- already. Whoever knows the keys hides the list with one of them ("Hide"); on a phone everything stays, there is nothing else to press.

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
local Round = require(script:WaitForChild("Round"))
local TAG = (require(Shared:WaitForChild("Mech")) :: any).TAG
local remote = ReplicatedStorage:WaitForChild("MechCommand") :: RemoteEvent
local viewRemote = ReplicatedStorage:WaitForChild("MechView") :: RemoteEvent

local player = Players.LocalPlayer
local NAVY, ICE, SNOW = Color3.fromRGB(20, 28, 58), Color3.fromRGB(70, 205, 245), Color3.fromRGB(235, 245, 255)

-- Around the button that the training asks for.
local GOLD, PULSE = Color3.fromRGB(255, 208, 70), 7

local WIDTH, HEIGHT, GAP = 190, 44, 6
local SIZE, FONT = 17, Font.fromEnum(Enum.Font.GothamBold)

-- On a phone: the round ones by their middle, from the lower right corner, and how wide they are; punch and shot are where the
-- thumb rests. Measured for a small phone (the free part of its screen), on a tablet they grow, but far slower than the screen.
local ROUNDS: { [string]: { number } } = {
	Attack = { 76, 70, 88 },
	Boost = { 168, 44, 62 },
	Shield = { 159, 116, 64 },
	Power = { 96, 170, 64 },
	Cannon = { 34, 152, 54 },
}
local PHONE, GROWS, SMALLEST, LARGEST = Vector2.new(667, 317), 0.5, 0.88, 1.45
-- And the small ones at the top left.
local SMALL_WIDTH, SMALL_HEIGHT, SMALL_SIZE, SMALL_AT = 74, 40, 14, Vector2.new(8, 6)
-- Getting out has to be pressed twice there, within so many seconds: a thumb goes wrong easily, and a fight would be lost.
local SURE = 3

-- Without the list one line tells for so many seconds how it comes back, and fades at the end; again whenever the player gets into a mech.
local HINT, HINT_FADE = 5, 0.8

-- Whoever holds the button for punch and shot goes on with it, this often.
local AGAIN = 0.25

-- While the power loads, the letters on its button shake (owner's wish): a little all the time, KICK stronger whenever the
-- number changes, and FIRED stronger when it was just used. A kick is over after about KICK_TIME seconds.
local KICK, FIRED, KICK_TIME = 1.5, 3, 0.35

local gui = Instance.new("ScreenGui")
gui.Name = "MechButtons"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local list = Instance.new("Frame")
list.Name = "List"
list.BackgroundTransparency = 1
list.Parent = gui
local grid = Instance.new("UIGridLayout")
grid.CellPadding = UDim2.fromOffset(GAP, GAP)
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.Parent = list

local context = Instance.new("InputContext")
context.Name = "MechDemo"

local buttons: { [string]: TextButton } = {}
local rounds: { [string]: Round.Round } = {}
local actions: { [string]: InputAction } = {}
-- Bindings that only the driver has, with their actions.
local inside: { [InputBinding]: InputAction } = {}

local touch = false

local function bind(action: InputAction, key: Enum.KeyCode)
	local binding = Instance.new("InputBinding")
	binding.KeyCode = key
	binding.Parent = action
end

-- What the player points at. Only a wish: the server decides where the cannon can shoot.
local function aimPoint(): Vector3?
	return if Helm.model then Helm.aim else nil
end

-- When punch or shot may be sent again for whoever holds the button.
local againAt = 0
local function attack()
	againAt = os.clock() + AGAIN
	remote:FireServer("Attack", aimPoint())
end

local sureUntil = 0
local refresh: () -> ()

-- Whether the player has hidden the list, whether it was chosen here already or is still the one of the save, and until when the line is there.
local bare, decided, hintUntil = false, false, 0
local function hint()
	hintUntil = os.clock() + HINT
end

-- What a press on each of them does, and letting go.
local function press(command: Commands.Command, down: boolean)
	if command.hold then
		-- It goes with the other things the driver holds.
		Helm.guard = down
	elseif command.name == "Attack" then
		Helm.attack = down
		if down then
			attack()
		end
	elseif not down then
		return
	elseif command.name == "Hide" then
		bare, decided = not bare, true
		hint()
		viewRemote:FireServer(nil, bare)
		refresh()
	elseif command.fires then
		((Helm :: any)[command.fires] :: BindableEvent):Fire()
	elseif command.name == "Leave" and touch and os.clock() > sureUntil then
		sureUntil = os.clock() + SURE
		refresh()
		task.delay(SURE + 0.05, refresh)
	else
		sureUntil = 0
		remote:FireServer(command.name, if command.name == "Power" then aimPoint() else nil)
	end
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
	local click = Instance.new("InputBinding")
	click.UIButton = button
	click.Parent = action
	if command.inside then
		local binding = Instance.new("InputBinding")
		binding.KeyCode = command.inside
		inside[binding] = action
	end
	action.StateChanged:Connect(function(pressed)
		press(command, pressed == true)
	end)
	action.Parent = context
	actions[command.name] = action

	if ROUNDS[command.name] then
		rounds[command.name] = Round.new(gui, `{command.name}Round`, function(down)
			press(command, down)
		end, function(by)
			Helm.drag += by
		end)
	end
end

-- The mech this player drives, or else the first one.
local model: Instance?
-- What is written on the button of the power: when it is ready, and before the seconds when it is not.
local ready, loading = "", ""

local function arrange(count: number)
	list.AnchorPoint = if touch then Vector2.zero else Vector2.new(1, 0.5)
	if touch then
		grid.FillDirectionMaxCells = 0
		grid.CellSize = UDim2.fromOffset(SMALL_WIDTH, SMALL_HEIGHT)
		list.Size = UDim2.fromOffset(count * (SMALL_WIDTH + GAP), SMALL_HEIGHT)
		list.Position = UDim2.fromOffset(SMALL_AT.X, SMALL_AT.Y)
	else
		grid.FillDirectionMaxCells = 1
		grid.CellSize = UDim2.fromOffset(WIDTH, HEIGHT)
		list.Size = UDim2.fromOffset(WIDTH, count * (HEIGHT + GAP) - GAP)
		list.Position = UDim2.new(1, -16, 0.42, 0)
	end
	local free = gui.AbsoluteSize
	local fits = math.min(free.X / PHONE.X, free.Y / PHONE.Y)
	local scale = math.clamp(fits ^ GROWS, SMALLEST, LARGEST)
	for name, at in ROUNDS do
		rounds[name]:place(at[1] * scale, at[2] * scale, at[3] * scale)
	end
end

-- The power of the robot is not ready before this time.
local powerAt = 0
local wasWatching, wasInside, wasMine = false, false, false

function refresh()
	touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local mine = model ~= nil and model:GetAttribute("Driver") == player.UserId
	local place = Commands.placeOf(ReplicatedStorage:GetAttribute("MechPlace") :: string?, mine)
	wasWatching, wasInside = Helm.watching, Helm.cockpit
	local step = player:GetAttribute("MechLesson") :: string?
	local hides = if ReplicatedStorage:GetAttribute("MechFight") == "lesson" then step else nil
	if mine and not wasMine then
		hint()
	end
	wasMine = mine
	local away = bare and mine and not touch and not hides
	local hinted = os.clock() < hintUntil
	local robot = if model then Robots.of(model) else nil
	local count = 0
	for _, command in Commands.list do
		local name = command.name
		local on = if name == "Watch"
			then Helm.watching
			elseif name == "View" then Helm.cockpit
			elseif name == "Hide" then bare
			else model ~= nil and model:GetAttribute(command.state or name) == true
		local text = if on and command.on then command.on else command.text
		local short = if on and command.shortOn then command.shortOn else command.short
		-- Punch and power have the names of this robot.
		if robot and not on and (name == "Attack" or name == "Power") then
			text = if name == "Attack" then robot.punch.name else robot.power.name
		end
		if name == "Power" then
			loading = text
		elseif name == "Choose" then
			local lobby = player:GetAttribute("MechDoing") == "lobby"
			text = if lobby then "Back to the lobby" elseif Mine.canUnlock() then "New color!" else text
			short = if lobby then "Lobby" elseif Mine.canUnlock() then "Colors!" else short
		elseif name == "Leave" and os.clock() < sureUntil then
			short = "Sure?"
		end
		if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
			text ..= `  [{Keys.of(command, mine)}]`
		end
		if name == "Power" then
			ready = text
		end
		local usable = command.places[place] == true
			and (not command.needs or player:GetAttribute(command.needs) ~= nil)
			-- The robot stays the same for a whole cup.
			and (name ~= "Choose" or not player:GetAttribute("MechCup"))
			and (name ~= "Hide" or not touch)
			and (not hides or Lessons.shows(hides, name) and name ~= "Choose" and name ~= "View" and name ~= "Hide")
		actions[name].Enabled = usable

		local round = rounds[name]
		if round and touch then
			local own = if robot then robot.id else Robots.list[1].id
			local sign = name
			if name == "Power" then
				sign = `Power.{own}`
			elseif name == "Attack" then
				sign = if on then "Fire" else `Attack.{own}`
			elseif name == "Cannon" and on then
				-- What comes back with it.
				sign = `Attack.{own}`
			end
			round:write(sign, short)
		end
		if round then
			round:show(usable and touch)
		end
		local listed = usable and not (round and touch) and (not away or name == "Hide" and hinted)
		local button = buttons[name]
		button.Visible = listed
		button.TextSize = if touch then SMALL_SIZE else SIZE
		if touch then
			button.Text = short
		elseif name ~= "Power" then
			button.Text = text
		end
		count += if listed then 1 else 0
	end
	for binding, action in inside do
		binding.Parent = if mine then action else nil
	end
	arrange(math.max(count, 1))
	powerAt = if model then (model:GetAttribute("PowerAt") :: number?) or 0 else 0
	-- Nothing to press until the mech is built, and while the player chooses a robot.
	gui.Enabled = model ~= nil and not Helm.choosing
	context.Enabled = not Helm.choosing
	if not gui.Enabled then
		for _, round in rounds do
			round:release()
		end
	end
end

local letters = Letters.new(buttons.Power, SIZE, FONT)
local edge = buttons.Power:FindFirstChildWhichIsA("UIStroke") :: UIStroke
-- The seconds on the button, and when and how strongly the letters were kicked.
local shown, kickedAt, kick = 0, 0, 0

-- The edge of the button that the training asks for, and how thick it is usually.
local asked: UIStroke?
local function glow()
	local id = player:GetAttribute("MechLesson") :: string?
	local step = if id then Lessons.list[Lessons.index[id]] else nil
	local name = step and step.command
	local round = if name then rounds[name] else nil
	local new = if not name
		then nil
		elseif touch and round then round.ring
		else buttons[name]:FindFirstChildWhichIsA("UIStroke") :: UIStroke
	if asked and asked ~= new then
		asked.Color, asked.Thickness = ICE, 2
	end
	asked = new
	if new then
		new.Color, new.Thickness = GOLD, (if touch then 4.5 else 3.5) + 1.5 * math.sin(os.clock() * PULSE)
	end
end

-- The line that is left of a hidden list.
local faded = 0
local function fade()
	local button = buttons.Hide
	local left = hintUntil - os.clock()
	local gone = if bare then math.clamp(1 - left / HINT_FADE, 0, 1) else 0
	if gone == faded then
		return
	end
	faded = gone
	button.TextTransparency = gone
	button.BackgroundTransparency = 0.15 + 0.85 * gone
	local stroke = button:FindFirstChildWhichIsA("UIStroke") :: UIStroke
	stroke.Transparency = gone
	if gone == 1 then
		refresh()
	end
end

-- Counts down on the button of the power, with letters that shake.
local canBoost = true
local function countDown()
	local button = buttons.Power
	if Helm.choosing == gui.Enabled or Helm.watching ~= wasWatching or Helm.cockpit ~= wasInside then
		refresh()
	end
	if Helm.attack and not (gui.Enabled and actions.Attack.Enabled and Helm.model) then
		Helm.attack = false
	elseif Helm.attack and os.clock() >= againAt then
		attack()
	end
	fade()
	glow()
	if canBoost ~= (Helm.boosts > 0.999) then
		canBoost = not canBoost
		buttons.Boost.TextTransparency = if canBoost then 0 else 0.55
	end
	if touch then
		rounds.Boost:wake(canBoost)
		-- Full again with the first one; the dots under the crosshair show the others.
		rounds.Boost:load(if canBoost then 1 else Helm.boosts, ICE)
		local cannon = model ~= nil and model:GetAttribute("Cannon") == true
		rounds.Attack:wake(not cannon or Helm.ready)
	end
	if not actions.Power.Enabled then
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
	if touch then
		local robot = if model then Robots.of(model) else Robots.list[1]
		rounds.Power:load(1 - left / robot.power.cooldown, robot.glow)
		rounds.Power:count(if seconds > 0 then seconds else nil, 1 + kick * rest * rest)
		rounds.Power.ring.Color = if seconds > 0
			then ICE:Lerp(NAVY, 0.55)
			elseif asked == rounds.Power.ring then GOLD
			else ICE:Lerp(Color3.new(1, 1, 1), rest)
	elseif seconds > 0 then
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

-- What of a mech can be seen on the buttons; the rest changes many times a second.
local SEEN = { Driver = true, Side = true, Robot = true, Cannon = true, PowerAt = true }

local function follow(mech: Instance)
	local function find()
		local mine = mech:GetAttribute("Driver") == player.UserId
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
	mech.AttributeChanged:Connect(function(name)
		if SEEN[name] then
			find()
		end
	end)
	find()
end

UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refresh)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(refresh)
-- What was chosen the last time, as soon as the save is there.
local function remember()
	local save = Mine.save
	if save and not decided then
		decided = true
		bare = save.Bare
	end
	refresh()
end
Mine.changed.Event:Connect(remember)
for _, name in { "MechPlace", "MechFight" } do
	ReplicatedStorage:GetAttributeChangedSignal(name):Connect(refresh)
end
for _, name in { "MechLesson", "MechDoing", "MechCup" } do
	player:GetAttributeChangedSignal(name):Connect(refresh)
end
CollectionService:GetInstanceAddedSignal(TAG):Connect(follow)
for _, mech in CollectionService:GetTagged(TAG) do
	follow(mech)
end
remember()
RunService.PreRender:Connect(countDown)

context.Parent = ReplicatedStorage
gui.Parent = player:WaitForChild("PlayerGui")
