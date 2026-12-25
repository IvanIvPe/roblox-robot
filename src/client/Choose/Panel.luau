--!strict
-- What lies over the hangar: four cards at the bottom left, one plate on the right with the chosen robot, the robot and the
-- level of the computer (or who fights now) and the big button, and an X. It only draws and says what was pressed; init.client decides what happens.
-- Everything is measured for a small phone in landscape; one number makes it larger on a big screen.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Mech = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Mech")
local Levels = require(Mech:WaitForChild("Levels"))
local Robots = require(Mech:WaitForChild("Robots"))

local Panel = {}
Panel.__index = Panel

local INK, SNOW = Color3.fromRGB(13, 17, 34), Color3.fromRGB(240, 247, 255)
local NAVY, MIST = Color3.fromRGB(20, 28, 58), Color3.fromRGB(178, 194, 220)
-- An empty cell of a bar, and the edge of a card that is not chosen.
local EMPTY = Color3.fromRGB(50, 61, 100)
local RED = Color3.fromRGB(255, 92, 78)

local BLACK = Font.fromEnum(Enum.Font.GothamBlack)
local BOLD = Font.fromEnum(Enum.Font.GothamBold)
local MEDIUM = Font.fromEnum(Enum.Font.GothamMedium)

-- The screen that everything is measured for, and how much larger or smaller it may get.
local HOLD_X, HOLD_Y = 667, 318
local SMALLEST, LARGEST = 0.55, 2.1
-- Above 1 it grows a little slower than the screen, so that a big screen shows more of the robot.
local GROWS = 0.85
local EDGE, GAP = 8, 6
local CARD_WIDTH, CARD_HEIGHT = 97, 58
local PLATE = 244
local PAD = 10
local TOUCH = 44
-- The chosen card stands this much higher.
local RISE = 6
local QUICK = TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

type Card = { button: TextButton, line: UIStroke, label: TextLabel, shade: Frame, x: number, word: string }
export type Events = {
	pick: (id: string) -> (),
	-- The next enemy, and the next level of the computer.
	enemy: () -> (),
	level: () -> (),
	fight: () -> (),
	close: () -> (),
}
export type State = "ready" | "building" | "starting"
type Data = {
	gui: ScreenGui,
	-- Under everything else: dragging it turns the robot.
	area: Frame,
	cards: { [string]: Card },
	groups: { Frame },
	scales: { UIScale },
	name: TextLabel,
	pop: UIScale,
	about: TextLabel,
	bars: { { Frame } },
	labels: { TextLabel },
	moves: { TextLabel },
	power: TextLabel,
	stripe: Frame,
	-- What the computer gets, or in its place who fights now.
	enemy: TextLabel,
	level: TextLabel,
	computer: { TextButton },
	now: TextLabel,
	fighters: TextLabel,
	-- What the big button says.
	call: string,
	fight: TextButton,
	fightText: TextLabel,
	key: TextLabel,
	hint: TextLabel,
	building: TextLabel,
	message: TextLabel,
	said: number,
	chosen: Robots.Robot,
	state: State,
}
export type Panel = typeof(setmetatable({} :: Data, Panel))

local function corner(parent: Instance, radius: number)
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, radius)
	round.Parent = parent
end

local function border(parent: Instance, color: Color3, thickness: number): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
end

local function frame(parent: Instance, x: number, y: number, w: number, h: number, color: Color3?): Frame
	local new = Instance.new("Frame")
	new.Position = UDim2.fromOffset(x, y)
	new.Size = UDim2.fromOffset(w, h)
	new.BorderSizePixel = 0
	if color then
		new.BackgroundColor3 = color
	else
		new.BackgroundTransparency = 1
	end
	new.Parent = parent
	return new
end

local function text(parent: Instance, size: number, font: Font, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.FontFace = font
	label.TextSize = size
	label.TextColor3 = color
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = ""
	if font == BLACK then
		local stroke = Instance.new("UIStroke")
		stroke.Color = INK
		stroke.Thickness = math.max(size / 11, 1.5)
		stroke.Parent = label
	end
	label.Parent = parent
	return label
end

local function put(label: GuiObject, x: number, y: number, w: number, h: number)
	label.Position = UDim2.fromOffset(x, y)
	label.Size = UDim2.fromOffset(w, h)
end

-- The same light from above as on the bars of the fight.
local function shine(parent: Instance)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(165, 165, 185))
	gradient.Parent = parent
end

-- A small sign for each robot, drawn from plain frames: snowflake, ember, two blades, block of iron.
local function mark(parent: Instance, robot: Robots.Robot, x: number, y: number, size: number)
	local holder = frame(parent, x, y, size, size)
	holder.Name = "Mark"
	local function piece(w: number, h: number, turn: number, color: Color3, dx: number?, dy: number?): Frame
		local new = frame(holder, 0, 0, 0, 0, color)
		new.AnchorPoint = Vector2.one / 2
		new.Position = UDim2.fromScale(0.5 + (dx or 0), 0.5 + (dy or 0))
		new.Size = UDim2.fromScale(w, h)
		new.Rotation = turn
		return new
	end
	local color = robot.bar
	if robot.id == "Frost" then
		for i = 0, 2 do
			piece(0.13, 1, 60 * i, color)
		end
		piece(0.34, 0.34, 45, SNOW)
	elseif robot.id == "Magma" then
		piece(0.68, 0.68, 45, color)
		piece(0.4, 0.4, 45, INK, 0, 0.06)
		piece(0.24, 0.24, 45, Color3.fromRGB(255, 226, 150), 0, 0.12)
	elseif robot.id == "Volt" then
		piece(0.17, 0.95, 28, color, -0.17)
		piece(0.17, 0.95, 28, SNOW, 0.17)
	else
		border(piece(0.72, 0.72, 0, INK), color, size * 0.13)
		piece(0.3, 0.3, 0, SNOW)
	end
end

-- Builds everything, hidden. `events` says what the player pressed.
function Panel.new(events: Events): Panel
	local gui = Instance.new("ScreenGui")
	gui.Name = "MechChoose"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.DisplayOrder = 20
	gui.Enabled = false

	-- Around the button that a gamepad is on.
	local ring = Instance.new("Frame")
	ring.BackgroundTransparency = 1
	ring.Size = UDim2.fromScale(1, 1)
	corner(ring, 9)
	border(ring, SNOW, 4)

	local groups: { Frame }, scales: { UIScale } = {}, {}
	-- Stands in a lower corner: `side` 0 is the left one, 1 the right one.
	local function group(side: number, w: number, h: number): Frame
		local new = frame(gui, 0, 0, w, h)
		new.AnchorPoint = Vector2.new(side, 1)
		new.Position = UDim2.new(side, EDGE * (1 - 2 * side), 1, -EDGE)
		local scale = Instance.new("UIScale")
		scale.Parent = new
		table.insert(groups, new)
		table.insert(scales, scale)
		return new
	end
	local function button(parent: Instance, x: number, y: number, w: number, h: number, color: Color3): TextButton
		local new = Instance.new("TextButton")
		put(new, x, y, w, h)
		new.BackgroundColor3 = color
		new.BorderSizePixel = 0
		new.Text = ""
		new.SelectionImageObject = ring
		corner(new, 8)
		new.Parent = parent
		return new
	end

	-- It ends where the plate and the cards begin, so it never lies over a button.
	local area = frame(gui, 0, 0, 0, 0)
	area.Name = "Drag"
	area.Active = true
	area.ZIndex = 0

	-- The plate on the right.
	local tall = HOLD_Y - 2 * EDGE
	local plate = group(1, PLATE, tall)
	plate.Name = "Plate"
	plate.BackgroundColor3 = INK
	plate.BackgroundTransparency = 0.18
	plate.Active = true
	corner(plate, 10)
	border(plate, INK, 3)

	local inner = PLATE - 2 * PAD
	local stripe = frame(plate, 0, 14, 4, 26, SNOW)
	stripe.Name = "Stripe"
	local name = text(plate, 20, BLACK, SNOW)
	name.Name = "RobotName"
	put(name, PAD, 6, inner - TOUCH + PAD - 2, 40)
	local pop = Instance.new("UIScale")
	pop.Parent = name
	local about = text(plate, 14, MEDIUM, MIST)
	about.Name = "About"
	about.TextWrapped = true
	about.TextYAlignment = Enum.TextYAlignment.Top
	put(about, PAD, 46, inner, 32)

	-- Three bars beside each other, five cells each.
	local bars: { { Frame } } = {}
	local column = (inner - 2 * 12) / 3
	for i, word in { "Strength", "Speed", "Armor" } do
		local x = PAD + (i - 1) * (column + 12)
		local label = text(plate, 14, BOLD, SNOW)
		label.Text = word
		put(label, x, 82, column, 16)
		local cells = {}
		local wide = (column - 4 * 2) / 5
		for k = 1, 5 do
			local cell = frame(plate, x + (k - 1) * (wide + 2), 101, wide, 9, NAVY)
			shine(cell)
			cells[k] = cell
		end
		bars[i] = cells
	end

	local labels: { TextLabel }, moves: { TextLabel } = {}, {}
	for i, word in { "PUNCH", "SHOT", "POWER" } do
		local y = 117 + (i - 1) * 17
		local label = text(plate, 14, BLACK, SNOW)
		label.Text = word
		put(label, PAD, y, 66, 16)
		labels[i] = label
		local move = text(plate, 14, BOLD, SNOW)
		put(move, PAD + 70, y, inner - 70, 16)
		moves[i] = move
	end
	local power = text(plate, 14, MEDIUM, MIST)
	power.Name = "PowerText"
	power.TextWrapped = true
	power.TextYAlignment = Enum.TextYAlignment.Top
	put(power, PAD, 169, inner, 32)

	-- The computer: a press on its robot or on its level brings the next one.
	local row = tall - PAD - 2 * TOUCH - 3
	local half = (inner - GAP) / 2
	local function pick(i: number, id: string, word: string, pressed: () -> ()): (TextButton, TextLabel)
		local new = button(plate, PAD + (i - 1) * (half + GAP), row, half, TOUCH, NAVY)
		new.Name = id
		border(new, EMPTY, 2)
		local top = text(new, 14, BOLD, MIST)
		top.Text = word
		local value = text(new, 15, BLACK, SNOW)
		value.Name = "Value"
		for k, label in { top, value } do
			label.TextXAlignment = Enum.TextXAlignment.Center
			put(label, 0, if k == 1 then 4 else 21, half, 18)
		end
		new.Activated:Connect(pressed)
		return new, value
	end
	local enemyButton, enemy = pick(1, "Enemy", "ENEMY", events.enemy)
	local levelButton, level = pick(2, "Level", "LEVEL", events.level)
	-- In the same place while players fight.
	local now = text(plate, 14, BOLD, MIST)
	now.Name = "Now"
	put(now, PAD, row + 4, inner, 16)
	local fighters = text(plate, 15, BLACK, SNOW)
	fighters.Name = "Fighters"
	put(fighters, PAD, row + 21, inner, 18)
	for _, label in { now, fighters } do
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.TextTruncate = Enum.TextTruncate.AtEnd
		label.Visible = false
	end

	local fight = button(plate, PAD, tall - PAD - TOUCH + 3, inner, TOUCH, SNOW)
	fight.Name = "Fight"
	shine(fight)
	border(fight, INK, 2)
	local fightText = text(fight, 25, BLACK, SNOW)
	fightText.TextXAlignment = Enum.TextXAlignment.Center
	fightText.Size = UDim2.fromScale(1, 1)
	local key = text(fight, 14, BOLD, INK)
	key.TextXAlignment = Enum.TextXAlignment.Right
	put(key, 0, 0, inner - 8, TOUCH)
	fight.Activated:Connect(events.fight)

	local close = button(plate, PLATE - TOUCH - 3, 3, TOUCH, TOUCH, NAVY)
	close.Name = "Close"
	border(close, INK, 2)
	for _, turn in { 45, -45 } do
		local stroke = frame(close, 0, 0, 22, 4, SNOW)
		stroke.AnchorPoint = Vector2.one / 2
		stroke.Position = UDim2.fromScale(0.5, 0.5)
		stroke.Rotation = turn
	end
	close.Activated:Connect(events.close)

	-- The cards at the bottom left, with room above for the chosen one to rise and for one line of help.
	local count = #Robots.list
	local shelf = group(0, count * CARD_WIDTH + (count - 1) * GAP, CARD_HEIGHT + RISE + 22)
	shelf.Name = "Cards"
	local cards: { [string]: Card } = {}
	for i, robot in Robots.list do
		local x = (i - 1) * (CARD_WIDTH + GAP)
		local card = button(shelf, x, RISE + 22, CARD_WIDTH, CARD_HEIGHT, INK)
		card.Name = robot.id
		card.BackgroundTransparency = 0.12
		mark(card, robot, CARD_WIDTH / 2 - 13, 7, 26)
		local label = text(card, 14, BLACK, SNOW)
		label.TextXAlignment = Enum.TextXAlignment.Center
		put(label, 0, 37, CARD_WIDTH, 16)
		-- Lies over the sign until the robot is built.
		local shade = frame(card, 0, 0, CARD_WIDTH, 36, INK)
		shade.BackgroundTransparency = 0.35
		corner(shade, 8)
		local line = border(card, NAVY, 2)
		cards[robot.id] =
			{ button = card, line = line, label = label, shade = shade, x = x, word = string.upper(robot.id) }
		label.Text = "Building..."
		card.Activated:Connect(function()
			events.pick(robot.id)
		end)
		-- On a gamepad the robot comes as soon as one moves to its card.
		card.SelectionGained:Connect(function()
			events.pick(robot.id)
		end)
	end
	local hint = text(shelf, 14, BOLD, SNOW)
	hint.Name = "Hint"
	put(hint, 2, 0, shelf.Size.X.Offset, 16)
	local outline = Instance.new("UIStroke")
	outline.Color = INK
	outline.Thickness = 1.5
	outline.Parent = hint

	-- In the middle of the free part of the screen.
	local function notice(size: number, color: Color3): TextLabel
		local label = text(gui, size, BLACK, color)
		label.AnchorPoint = Vector2.one / 2
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.TextWrapped = true
		label.Visible = false
		local scale = Instance.new("UIScale")
		scale.Parent = label
		return label
	end
	local building, message = notice(18, MIST), notice(18, RED)
	building.Name, message.Name = "Building", "Message"

	local self = setmetatable(
		{
			gui = gui,
			area = area,
			cards = cards,
			groups = groups,
			scales = scales,
			name = name,
			pop = pop,
			about = about,
			bars = bars,
			labels = labels,
			moves = moves,
			power = power,
			stripe = stripe,
			enemy = enemy,
			level = level,
			computer = { enemyButton, levelButton },
			now = now,
			fighters = fighters,
			call = "FIGHT!",
			fight = fight,
			fightText = fightText,
			key = key,
			hint = hint,
			building = building,
			message = message,
			said = 0,
			chosen = Robots.list[1],
			state = "building" :: State,
		} :: Data,
		Panel
	)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		self:arrange()
	end)
	return self
end

-- How much larger than on the small phone everything is drawn.
local function factor(size: Vector2): number
	local fits = math.min(size.X / HOLD_X, size.Y / HOLD_Y)
	return math.clamp(if fits > 1 then fits ^ GROWS else fits, SMALLEST, LARGEST)
end

function Panel.arrange(self: Panel)
	local size = self.gui.AbsoluteSize
	local scale = factor(size)
	for _, each in self.scales do
		each.Scale = scale
	end
	local width = size.X - PLATE * scale - 2 * EDGE
	local height = size.Y - (CARD_HEIGHT + RISE) * scale - EDGE
	self.area.Size = UDim2.fromOffset(width, height)
	for label, y in { [self.building] = 0.5, [self.message] = 0.8 } :: { [TextLabel]: number } do
		label.Position = UDim2.fromOffset(width / 2, height * y)
		label.Size = UDim2.fromOffset(width / scale - 12, 44)
		local own = label:FindFirstChildOfClass("UIScale")
		if own then
			own.Scale = scale
		end
	end
end

-- The middle of the part of the screen that is free for the robot, as shares of the whole screen.
function Panel.free(self: Panel, screen: Vector2): Vector2
	local size = self.gui.AbsoluteSize
	local scale = factor(size)
	local left = (screen.X - size.X) / 2
	return Vector2.new((left + (size.X - PLATE * scale - 2 * EDGE) / 2) / screen.X, 0)
end

-- Fills in everything about the chosen robot.
function Panel.choose(self: Panel, robot: Robots.Robot)
	self.chosen = robot
	local color = robot.bar
	self.name.Text = string.upper(robot.name)
	self.about.Text = robot.text
	self.power.Text = robot.power.text
	self.stripe.BackgroundColor3 = color
	for i, amount in { robot.strength, robot.speed, robot.armor } do
		for k, cell in self.bars[i] do
			cell.BackgroundColor3 = if k <= amount then color else EMPTY
		end
	end
	for i, word in { robot.punch.name, robot.shot.name, robot.power.name } do
		self.moves[i].Text = word
		self.labels[i].TextColor3 = color
	end
	for id, card in self.cards do
		local mine = id == robot.id
		local rise = if mine then 22 else 22 + RISE
		TweenService:Create(card.button, QUICK, { Position = UDim2.fromOffset(card.x, rise) }):Play()
		card.button.BackgroundColor3 = if mine then INK:Lerp(color, 0.38) else INK
		card.line.Color = if mine then color else EMPTY
		card.line.Thickness = if mine then 3 else 2
	end
	self.pop.Scale = 1.12
	TweenService:Create(self.pop, QUICK, { Scale = 1 }):Play()
	self:turn(self.state)
end

-- The robot `id` is built: its card wakes up.
function Panel.ready(self: Panel, id: string)
	local card = self.cards[id]
	card.shade.Visible = false
	card.label.Text = card.word
end

-- What the computer gets. `robot` nil is a random one.
function Panel.against(self: Panel, robot: Robots.Robot?, level: Levels.Level)
	self.enemy.Text = if robot then string.upper(robot.id) else "RANDOM"
	self.enemy.TextColor3 = if robot then robot.bar else SNOW
	self.level.Text = string.upper(level.id)
	self.level.TextColor3 = level.color
end

-- What the big button does (`call`), and who fights now; without `fighters` the player chooses what the computer gets.
function Panel.situation(self: Panel, call: string, now: string?, fighters: string?)
	self.call = call
	for _, each in self.computer do
		each.Visible = fighters == nil
	end
	self.now.Visible, self.fighters.Visible = fighters ~= nil, fighters ~= nil
	self.now.Text, self.fighters.Text = now or "", fighters or ""
	self:turn(self.state)
end

-- What the big button can do now.
function Panel.turn(self: Panel, state: State)
	self.state = state
	local on = state == "ready"
	self.fight.BackgroundColor3 = if on then self.chosen.bar else NAVY
	self.fight.AutoButtonColor = on
	self.fightText.Text = if state == "starting" then "STARTING..." elseif on then self.call else "BUILDING..."
	-- A long one would run into the key.
	self.fightText.TextSize = if on and #self.call < 8 then 25 else 18
	self.key.Visible = on
	self.building.Visible = state == "building"
	self.building.Text = `Building {self.chosen.name}...`
end

-- What to press: `key` is on the big button, `help` in the line above the cards.
function Panel.hints(self: Panel, key: string, help: string)
	self.key.Text = key
	self.hint.Text = help
end

-- A message for two seconds.
function Panel.say(self: Panel, message: string)
	self.said += 1
	local mine = self.said
	self.message.Text = message
	self.message.Visible = true
	task.delay(2, function()
		if self.said == mine then
			self.message.Visible = false
		end
	end)
end

function Panel.hush(self: Panel)
	self.said += 1
	self.message.Visible = false
end

return Panel
