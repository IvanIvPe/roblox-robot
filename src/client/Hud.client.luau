--!strict
-- The health, the shield and the power of both mechs at the top of the screen while they fight, and the words of the round
-- in the middle.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Mech = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Mech")
local Fight = require(Mech:WaitForChild("Fight"))
local Helm = require(Mech:WaitForChild("Helm"))
local Robots = require(Mech:WaitForChild("Robots"))
local TAG = (require(Mech) :: any).TAG

local INK, SNOW = Color3.fromRGB(13, 17, 34), Color3.fromRGB(240, 247, 255)
local GHOST, EMPTY = Color3.fromRGB(255, 236, 190), Color3.fromRGB(255, 70, 60)
local FROST, FIRE = Color3.fromRGB(150, 230, 255), Color3.fromRGB(255, 150, 60)
local WIDTH, MIDDLE = 300, 64

local gui = Instance.new("ScreenGui")
gui.Name = "MechFightHud"
gui.ResetOnSpawn = false
gui.Enabled = false

local top = Instance.new("Frame")
top.AnchorPoint = Vector2.new(0.5, 0)
top.Position = UDim2.new(0.5, 0, 0, 6)
top.Size = UDim2.fromOffset(2 * WIDTH + MIDDLE, 84)
top.BackgroundTransparency = 1
top.Parent = gui
local scale = Instance.new("UIScale")
scale.Parent = top

local function text(parent: Instance, size: number, align: Enum.TextXAlignment): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.FontFace = Font.fromEnum(Enum.Font.GothamBlack)
	label.TextSize = size
	label.TextColor3 = SNOW
	label.TextXAlignment = align
	local stroke = Instance.new("UIStroke")
	stroke.Color = INK
	stroke.Thickness = math.max(size / 11, 2)
	stroke.Parent = label
	label.Parent = parent
	return label
end

local score = text(top, 24, Enum.TextXAlignment.Center)
score.AnchorPoint = Vector2.new(0.5, 0)
score.Position = UDim2.new(0.5, 0, 0, 20)
score.Size = UDim2.fromOffset(MIDDLE, 26)

local words = text(gui, 72, Enum.TextXAlignment.Center)
words.AnchorPoint = Vector2.one / 2
words.Position = UDim2.fromScale(0.5, 0.3)
words.Size = UDim2.new(1, 0, 0, 90)
words.TextTransparency = 1
local wordsScale = Instance.new("UIScale")
wordsScale.Parent = words
local wordsLine = words:FindFirstChildOfClass("UIStroke") :: UIStroke
wordsLine.Transparency = 1

type Side = {
	model: Instance?,
	name: TextLabel,
	bar: Frame,
	ghost: Frame,
	energy: Frame,
	-- The name of its power, bright when it is ready, over a bar that fills up; and what hits left on it.
	special: TextLabel,
	cooldown: Frame,
	state: TextLabel,
	-- What the bars show now, 0 to 1.
	health: number,
	late: number,
	wait: number,
	power: number,
}

-- `way` 1 is the left side, which empties towards the middle; -1 the right one.
local function side(way: number): Side
	local onLeft = way == 1
	local anchor = if onLeft then 0 else 1
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(anchor, 0)
	holder.Position = UDim2.fromScale(anchor, 0)
	holder.Size = UDim2.new(0, WIDTH, 1, 0)
	holder.Parent = top

	local name = text(holder, 16, if onLeft then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right)
	name.Size = UDim2.new(1, 0, 0, 20)

	local function box(y: number, height: number, inset: number): Frame
		local back = Instance.new("Frame")
		back.Position = UDim2.fromOffset(inset * anchor, y)
		back.Size = UDim2.new(1, -inset, 0, height)
		back.BackgroundColor3 = INK
		back.BackgroundTransparency = 0.25
		back.BorderSizePixel = 0
		local stroke = Instance.new("UIStroke")
		stroke.Color = INK
		stroke.Thickness = 3
		stroke.Parent = back
		back.Parent = holder
		return back
	end
	local function fill(back: Frame, color: Color3): Frame
		local bar = Instance.new("Frame")
		bar.AnchorPoint = Vector2.new(anchor, 0)
		bar.Position = UDim2.fromScale(anchor, 0)
		bar.Size = UDim2.fromScale(1, 1)
		bar.BackgroundColor3 = color
		bar.BorderSizePixel = 0
		bar.Parent = back
		return bar
	end
	local special = text(holder, 14, if onLeft then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right)
	special.Position = UDim2.fromOffset(0, 66)
	special.Size = UDim2.new(1, 0, 0, 16)
	local state = text(holder, 14, if onLeft then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left)
	state.Position = UDim2.fromOffset(0, 66)
	state.Size = UDim2.new(1, 0, 0, 16)
	local back = box(23, 18, 0)
	local ghost, bar = fill(back, GHOST), fill(back, SNOW)
	local shine = Instance.new("UIGradient")
	shine.Rotation = 90
	shine.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(165, 165, 185))
	shine.Parent = bar
	return {
		model = nil,
		name = name,
		bar = bar,
		ghost = ghost,
		energy = fill(box(46, 6, 90), SNOW),
		special = special,
		cooldown = fill(box(57, 4, 150), SNOW),
		state = state,
		health = 1,
		late = 1,
		wait = 0,
		power = 1,
	}
end
local left, right = side(1), side(-1)

local function say(message: string, color: Color3, hold: number)
	words.Text, words.TextColor3 = message, color
	words.TextTransparency, wordsLine.Transparency = 0, 0
	wordsScale.Scale = 1.7
	TweenService:Create(wordsScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
	task.delay(hold, function()
		if words.Text == message then
			local fade = TweenInfo.new(0.4)
			TweenService:Create(words, fade, { TextTransparency = 1 }):Play()
			TweenService:Create(wordsLine, fade, { Transparency = 1 }):Play()
		end
	end)
end

local function number(model: Instance, name: string): number
	return (model:GetAttribute(name) :: number?) or 0
end

local function follow(model: Instance)
	local place = if model:GetAttribute("Drivable") then left else right
	local robot = Robots.of(model)
	place.model = model
	place.name.Text = string.upper(robot.name)
	place.bar.BackgroundColor3 = robot.bar
	place.energy.BackgroundColor3 = SNOW
	place.special.Text = string.upper(robot.power.name)
	place.cooldown.BackgroundColor3 = robot.glow
	place.health, place.late, place.power = 1, 1, 1
	model:GetAttributeChangedSignal("Down"):Connect(function()
		if model:GetAttribute("Down") then
			if place.model ~= model then
				return
			end
			local winner = if place == left then right.model else left.model
			say("K.O.", EMPTY, 1.6)
			task.delay(2.2, function()
				if winner and model:GetAttribute("Down") then
					local best = Robots.of(winner)
					say(`{string.upper(best.name)} WINS`, best.bar, 2.6)
				end
			end)
		end
	end)
end

local function refresh()
	local state = ReplicatedStorage:GetAttribute("MechFight")
	gui.Enabled = (state == "on" or state == "over") and not Helm.choosing
	if state == "on" then
		say("FIGHT!", SNOW, 1)
	end
end

local function update(dt: number)
	local state = ReplicatedStorage:GetAttribute("MechFight")
	gui.Enabled = (state == "on" or state == "over") and not Helm.choosing
	if not gui.Enabled then
		return
	end
	local now = workspace:GetServerTimeNow()
	local camera = workspace.CurrentCamera
	scale.Scale = math.min(camera.ViewportSize.X * 0.5 / (2 * WIDTH + MIDDLE), 1)
	for _, place in { left, right } do
		local model = place.model
		if model then
			local health = math.clamp(number(model, "Health") / Robots.of(model).health, 0, 1)
			if health < place.health then
				place.wait = 0.45
			end
			place.health = health
			-- What was lost stays for a moment, then runs after the bar.
			place.wait -= dt
			if place.late < health then
				place.late = math.min(place.late + dt * 1.2, health)
			elseif place.wait <= 0 then
				place.late = math.max(place.late - dt * 0.5, health)
			end
			place.bar.Size = UDim2.fromScale(math.min(health, place.late), 1)
			place.ghost.Size = UDim2.fromScale(place.late, 1)
			local energy = number(model, "Energy") / Fight.ENERGY
			place.power += (energy - place.power) * (1 - math.exp(-dt * 14))
			place.energy.Size = UDim2.fromScale(place.power, 1)
			place.energy.BackgroundColor3 = if energy * Fight.ENERGY <= Fight.ENERGY_LEAST then EMPTY else SNOW

			local robot = Robots.of(model)
			local wait = math.max(number(model, "PowerAt") - now, 0)
			place.cooldown.Size = UDim2.fromScale(1 - math.min(wait / robot.power.cooldown, 1), 1)
			place.special.TextTransparency = if wait > 0 then 0.55 else 0
			place.special.TextColor3 = if wait > 0 then SNOW else robot.bar
			local message, color = "", SNOW
			if now < number(model, "FortressUntil") then
				message, color = "FORTRESS", robot.bar
			elseif now < number(model, "ChillUntil") then
				message, color = "FROZEN", FROST
			elseif model:GetAttribute("Burning") == true then
				message, color = "BURNING", FIRE
			end
			place.state.Text, place.state.TextColor3 = message, color
		end
	end
	if left.model and right.model then
		score.Text = `{number(left.model, "Wins")} : {number(right.model, "Wins")}`
	end
end

CollectionService:GetInstanceAddedSignal(TAG):Connect(follow)
for _, model in CollectionService:GetTagged(TAG) do
	follow(model)
end
ReplicatedStorage:GetAttributeChangedSignal("MechFight"):Connect(refresh)
refresh()
RunService.PreRender:Connect(update)
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
