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
-- With touch it is smaller, and stays out of the way of the plate.
local SMALL_ARROW, SMALL_EDGE = 0.5, 60
local POP = TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local gui = Instance.new("ScreenGui")
gui.Name = "MechLesson"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 5
gui.Enabled = false

-- How far down the plate is; in the cockpit it must not lie on the desk. With touch the thumbs are down there, so it is under the
-- health bars, in pixels, and smaller; it waits until the big words of the start are gone.
local HIGH, OVER_DESK = 0.78, 0.66
local UNDER, SMALLER, WAITS = 106, 0.72, 1.3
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
local arrowScale = Instance.new("UIScale")
arrowScale.Parent = arrow

local touch = false

local function pop()
	local usual = if touch then SMALLER else 1
	scale.Scale = 0.8 * usual
	TweenService:Create(scale, POP, { Scale = usual }):Play()
end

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
	local place = Commands.placeOf(ReplicatedStorage:GetAttribute("MechPlace") :: string?, Helm.model ~= nil)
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
		if input == Enum.PreferredInput.Touch then
			key = step.thumb
		elseif step.command then
			key = Keys.of(Commands.byName[step.command], true)
		elseif input == Enum.PreferredInput.KeyboardAndMouse then
			key = "W A S D"
		elseif input == Enum.PreferredInput.Gamepad then
			key = "Left stick"
		end
		write(if key and step.hold and not touch then `Hold {key}` else key, step.text)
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
	pop()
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
	local edge, high = EDGE, EDGE + 40
	if touch then
		edge, high = SMALL_EDGE, UNDER + 70
	end
	arrowScale.Scale = if touch then SMALL_ARROW else 1
	local bob = math.sin(os.clock() * 6) * 6
	local at, visible = camera:WorldToViewportPoint(place + Vector3.yAxis * OVER)
	if visible and at.X > edge and at.X < size.X - edge then
		arrow.Position = UDim2.fromOffset(at.X, math.clamp(at.Y, high, math.max(size.Y - edge, high)) + bob)
		arrow.Rotation = 0
	else
		local right = camera.CFrame:PointToObjectSpace(place).X > 0
		arrow.Position = UDim2.fromOffset(if right then size.X - edge + bob else edge - bob, size.Y * 0.45)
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
		pop()
	end
	praised = praises
	-- The words of the start are where the plate is with touch.
	local start = (ReplicatedStorage:GetAttribute("MechStart") :: number?) or 0
	local waits = touch and Helm.model ~= nil and workspace:GetServerTimeNow() < start + WAITS
	gui.Enabled = (shown ~= nil or praises) and not Helm.choosing and not waits
	if gui.Enabled then
		if touch then
			plate.Position = UDim2.new(0.5, 0, 0, UNDER)
			dots.Position = UDim2.new(0.5, 0, 0, UNDER + HEIGHT * SMALLER / 2 + 8)
		else
			plate.Position = UDim2.fromScale(0.5, if Helm.cockpit and Helm.model then OVER_DESK else HIGH)
			local bottom = plate.Position.Y.Scale * gui.AbsoluteSize.Y + HEIGHT / 2 + 12
			dots.Position = UDim2.new(0.5, 0, 0, bottom)
		end
		point()
	end
end)
local function device()
	touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	scale.Scale = if touch then SMALLER else 1
	if shown and not praised then
		draw(shown)
	end
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(device)
device()
gui.Parent = player:WaitForChild("PlayerGui")
