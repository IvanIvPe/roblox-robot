--!strict
-- The big screens above the stands: both names, their health, the score, and the words of the round.

local RunService = game:GetService("RunService")

local Story = require(script.Parent:WaitForChild("Story"))

local Screens = {}

local INK, SNOW = Color3.fromRGB(10, 13, 26), Color3.fromRGB(240, 247, 255)
local RED = Color3.fromRGB(255, 70, 60)
local PIXELS = 10

type View = { words: TextLabel, score: TextLabel, names: { [number]: TextLabel }, bars: { [number]: Frame } }
local views: { View } = {}
local shown: { [number]: number } = { [-1] = 1, [1] = 1 }
-- Counts the messages: an old one doesn't take a newer one away.
local message = 0

local function label(parent: Instance, size: number, at: UDim2, space: UDim2, align: Enum.TextXAlignment): TextLabel
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.FontFace = Font.fromEnum(Enum.Font.GothamBlack)
	text.TextSize = size
	text.TextColor3 = SNOW
	text.TextXAlignment = align
	text.Position, text.Size = at, space
	text.Parent = parent
	return text
end

local function view(part: BasePart): View
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PIXELS
	gui.LightInfluence = 0
	gui.Brightness = 1.5
	gui.MaxDistance = 700
	local back = Instance.new("Frame")
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = INK
	back.BorderSizePixel = 0
	back.Parent = gui

	local center = Enum.TextXAlignment.Center
	local words = label(back, 92, UDim2.fromScale(0.04, 0.08), UDim2.fromScale(0.92, 0.36), center)
	-- "FROST BREAKER WINS" has to fit too.
	words.TextScaled = true
	local most = Instance.new("UITextSizeConstraint")
	most.MaxTextSize = 92
	most.Parent = words
	local score = label(back, 54, UDim2.fromScale(0.4, 0.55), UDim2.fromScale(0.2, 0.36), center)
	local names: { [number]: TextLabel }, bars: { [number]: Frame } = {}, {}
	for _, side in { -1, 1 } do
		local left = side == -1
		local x = if left then 0.04 else 0.6
		names[side] = label(
			back,
			32,
			UDim2.fromScale(x, 0.52),
			UDim2.fromScale(0.36, 0.14),
			if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right
		)
		names[side].TextTruncate = Enum.TextTruncate.AtEnd
		local box = Instance.new("Frame")
		box.Position, box.Size = UDim2.fromScale(x, 0.69), UDim2.fromScale(0.36, 0.15)
		box.BackgroundColor3 = Color3.fromRGB(34, 40, 62)
		box.BorderSizePixel = 0
		box.Parent = back
		-- They empty towards the middle, like the bars at the top of the player's screen.
		local bar = Instance.new("Frame")
		bar.AnchorPoint = Vector2.new(if left then 0 else 1, 0)
		bar.Position = UDim2.fromScale(if left then 0 else 1, 0)
		bar.Size = UDim2.fromScale(1, 1)
		bar.BorderSizePixel = 0
		bar.Parent = box
		bars[side] = bar
	end
	gui.Parent = part
	return { words = words, score = score, names = names, bars = bars }
end

local function say(text: string, color: Color3, lasts: number?)
	message += 1
	for _, one in views do
		one.words.Text, one.words.TextColor3 = text, color
	end
	if lasts then
		local mine = message
		task.delay(lasts, function()
			if message == mine then
				say("LIVE", SNOW)
			end
		end)
	end
end

local function score()
	local wave = Story.wave()
	local text = if wave then `WAVE {wave}` else `{Story.number(-1, "Wins")} : {Story.number(1, "Wins")}`
	for _, one in views do
		one.score.Text = text
	end
end

local function names(side: number)
	local entry = Story.sides[side]
	if entry then
		for _, one in views do
			one.names[side].Text = entry.name
			one.bars[side].BackgroundColor3 = entry.robot.bar
		end
		entry.models[#entry.models]:GetAttributeChangedSignal("Wins"):Connect(score)
		score()
	end
end

local function update(dt: number)
	for side, was in shown do
		local health = Story.left(side)
		if math.abs(health - was) > 0.002 then
			local new = was + (health - was) * (1 - math.exp(-dt * 9))
			shown[side] = if math.abs(health - new) < 0.004 then health else new
			for _, one in views do
				one.bars[side].Size = UDim2.fromScale(shown[side], 1)
			end
		end
	end
end

local function react(kind: Story.Kind, side: number)
	if kind == "join" then
		names(side)
	elseif kind == "over" then
		say("MECH ARENA", SNOW)
	elseif kind == "ready" then
		say("GET READY", SNOW)
	elseif kind == "start" then
		say("FIGHT!", SNOW, 2.5)
	elseif kind == "down" then
		local wave = Story.wave()
		say(if not wave then "K.O." elseif side == 1 then `WAVE {wave} CLEAR` else "GAME OVER", RED)
		if wave then
			return
		end
		local mine = message
		local best = Story.sides[-side]
		task.delay(2.2, function()
			if best and message == mine then
				say(`{best.name} WINS`, best.robot.bar)
			end
		end)
	end
end

-- Takes over the screens of the finished arena.
function Screens.watch(look: Instance)
	for _, part in look:GetDescendants() do
		if part:IsA("BasePart") and part.Name == "Screen" then
			table.insert(views, view(part))
		end
	end
	say(if Story.fighting() then "LIVE" else "MECH ARENA", SNOW)
	for _, side in { -1, 1 } do
		names(side)
	end
	Story.on(react)
	RunService.PreRender:Connect(update)
end

return Screens
