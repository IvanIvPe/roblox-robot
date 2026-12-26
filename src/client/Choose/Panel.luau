--!strict
-- What lies over the hangar: four cards at the bottom left, one plate on the right with the big button and an X, above the
-- cards the paints of the robot (Colors), and at the top whom to fight, the computer or real players, with the game (Modes) and the map
-- (Maps) below. For the computer the plate shows the robot, the enemy and the level, for players the list or the lobby (Rivals). It only draws and says what
-- was pressed; init.client decides what happens.
-- With touch the games and the maps are one large button each, and all of that moves up beside the buttons of Roblox: a finger
-- needs more room, and the robot too.
-- Everything is measured for a small phone in landscape; one number makes it larger on a big screen.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maps = require(Shared:WaitForChild("Arena"):WaitForChild("Maps"))
local Mech = Shared:WaitForChild("Mech")
local Levels = require(Mech:WaitForChild("Levels"))
local Modes = require(Mech:WaitForChild("Modes"))
local Points = require(Mech:WaitForChild("Points"))
local Robots = require(Mech:WaitForChild("Robots"))

local Colors = require(script.Parent:WaitForChild("Colors"))
local Draw = require(script.Parent:WaitForChild("Draw"))
local People = require(script.Parent.Parent:WaitForChild("People"))
local Rivals = require(script.Parent:WaitForChild("Rivals"))

local Panel = {}
Panel.__index = Panel

local INK, SNOW, NAVY, MIST, EMPTY = Draw.INK, Draw.SNOW, Draw.NAVY, Draw.MIST, Draw.EMPTY
local BLACK, BOLD, MEDIUM = Draw.BLACK, Draw.BOLD, Draw.MEDIUM
local corner, border, frame, text, put, shine, button =
	Draw.corner, Draw.border, Draw.frame, Draw.text, Draw.put, Draw.shine, Draw.button
local RED, GOLD = Color3.fromRGB(255, 92, 78), Color3.fromRGB(255, 200, 70)

-- The screen that everything is measured for, and how much larger or smaller it may get.
local HOLD_X, HOLD_Y = 667, 324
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
-- The cards with that, and with the line of help above them.
local HELP = 22
local SHELF = CARD_HEIGHT + RISE + HELP
local TAB_WIDTH, TAB_HEIGHT = 138, 30
-- The games below them, then the maps, and one line of words.
local CHIP_HEIGHT, CHIP_GAP = 24, 5
local GAMES_AT = TAB_HEIGHT + CHIP_GAP
local MAPS_AT = GAMES_AT + CHIP_HEIGHT + CHIP_GAP
local WORDS_AT = MAPS_AT + CHIP_HEIGHT + 3
-- The same with touch: narrower tabs, and one row of large buttons below them.
local FINGER_TAB, FINGER_HEIGHT = 121, 42
local PICKS_AT = FINGER_HEIGHT + 6
local FINGER_WORDS_AT = PICKS_AT + TOUCH + 3
local QUICK = TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

type Card = { button: TextButton, line: UIStroke, label: TextLabel, shade: Frame, x: number, word: string }
type Tab = { button: TextButton, line: UIStroke, label: TextLabel }
-- A button that brings the next one, with a word over it.
type Pick = { button: TextButton, value: TextLabel, word: TextLabel }
export type Events = {
	pick: (id: string) -> (),
	paint: (id: string) -> (),
	unlock: () -> (),
	-- The next enemy, and the next level of the computer.
	enemy: () -> (),
	level: () -> (),
	-- Whom to fight, which game, on which map, a press on another player, and out of the lobby.
	tab: (players: boolean) -> (),
	mode: (id: string) -> (),
	map: (id: string) -> (),
	nextMode: () -> (),
	nextMap: () -> (),
	rival: (row: People.Row) -> (),
	leave: () -> (),
	fight: () -> (),
	close: () -> (),
}
-- "waiting": pressed, and the other one in the lobby has not.
export type State = "ready" | "building" | "starting" | "waiting"
-- What the plate is about.
export type View = "computer" | "players" | "lobby"
type Data = {
	gui: ScreenGui,
	-- Under everything else: dragging it turns the robot.
	area: Frame,
	cards: { [string]: Card },
	colors: Colors.Colors,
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
	enemyWord: TextLabel,
	enemy: TextLabel,
	enemyButton: TextButton,
	level: TextLabel,
	levelButton: TextButton,
	-- Everything on the plate that is about the robot and the computer.
	details: Frame,
	computer: { TextButton },
	rivals: Rivals.Rivals,
	tabs: Frame,
	tabButtons: { [View]: Tab },
	chips: { [string]: Tab },
	places: { [string]: Tab },
	-- Instead of them with touch, and whether it is touch.
	modePick: Pick,
	mapPick: Pick,
	finger: boolean,
	-- Beside the games and the maps: the key that brings the next one.
	modeKey: TextLabel,
	mapKey: TextLabel,
	-- About the game or the map, whatever was changed last, and what that was.
	words: TextLabel,
	told: { mode: string, map: string },
	view: View,
	-- For the first visit: only the robots and the big button, and what to do in big words.
	simple: boolean,
	heading: TextLabel,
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
	local details = frame(plate, 0, 0, PLATE, tall)
	details.Name = "Details"
	local stripe = frame(details, 0, 14, 4, 26, SNOW)
	stripe.Name = "Stripe"
	local name = text(details, 20, BLACK, SNOW)
	name.Name = "RobotName"
	put(name, PAD, 6, inner - TOUCH + PAD - 2, 40)
	local pop = Instance.new("UIScale")
	pop.Parent = name
	local about = text(details, 14, MEDIUM, MIST)
	about.Name = "About"
	about.TextWrapped = true
	about.TextYAlignment = Enum.TextYAlignment.Top
	put(about, PAD, 46, inner, 32)

	-- Three bars beside each other, five cells each.
	local bars: { { Frame } } = {}
	local column = (inner - 2 * 12) / 3
	for i, word in { "Strength", "Speed", "Armor" } do
		local x = PAD + (i - 1) * (column + 12)
		local label = text(details, 14, BOLD, SNOW)
		label.Text = word
		put(label, x, 79, column, 16)
		local cells = {}
		local wide = (column - 4 * 2) / 5
		for k = 1, 5 do
			local cell = frame(details, x + (k - 1) * (wide + 2), 97, wide, 9, NAVY)
			shine(cell)
			cells[k] = cell
		end
		bars[i] = cells
	end

	local labels: { TextLabel }, moves: { TextLabel } = {}, {}
	for i, word in { "PUNCH", "SHOT", "BOOST", "POWER" } do
		local y = 111 + (i - 1) * 16
		local label = text(details, 14, BLACK, SNOW)
		label.Text = word
		put(label, PAD, y, 66, 16)
		labels[i] = label
		local move = text(details, 14, BOLD, SNOW)
		put(move, PAD + 70, y, inner - 70, 16)
		moves[i] = move
	end
	local power = text(details, 14, MEDIUM, MIST)
	power.Name = "PowerText"
	power.TextWrapped = true
	power.TextYAlignment = Enum.TextYAlignment.Top
	put(power, PAD, 175, inner, 32)

	-- The computer: a press on its robot or on its level brings the next one.
	local row = tall - PAD - 2 * TOUCH - 3
	local half = (inner - GAP) / 2
	local function pick(
		parent: Instance,
		x: number,
		y: number,
		across: number,
		id: string,
		word: string,
		pressed: () -> ()
	): Pick
		local new = button(parent, x, y, across, TOUCH, NAVY)
		new.Name = id
		border(new, EMPTY, 2)
		local top = text(new, 14, BOLD, MIST)
		top.Text = word
		local value = text(new, 15, BLACK, SNOW)
		value.Name = "Value"
		for k, label in { top, value } do
			label.TextXAlignment = Enum.TextXAlignment.Center
			put(label, 0, if k == 1 then 4 else 21, across, 18)
		end
		new.Activated:Connect(pressed)
		return { button = new, value = value, word = top }
	end
	local enemy = pick(details, PAD, row, half, "Enemy", "ENEMY", events.enemy)
	local level = pick(details, PAD + half + GAP, row, half, "Level", "LEVEL", events.level)
	local rivals = Rivals.new(plate, PAD, inner, row + TOUCH, events.rival, events.level, events.leave)

	-- Whom to fight, at the top in the middle of the free part of the screen.
	local across = 2 * TAB_WIDTH + GAP
	local tabs = frame(gui, 0, 0, across, WORDS_AT + 16)
	tabs.Name = "Tabs"
	tabs.AnchorPoint = Vector2.new(0.5, 0)
	local tabScale = Instance.new("UIScale")
	tabScale.Parent = tabs
	table.insert(scales, tabScale)
	local function tab(x: number, y: number, w: number, h: number, size: number, id: string, word: string): Tab
		local new = button(tabs, x, y, w, h, INK)
		new.Name = id
		new.BackgroundTransparency = 0.12
		local label = text(new, size, BLACK, SNOW)
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.Size = UDim2.fromScale(1, 1)
		label.Text = word
		return { button = new, line = border(new, EMPTY, 2), label = label }
	end
	local tabButtons: { [View]: Tab } = {
		computer = tab(0, 0, TAB_WIDTH, TAB_HEIGHT, 15, "VsComputer", "VS COMPUTER"),
		players = tab(TAB_WIDTH + GAP, 0, TAB_WIDTH, TAB_HEIGHT, 15, "VsPlayers", "WITH PLAYERS"),
	}
	for view, each in tabButtons do
		each.button.Activated:Connect(function()
			events.tab(view == "players")
		end)
	end
	local chips: { [string]: Tab } = {}
	local chip = (across - (#Modes.list - 1) * GAP) / #Modes.list
	for i, mode in Modes.list do
		local new = tab((i - 1) * (chip + GAP), GAMES_AT, chip, CHIP_HEIGHT, 13, mode.id, mode.name)
		new.button.Activated:Connect(function()
			events.mode(mode.id)
		end)
		chips[mode.id] = new
	end
	-- A map has the colours of its sky and its ground, the random one those of all skies.
	local places: { [string]: Tab } = {}
	local wide = (across - #Maps.list * GAP) / (#Maps.list + 1)
	for i = 0, #Maps.list do
		local map = Maps.list[i]
		local id = if map then map.id else Maps.RANDOM
		local new = tab(i * (wide + GAP), MAPS_AT, wide, CHIP_HEIGHT, 11, id, if map then map.name else "RANDOM")
		new.button.BackgroundTransparency = 0
		local paint = Instance.new("UIGradient")
		if map then
			paint.Rotation = 90
			paint.Color = ColorSequence.new(map.sky, map.ground)
		else
			local colors = {}
			for k, each in Maps.list do
				colors[k] = ColorSequenceKeypoint.new((k - 1) / (#Maps.list - 1), each.sky)
			end
			paint.Color = ColorSequence.new(colors)
		end
		paint.Parent = new.button
		new.button.Activated:Connect(function()
			events.map(id)
		end)
		places[id] = new
	end
	local modePick = pick(tabs, 0, PICKS_AT, FINGER_TAB, "NextGame", "GAME", events.nextMode)
	local mapPick = pick(tabs, FINGER_TAB + GAP, PICKS_AT, FINGER_TAB, "NextMap", "MAP", events.nextMap)
	local words = text(tabs, 14, BLACK, SNOW)
	words.Name = "Words"
	words.TextXAlignment = Enum.TextXAlignment.Center
	put(words, 0, WORDS_AT, across, 16)
	local function keyBeside(y: number): TextLabel
		local label = text(tabs, 13, BLACK, MIST)
		label.TextXAlignment = Enum.TextXAlignment.Right
		put(label, -46, y, 40, CHIP_HEIGHT)
		return label
	end
	local modeKey, mapKey = keyBeside(GAMES_AT), keyBeside(MAPS_AT)
	modeKey.Name, mapKey.Name = "ModeKey", "MapKey"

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
	local shelf = group(0, count * CARD_WIDTH + (count - 1) * GAP, SHELF)
	shelf.Name = "Cards"
	local cards: { [string]: Card } = {}
	for i, robot in Robots.list do
		local x = (i - 1) * (CARD_WIDTH + GAP)
		local card = button(shelf, x, RISE + HELP, CARD_WIDTH, CARD_HEIGHT, INK)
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
	-- Its height above the shelf comes from `arrange`.
	local wardrobe = group(0, Colors.WIDTH, Colors.HEIGHT)
	wardrobe.Name = "Colors"
	local colors = Colors.new(wardrobe, events.paint, events.unlock)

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
	local heading = notice(30, SNOW)
	heading.Name, heading.Text = "Heading", "CHOOSE YOUR ROBOT"

	local self = setmetatable(
		{
			gui = gui,
			area = area,
			cards = cards,
			colors = colors,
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
			enemyWord = enemy.word,
			enemy = enemy.value,
			enemyButton = enemy.button,
			level = level.value,
			levelButton = level.button,
			details = details,
			computer = { enemy.button, level.button },
			rivals = rivals,
			tabs = tabs,
			tabButtons = tabButtons,
			chips = chips,
			places = places,
			modePick = modePick,
			mapPick = mapPick,
			finger = false,
			modeKey = modeKey,
			mapKey = mapKey,
			words = words,
			told = { mode = "", map = "" },
			view = "computer" :: View,
			simple = false,
			heading = heading,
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
	self.colors.group.Position = UDim2.new(0, EDGE, 1, -EDGE - SHELF * scale - EDGE)
	local width = size.X - PLATE * scale - 2 * EDGE
	local height = size.Y - (CARD_HEIGHT + RISE) * scale - EDGE
	self.area.Size = UDim2.fromOffset(width, height)
	local left = if self.simple then 0 else EDGE + Colors.WIDTH * scale
	local up = EDGE
	if self.finger then
		-- Beside the buttons of Roblox if it fits there, or else below them.
		local free = GuiService.TopbarInset
		local beside = free.Min.X - self.gui.AbsolutePosition.X + 2
		if free.Height > 0 and width - beside >= self.tabs.Size.X.Offset * scale then
			left, up = math.max(left, beside), EDGE - free.Height
		end
	end
	self.tabs.Position = UDim2.fromOffset((left + width) / 2, up)
	for label, y in { [self.building] = 0.5, [self.message] = 0.8, [self.heading] = 0.1 } :: { [TextLabel]: number } do
		-- Between the paints and the plate.
		local from = if self.simple then 0 else EDGE + Colors.WIDTH * scale
		label.Position = UDim2.fromOffset((from + width) / 2, height * y)
		label.Size = UDim2.fromOffset((width - from) / scale - 12, 44)
		local own = label:FindFirstChildOfClass("UIScale")
		if own then
			own.Scale = scale
		end
	end
end

-- For fingers, or for keys and a mouse.
function Panel.fingers(self: Panel, finger: boolean)
	self.finger = finger
	local wide = if finger then FINGER_TAB else TAB_WIDTH
	local high = if finger then FINGER_HEIGHT else TAB_HEIGHT
	put(self.tabButtons.computer.button, 0, 0, wide, high)
	put(self.tabButtons.players.button, wide + GAP, 0, wide, high)
	for _, each in { self.chips, self.places } do
		for _, one in each do
			one.button.Visible = not finger
		end
	end
	for _, each in { self.modePick, self.mapPick } do
		each.button.Visible = finger
	end
	local across, down = 2 * wide + GAP, if finger then FINGER_WORDS_AT else WORDS_AT
	self.tabs.Size = UDim2.fromOffset(across, down + 16)
	put(self.words, 0, down, across, 16)
	self:arrange()
end

-- Where the robot is to be on the screen, between the paints and the plate: its middle, and how much is free to each side
-- of that. Both are shares of the width of the whole screen.
function Panel.free(self: Panel, screen: Vector2): Vector2
	local size = self.gui.AbsoluteSize
	local scale = factor(size)
	local left = (screen.X - size.X) / 2
	local from, to = if self.simple then 0 else EDGE + Colors.WIDTH * scale, size.X - PLATE * scale - 2 * EDGE
	return Vector2.new((left + (from + to) / 2) / screen.X, (to - from) / 2 / screen.X)
end

-- Fills in everything about the chosen robot, in the colours of the paint it wears.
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
	local boosts = if robot.boost.count == 1 then "1 at a time" else `{robot.boost.count} in a row`
	for i, word in { robot.punch.name, robot.shot.name, boosts, robot.power.name } do
		self.moves[i].Text = word
		self.labels[i].TextColor3 = color
	end
	for id, card in self.cards do
		local mine = id == robot.id
		local rise = if mine then HELP else HELP + RISE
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

-- The first visit: nothing that a new player doesn't need yet.
function Panel.simplify(self: Panel, simple: boolean)
	self.simple = simple
	self.heading.Visible = simple
	self.colors.group.Visible = not simple
	for _, each in self.computer do
		each.Visible = not simple
	end
	self.tabs.Visible = not simple
	self:arrange()
end

local function light(self: Panel, tab: Tab, on: boolean)
	tab.button.BackgroundColor3 = if on then INK:Lerp(self.chosen.bar, 0.45) else INK
	tab.line.Color = if on then self.chosen.bar else EMPTY
	tab.line.Thickness = if on then 3 else 2
	tab.label.TextColor3 = if on then SNOW else MIST
end

-- The game, and what the computer gets in it. `robot` nil is a random one. `key` changes the game.
function Panel.against(
	self: Panel,
	mode: Modes.Mode,
	robot: Robots.Robot?,
	level: Levels.Level,
	save: Points.Save?,
	key: string
)
	for id, chip in self.chips do
		light(self, chip, id == mode.id)
	end
	self.modePick.value.Text = mode.name
	self.modeKey.Text = key
	if self.told.mode ~= mode.id then
		self.told.mode = mode.id
		self.words.Text = mode.text
	end
	local word, value, color =
		"ENEMY", if robot then string.upper(robot.id) else "RANDOM", if robot then robot.bar else SNOW
	if mode.id == "teams" then
		word, value, color = "YOUR FRIEND", "COMPUTER", SNOW
	elseif mode.id == "waves" then
		word, value, color = "YOUR BEST", if save and save.Waves > 0 then `WAVE {save.Waves}` else "-", GOLD
	elseif mode.id == "cup" then
		word, value, color = "CUPS WON", tostring(if save then save.Cups else 0), GOLD
	end
	self.enemyWord.Text, self.enemy.Text, self.enemy.TextColor3 = word, value, color
	self.enemyButton.AutoButtonColor = mode.id == "duel"
	self.level.Text = if mode.levels then string.upper(level.id) else "RISES"
	self.level.TextColor3 = if mode.levels then level.color else SNOW
	self.levelButton.AutoButtonColor = mode.levels
end

-- The chosen map. `built` says which ones can be played on now, `key` brings the next one.
function Panel.where(self: Panel, id: string, built: (id: string) -> boolean, key: string)
	for each, place in self.places do
		local on = each == id
		-- The gradient is multiplied with this.
		place.button.BackgroundColor3 = Color3.new(1, 1, 1)
			:Lerp(INK, if on then 0 elseif built(each) then 0.36 else 0.82)
		place.line.Color = if on then SNOW else EMPTY
		place.line.Thickness = if on then 3 else 2
		place.label.TextColor3 = if on then SNOW else MIST
	end
	local map = Maps.byId[id]
	self.mapPick.value.Text = if map then map.name else "RANDOM"
	self.mapPick.value.TextColor3 = if built(id) then SNOW else MIST
	self.mapKey.Text = key
	if self.told.map ~= id then
		-- The first time the words are about the game.
		if self.told.map ~= "" then
			self.words.Text = if map then map.text else "Another map every time"
		end
		self.told.map = id
	end
end

-- What the plate is about, and what the big button says (`call`).
function Panel.turnTo(self: Panel, view: View, call: string)
	self.view, self.call = view, call
	self.details.Visible, self.rivals.frame.Visible = view == "computer", view ~= "computer"
	for each, tab in self.tabButtons do
		light(self, tab, each == view or each == "players" and view == "lobby")
	end
end

-- What the big button can do now. `thing` is what is still being built, the chosen robot or a map.
function Panel.turn(self: Panel, state: State, thing: string?)
	self.state = state
	local on = state == "ready"
	self.fight.BackgroundColor3 = if on then self.chosen.bar else NAVY
	self.fight.AutoButtonColor = on
	self.fightText.Text = if state == "starting"
		then "STARTING..."
		elseif state == "building" then "BUILDING..."
		else self.call
	-- A long one would run into the key.
	self.fightText.TextSize = if #self.fightText.Text < 8 then 25 elseif #self.fightText.Text < 11 then 18 else 15
	self.key.Visible = on
	self.building.Visible = state == "building"
	self.building.Text = `Building {thing or self.chosen.name}...`
end

-- What to press: `key` is on the big button, `help` in the line above the cards.
function Panel.hints(self: Panel, key: string, help: string)
	self.key.Text = key
	self.hint.Text = help
end

-- A message for some seconds.
function Panel.say(self: Panel, message: string)
	self.said += 1
	local mine = self.said
	self.message.Text = message
	self.message.Visible = true
	task.delay(3, function()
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
