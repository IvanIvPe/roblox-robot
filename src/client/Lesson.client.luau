--!strict
-- The training on the screen of a new player: one key and a few words at a time, a dot for every step, and an arrow to the
-- enemy. The server says which step it is (the attribute `MechLesson` of the player). After the first win the same plate shows the way
-- to the first paint.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Commands = require(Shared:WaitForChild("Demo"):WaitForChild("Commands"))
local Mech = Shared:WaitForChild("Mech")
local Helm = require(Mech:WaitForChild("Helm"))
local Lessons = require(Mech:WaitForChild("Lessons"))
local Puppet = require(Mech:WaitForChild("Puppet"))
local Sounds = require(Mech:WaitForChild("Sounds"))
local Draw = require(script.Parent:WaitForChild("Choose"):WaitForChild("Draw"))
local Keys = require(script.Parent:WaitForChild("Keys"))
local Mine = require(script.Parent:WaitForChild("Mine"))

local player = Players.LocalPlayer
local GREEN, GOLD = Color3.fromRGB(90, 220, 120), Color3.fromRGB(255, 208, 70)
local HEIGHT, PAD, GAP = 64, 14, 14
-- How long "GOOD!" stays, before the next step.
local PRAISE = 0.7
-- The arrow stands this high over the enemy, and this far from the edge of the screen when the enemy is not on it.
local OVER, EDGE = 54, 90
local POP = TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local gui = Instance.new("ScreenGui")
gui.Name = "MechLesson"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 5
gui.Enabled = false

-- How far down the plate is; in the cockpit it must not lie on the desk.
local HIGH, OVER_DESK = 0.78, 0.66
local plate = Draw.frame(gui, 0, 0, 0, HEIGHT, Draw.INK)
plate.AnchorPoint = Vector2.new(0.5, 0.5)
plate.Position = UDim2.fromScale(0.5, HIGH)
plate.AutomaticSize = Enum.AutomaticSize.X
plate.BackgroundTransparency = 0.15
Draw.corner(plate, 14)
local border = Draw.border(plate, GOLD, 3)
local scale = Instance.new("UIScale")
scale.Parent = plate
local room = Instance.new("UIPadding")
room.PaddingLeft, room.PaddingRight = UDim.new(0, PAD), UDim.new(0, PAD + 6)
room.Parent = plate
local row = Instance.new("UIListLayout")
row.FillDirection = Enum.FillDirection.Horizontal
row.VerticalAlignment = Enum.VerticalAlignment.Center
row.Padding = UDim.new(0, GAP)
row.SortOrder = Enum.SortOrder.LayoutOrder
row.Parent = plate

local cap = Draw.text(plate, 24, Draw.BOLD, Draw.INK)
cap.BackgroundTransparency = 0
cap.BackgroundColor3 = Draw.SNOW
cap.LayoutOrder = 1
cap.AutomaticSize = Enum.AutomaticSize.X
cap.Size = UDim2.fromOffset(40, 40)
cap.TextXAlignment = Enum.TextXAlignment.Center
Draw.corner(cap, 8)
local capRoom = Instance.new("UIPadding")
capRoom.PaddingLeft, capRoom.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
capRoom.Parent = cap
local words = Draw.text(plate, 30, Draw.BLACK, Draw.SNOW)
words.LayoutOrder = 2
words.AutomaticSize = Enum.AutomaticSize.X
words.Size = UDim2.fromOffset(0, 40)

local dots = Draw.frame(gui, 0, 0, #Lessons.list * 18 - 8, 10)
dots.AnchorPoint = Vector2.new(0.5, 0)
local dotList: { Frame } = {}
for i in Lessons.list do
	local dot = Draw.frame(dots, (i - 1) * 18, 0, 10, 10, Draw.SNOW)
	Draw.corner(dot, 5)
	Draw.border(dot, Draw.INK, 2)
	dotList[i] = dot
end

-- Points down; turned to where the enemy is.
local arrow = Draw.text(gui, 110, Draw.BLACK, Draw.SNOW)
arrow.AnchorPoint = Vector2.one / 2
arrow.Size = UDim2.fromOffset(110, 110)
arrow.TextXAlignment = Enum.TextXAlignment.Center
arrow.Text = "▼"
arrow.Visible = false

local good, over = Sounds.around("Pick"), Sounds.around("Unlock")

-- What the plate says now: the id of a step, "color", or nil.
local shown: string?
local praiseUntil = 0

-- The first paint can be had and the player is where the key for it works.
local function wantsColor(): boolean
	local save = Mine.save
	if not save or not save.Taught or next(save.Paints) or not Mine.canUnlock() then
		return false
	end
	local mode = ReplicatedStorage:GetAttribute("MechMode") :: string?
	local place = Commands.placeOf(mode, Helm.model ~= nil, player:GetAttribute("MechPlace") ~= nil)
	-- In the cockpit it would lie on the desk; the button says it too.
	return Commands.byName.Choose.places[place] == true and not Helm.watching and not Helm.cockpit
end

local function write(key: string?, text: string)
	cap.Visible = key ~= nil
	cap.Text = string.upper(key or "")
	words.Text = text
end

local function draw(id: string)
	plate.BackgroundColor3, border.Color = Draw.INK, GOLD
	if id == "color" then
		write(Keys.of(Commands.byName.Choose, false), "GET YOUR FIRST COLOR")
	else
		local step = Lessons.list[Lessons.index[id]]
		local input = UserInputService.PreferredInput
		local key: string?
		if step.command then
			key = Keys.of(Commands.byName[step.command], true)
		elseif input == Enum.PreferredInput.KeyboardAndMouse then
			key = "W A S D"
		elseif input == Enum.PreferredInput.Gamepad then
			key = "Left stick"
		end
		write(if key and step.hold then `Hold {key}` else key, step.text)
	end
	local index = Lessons.index[id]
	dots.Visible = index ~= nil
	for i, dot in dotList do
		dot.BackgroundColor3 = if not index or i < index then GREEN elseif i == index then GOLD else Draw.EMPTY
	end
end

local function change(id: string?)
	local before = shown
	shown = id
	local from, to = if before then Lessons.index[before] else nil, if id then Lessons.index[id] else nil
	-- Not when it was skipped, or when the player only went back a step.
	local praised = from ~= nil and (to and to > from or not to and from == #Lessons.list)
	if praised and Helm.model then
		praiseUntil = os.clock() + PRAISE
		cap.Visible = false
		words.Text = if to then "GOOD!" else "WELL DONE!"
		plate.BackgroundColor3, border.Color = Color3.fromRGB(24, 90, 50), GREEN
		dotList[from :: number].BackgroundColor3 = GREEN
		Sounds.play(if to then good else over)
	else
		praiseUntil = 0
		if id then
			draw(id)
		end
	end
	scale.Scale = 0.8
	TweenService:Create(scale, POP, { Scale = 1 }):Play()
end

-- Over the enemy, or at the edge of the screen on the side where the enemy is.
local function point()
	local step = if shown and os.clock() > praiseUntil then Lessons.list[Lessons.index[shown] or 0] else nil
	local place: Vector3?
	for model, pilot in Puppet.mechs do
		if Helm.model and model ~= Helm.model and model:GetAttribute("Side") ~= Helm.model:GetAttribute("Side") then
			place = pilot.position
		end
	end
	if not step or not step.arrow or not place then
		arrow.Visible = false
		return
	end
	arrow.Visible = true
	local camera = workspace.CurrentCamera
	local size = camera.ViewportSize
	local bob = math.sin(os.clock() * 6) * 6
	local at, visible = camera:WorldToViewportPoint(place + Vector3.yAxis * OVER)
	if visible and at.X > EDGE and at.X < size.X - EDGE then
		arrow.Position = UDim2.fromOffset(at.X, math.clamp(at.Y, EDGE + 40, size.Y - EDGE) + bob)
		arrow.Rotation = 0
	else
		local right = camera.CFrame:PointToObjectSpace(place).X > 0
		arrow.Position = UDim2.fromOffset(if right then size.X - EDGE + bob else EDGE - bob, size.Y * 0.45)
		arrow.Rotation = if right then -90 else 90
	end
end

local praised = false
RunService.PreRender:Connect(function()
	local id = player:GetAttribute("MechLesson") :: string?
	if not id and wantsColor() then
		id = "color"
	end
	if id ~= shown then
		change(id)
	end
	local praises = os.clock() < praiseUntil
	if praised and not praises and shown then
		draw(shown)
		scale.Scale = 0.8
		TweenService:Create(scale, POP, { Scale = 1 }):Play()
	end
	praised = praises
	gui.Enabled = (shown ~= nil or praises) and not Helm.choosing
	if gui.Enabled then
		plate.Position = UDim2.fromScale(0.5, if Helm.cockpit and Helm.model then OVER_DESK else HIGH)
		local bottom = plate.Position.Y.Scale * gui.AbsoluteSize.Y + HEIGHT / 2 + 12
		dots.Position = UDim2.new(0.5, 0, 0, bottom)
		point()
	end
end)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
	if shown and not praised then
		draw(shown)
	end
end)
gui.Parent = player:WaitForChild("PlayerGui")
