--!strict
-- The plate of the choice screen when it is about real players: the list of everybody on this server, or the lobby with its
-- two seats. It only draws and says what was pressed; init.client decides what happens.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Mech = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Mech")
local Robots = require(Mech:WaitForChild("Robots"))

local Draw = require(script.Parent:WaitForChild("Draw"))
local People = require(script.Parent.Parent:WaitForChild("People"))

local Rivals = {}
Rivals.__index = Rivals

local INK, SNOW, NAVY, MIST, EMPTY = Draw.INK, Draw.SNOW, Draw.NAVY, Draw.MIST, Draw.EMPTY
local BLACK, BOLD, MEDIUM = Draw.BLACK, Draw.BOLD, Draw.MEDIUM
local GOLD, GREEN = Color3.fromRGB(255, 200, 70), Color3.fromRGB(110, 226, 120)
-- What a press does, by colour.
local COLORS = { challenge = Color3.fromRGB(255, 122, 60), enter = GREEN, accept = GREEN, cancel = MIST, watch = MIST }

local TOP = 48
local ROW, GAP, WORD = 46, 4, 84
local SEAT, LEAVE = 66, 38

type Line = {
	button: TextButton,
	edge: UIStroke,
	name: TextLabel,
	about: TextLabel,
	word: TextButton,
	wordText: TextLabel,
}
type Seat = { box: Frame, edge: UIStroke, name: TextLabel, robot: TextLabel, state: TextLabel, won: TextLabel }
type Data = {
	frame: Frame,
	title: TextLabel,
	list: ScrollingFrame,
	empty: TextLabel,
	lines: { Line },
	rows: { People.Row },
	lobby: Frame,
	seats: { Seat },
	leaveText: TextLabel,
	wide: number,
	pressed: (row: People.Row) -> (),
}
export type Rivals = typeof(setmetatable({} :: Data, Rivals))

-- Fills `wide` times `tall` of `parent`. `pressed`: on a player; `leave`: out of the lobby.
function Rivals.new(
	parent: Instance,
	x: number,
	wide: number,
	tall: number,
	pressed: (row: People.Row) -> (),
	leave: () -> ()
): Rivals
	local holder = Draw.frame(parent, x, 0, wide, tall)
	holder.Name = "Rivals"
	holder.Visible = false
	local title = Draw.text(holder, 20, BLACK, SNOW)
	Draw.put(title, 0, 6, wide - 44, 40)

	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 4
	list.ScrollBarImageColor3 = MIST
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.CanvasSize = UDim2.new()
	-- A little wider than the rows: their edges lie outside of them.
	Draw.put(list, -4, TOP, wide + 10, tall - TOP)
	list.Parent = holder
	local empty = Draw.text(holder, 15, MEDIUM, MIST)
	empty.Name = "Empty"
	empty.TextWrapped = true
	empty.TextYAlignment = Enum.TextYAlignment.Top
	empty.Text = "Nobody else is here yet.\n\nOpen a lobby: whoever comes to this server sees it and can join you."
	Draw.put(empty, 0, TOP + 4, wide, 110)

	local lobby = Draw.frame(holder, 0, TOP, wide, tall - TOP)
	lobby.Name = "Lobby"
	local seats: { Seat } = {}
	for i = 1, 2 do
		local box = Draw.frame(lobby, 0, (i - 1) * (SEAT + 8), wide, SEAT, NAVY)
		box.Name = `Seat{i}`
		Draw.corner(box, 8)
		local name = Draw.text(box, 17, BLACK, SNOW)
		name.TextTruncate = Enum.TextTruncate.AtEnd
		Draw.put(name, 10, 6, wide - 60, 20)
		local robot = Draw.text(box, 14, BOLD, MIST)
		Draw.put(robot, 10, 26, wide - 60, 16)
		local state = Draw.text(box, 14, BOLD, MIST)
		Draw.put(state, 10, 44, wide - 20, 16)
		local won = Draw.text(box, 30, BLACK, SNOW)
		won.TextXAlignment = Enum.TextXAlignment.Right
		Draw.put(won, wide - 58, 4, 46, 38)
		seats[i] =
			{ box = box, edge = Draw.border(box, EMPTY, 2), name = name, robot = robot, state = state, won = won }
	end
	local out = Draw.button(lobby, 0, 2 * (SEAT + 8), wide, LEAVE, INK)
	out.Name = "LeaveLobby"
	Draw.border(out, EMPTY, 2)
	local leaveText = Draw.text(out, 15, BOLD, SNOW)
	leaveText.TextXAlignment = Enum.TextXAlignment.Center
	leaveText.Size = UDim2.fromScale(1, 1)
	out.Activated:Connect(leave)

	return setmetatable(
		{
			frame = holder,
			title = title,
			list = list,
			empty = empty,
			lines = {},
			rows = {},
			lobby = lobby,
			seats = seats,
			leaveText = leaveText,
			wide = wide,
			pressed = pressed,
		} :: Data,
		Rivals
	)
end

local function newLine(self: Rivals, i: number): Line
	local button = Draw.button(self.list, 4, 2 + (i - 1) * (ROW + GAP), self.wide - 2, ROW, NAVY)
	local name = Draw.text(button, 15, BOLD, SNOW)
	name.TextTruncate = Enum.TextTruncate.AtEnd
	local room = self.wide - WORD - 20
	Draw.put(name, 8, 5, room, 18)
	local about = Draw.text(button, 13, MEDIUM, MIST)
	about.TextTruncate = Enum.TextTruncate.AtEnd
	Draw.put(about, 8, 24, room, 16)
	local word = Draw.button(button, self.wide - WORD - 7, 6, WORD, ROW - 12, INK)
	word.Name = "Word"
	-- The whole row is one button for a gamepad.
	word.Selectable = false
	local wordText = Draw.text(word, 12, BLACK, SNOW)
	wordText.TextXAlignment = Enum.TextXAlignment.Center
	wordText.Size = UDim2.fromScale(1, 1)
	local function press()
		local row = self.rows[i]
		if row then
			self.pressed(row)
		end
	end
	button.Activated:Connect(press)
	word.Activated:Connect(press)
	return {
		button = button,
		edge = Draw.border(button, EMPTY, 2),
		name = name,
		about = about,
		word = word,
		wordText = wordText,
	}
end

-- The list. `picked` is the player that the keys are on, `key` the key that presses that row.
function Rivals.show(self: Rivals, rows: { People.Row }, picked: Player?, key: string)
	self.rows = rows
	self.lobby.Visible, self.list.Visible = false, true
	self.empty.Visible = #rows == 0
	self.title.Text = "WHO TO FIGHT?"
	for i, row in rows do
		local line = self.lines[i] or newLine(self, i)
		self.lines[i] = line
		local on = row.player == picked
		local color = COLORS[row.wish or ""] or EMPTY
		line.button.Name = row.player.Name
		line.button.Visible = true
		line.name.Text, line.about.Text = row.name, row.text
		line.word.Visible = row.wish ~= nil
		line.word.BackgroundColor3 = INK:Lerp(color, 0.35)
		line.wordText.Text = if on and key ~= "" then `{row.word} {key}` else row.word
		line.wordText.TextSize = if #line.wordText.Text > 10 then 10 else 12
		line.edge.Color = if on then SNOW else EMPTY
	end
	for i = #rows + 1, #self.lines do
		self.lines[i].button.Visible = false
	end
	self.list.CanvasSize = UDim2.fromOffset(0, #rows * (ROW + GAP))
end

-- So that the row of the keys can be seen.
function Rivals.reach(self: Rivals, index: number)
	-- Both in pixels of the screen, the canvas is measured before the UIScale.
	local scale = self.list.AbsoluteSize.Y / self.list.Size.Y.Offset
	local top, bottom = (index - 1) * (ROW + GAP), index * (ROW + GAP)
	local at = self.list.CanvasPosition.Y / scale
	if top < at then
		at = top
	elseif bottom > at + self.list.Size.Y.Offset then
		at = bottom - self.list.Size.Y.Offset
	end
	self.list.CanvasPosition = Vector2.new(0, at * scale)
end

-- The lobby with whoever sits in it. `key` leaves it.
function Rivals.sit(self: Rivals, seats: { Player }, key: string)
	self.lobby.Visible, self.list.Visible, self.empty.Visible = true, false, false
	self.title.Text = "LOBBY"
	self.leaveText.Text = if key ~= "" then `LEAVE THE LOBBY  {key}` else "LEAVE THE LOBBY"
	for i, seat in self.seats do
		local player = seats[i]
		local robot = if player then Robots.byId[(player:GetAttribute("MechRobot") :: string?) or ""] else nil
		if not player or not robot then
			seat.name.Text, seat.robot.Text, seat.won.Text = "Empty seat", "Others can join you now", ""
			seat.state.Text, seat.state.TextColor3 = "WAITING FOR A PLAYER", MIST
			seat.name.TextColor3, seat.edge.Color, seat.robot.TextColor3 = MIST, EMPTY, MIST
			continue
		end
		local ready = player:GetAttribute("MechReady") == true
		seat.name.Text, seat.name.TextColor3 = player.DisplayName, SNOW
		seat.robot.Text, seat.robot.TextColor3 = robot.name, robot.bar
		seat.state.Text = if ready then "READY" else "CHOOSING"
		seat.state.TextColor3 = if ready then GREEN else GOLD
		seat.edge.Color = if ready then GREEN else EMPTY
		-- Matches won against each other.
		seat.won.Text = if #seats > 1 then tostring(player:GetAttribute("MechWon") or 0) else ""
	end
end

return Rivals
