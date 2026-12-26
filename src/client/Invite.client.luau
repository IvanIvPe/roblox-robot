--!strict
-- Somebody challenges this player: a plate at the top with the name, the seconds left, yes and no. It is there on foot and
-- over the choice screen; in a fight nobody can be challenged. With more than one it shows whoever asked first.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Draw = require(script.Parent:WaitForChild("Choose"):WaitForChild("Draw"))
local Keys = require(script.Parent:WaitForChild("Keys"))
local People = require(script.Parent:WaitForChild("People"))
local Mech = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Mech")
local Robots = require(Mech:WaitForChild("Robots"))
local Sounds = require(Mech:WaitForChild("Sounds"))

local player = Players.LocalPlayer

local WIDTH, HEIGHT, PAD, BUTTON = 380, 132, 12, 42
local GREEN, RED, GOLD = Color3.fromRGB(64, 160, 84), Color3.fromRGB(150, 52, 52), Color3.fromRGB(255, 200, 70)
-- Before the keys of the choice screen, which takes nearly all of them.
local PRIORITY = 3500
-- As in server/Hall.
local LASTS = 15

local gui = Instance.new("ScreenGui")
gui.Name = "MechInvite"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.DisplayOrder = 40
gui.Enabled = false

local plate = Draw.frame(gui, 0, 0, WIDTH, HEIGHT, Draw.INK)
plate.AnchorPoint = Vector2.new(0.5, 0)
plate.Position = UDim2.new(0.5, 0, 0, 10)
plate.Active = true
Draw.corner(plate, 10)
local edge = Draw.border(plate, GOLD, 3)
local scale = Instance.new("UIScale")
scale.Parent = plate

local title = Draw.text(plate, 20, Draw.BLACK, Draw.SNOW)
title.TextXAlignment = Enum.TextXAlignment.Center
title.TextTruncate = Enum.TextTruncate.AtEnd
Draw.put(title, PAD, 10, WIDTH - 2 * PAD, 24)
local about = Draw.text(plate, 14, Draw.BOLD, Draw.MIST)
about.TextXAlignment = Enum.TextXAlignment.Center
Draw.put(about, PAD, 36, WIDTH - 2 * PAD, 18)
local track = Draw.frame(plate, PAD, 60, WIDTH - 2 * PAD, 6, Draw.EMPTY)
Draw.corner(track, 3)
local left = Draw.frame(track, 0, 0, 0, 6, GOLD)
Draw.corner(left, 3)

local half = (WIDTH - 3 * PAD) / 2
local function choice(i: number, color: Color3): (TextButton, TextLabel)
	local new = Draw.button(plate, PAD + (i - 1) * (half + PAD), HEIGHT - PAD - BUTTON, half, BUTTON, color)
	Draw.shine(new)
	local label = Draw.text(new, 17, Draw.BLACK, Draw.SNOW)
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.Size = UDim2.fromScale(1, 1)
	return new, label
end
local yes, yesText = choice(1, GREEN)
yes.Name = "Accept"
local no, noText = choice(2, RED)
no.Name = "Decline"

local call = Sounds.around("Unlock")
local from: Player?

local context = Instance.new("InputContext")
context.Name = "MechInviteInput"
context.Priority = PRIORITY
context.Sink = true
context.Enabled = false

local function answer(wish: string)
	local who = from
	if not who then
		return
	end
	from = nil
	gui.Enabled, context.Enabled = false, false
	People.wish(wish, who.UserId)
end

local function action(name: string, key: Enum.KeyCode, pad: Enum.KeyCode, wish: string)
	local new = Instance.new("InputAction")
	new.Name = name
	new.Type = Enum.InputActionType.Bool
	for _, code in { key, pad } do
		local binding = Instance.new("InputBinding")
		binding.KeyCode = code
		binding.Parent = new
	end
	new.Pressed:Connect(function()
		if not UserInputService:GetFocusedTextBox() then
			answer(wish)
		end
	end)
	new.Parent = context
end
action("Accept", Enum.KeyCode.Y, Enum.KeyCode.DPadUp, "accept")
action("Decline", Enum.KeyCode.N, Enum.KeyCode.DPadDown, "decline")
yes.Activated:Connect(function()
	answer("accept")
end)
no.Activated:Connect(function()
	answer("decline")
end)

local function key(code: Enum.KeyCode, pad: Enum.KeyCode): string
	local input = UserInputService.PreferredInput
	return if input == Enum.PreferredInput.KeyboardAndMouse
		then `  [{UserInputService:GetStringForKeyCode(code)}]`
		elseif input == Enum.PreferredInput.Gamepad then `  [{Keys.name(pad)}]`
		else ""
end

local function look()
	local first: Player?
	local least = math.huge
	for _, other in Players:GetPlayers() do
		local time = if other ~= player then People.asks(other, player) else nil
		if time and time < least then
			first, least = other, time
		end
	end
	if first and first ~= from then
		Sounds.play(call)
	end
	from = first
	gui.Enabled, context.Enabled = first ~= nil, first ~= nil
	if first then
		local theirs = Robots.byId[(first:GetAttribute("MechRobot") :: string?) or ""] or Robots.list[1]
		title.Text = `{string.upper(first.DisplayName)} CHALLENGES YOU!`
		about.Text = `{theirs.name}  vs  your {Robots.byId[People.mine()].name}`
		yesText.Text = "FIGHT!" .. key(Enum.KeyCode.Y, Enum.KeyCode.DPadUp)
		noText.Text = "NO" .. key(Enum.KeyCode.N, Enum.KeyCode.DPadDown)
	end
end

RunService.PreRender:Connect(function()
	if not from then
		return
	end
	local time = People.asks(from, player)
	if not time then
		look()
		return
	end
	left.Size = UDim2.new(math.clamp(time / LASTS, 0, 1), 0, 0, 6)
	edge.Color = GOLD:Lerp(Draw.SNOW, 0.35 + 0.35 * math.sin(os.clock() * 6))
	-- Large enough on a big screen, and never too wide for a small one.
	local screen = gui.AbsoluteSize
	-- Fingers need both buttons in their full size.
	local least = if UserInputService.PreferredInput == Enum.PreferredInput.Touch then 1.05 else 0.75
	scale.Scale = math.min(math.clamp(math.min(screen.Y / 600, screen.X / 560), least, 1.8), screen.X / (WIDTH + 20))
	-- On the choice screen it lies right over the two tabs.
	local chooser = gui.Parent and gui.Parent:FindFirstChild("MechChoose") :: ScreenGui?
	local tabs = if chooser and chooser.Enabled then chooser:FindFirstChild("Tabs") :: Frame? else nil
	plate.Position = if tabs and tabs.Visible
		then UDim2.fromOffset(tabs.AbsolutePosition.X - gui.AbsolutePosition.X + tabs.AbsoluteSize.X / 2, 4)
		else UDim2.new(0.5, 0, 0, 10)
end)
People.changed.Event:Connect(look)
look()

context.Parent = ReplicatedStorage
gui.Parent = player:WaitForChild("PlayerGui")
