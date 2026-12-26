--!strict
-- The board of a cup, for the players in it while they don't drive: who fights whom, who has won, and when it goes on. Large between the
-- fights, small in the corner while another fight of the cup runs, which one watches then; on a phone only its first line is left then,
-- the rest could not be read. The server writes it (server/Cups).

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Draw = require(script.Parent:WaitForChild("Choose"):WaitForChild("Draw"))
local Keys = require(script.Parent:WaitForChild("Keys"))
local People = require(script.Parent:WaitForChild("People"))
local Mech = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Mech")
local Helm = require(Mech:WaitForChild("Helm"))
local Levels = require(Mech:WaitForChild("Levels"))
local Paints = require(Mech:WaitForChild("Paints"))
local Robots = require(Mech:WaitForChild("Robots"))
local Sounds = require(Mech:WaitForChild("Sounds"))

local player = Players.LocalPlayer
local cups = ReplicatedStorage:WaitForChild("MechCups", math.huge)

-- The fight of the two computers, see server/Demo.
local SHOW = "show"
local GOLD, GREEN = Color3.fromRGB(255, 200, 70), Color3.fromRGB(110, 226, 120)
local STAGES = { "QUARTER-FINALS", "SEMI-FINALS", "FINAL" }

local WIDTH, HEIGHT, PAD = 640, 322, 16
local TOP, BOX, ROW, STEP = 78, 182, 22, 60
local LEAVE = 40
-- The share of the screen that it takes, how large it may get, and how much smaller it is in the corner.
local SHARE, SMALLEST, LARGEST, CORNER = 0.8, 0.5, 1.7, 0.5
-- With touch: it fills the screen, with the button in the first line; and how large that line alone is.
local FINGER_SHARE, FINGER_LINE, LINE_HEIGHT = 0.98, 0.76, 56
-- The second press on "leave" has to come within this time.
local SURE = 3
-- Out of the mech, the camera of the arena starts after this time.
local WATCHES = 0.6

type Side = { n: string, u: number?, r: string, p: string? }
type Pair = { a: Side?, b: Side?, w: number?, l: boolean? }
type Row = { name: TextLabel, mark: Frame }
type Box = { frame: Frame, edge: UIStroke, rows: { Row }, live: TextLabel }

local gui = Instance.new("ScreenGui")
gui.Name = "MechCup"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.DisplayOrder = 8
gui.Enabled = false

local plate = Draw.frame(gui, 0, 0, WIDTH, HEIGHT, Draw.INK)
plate.BackgroundTransparency = 0.12
Draw.corner(plate, 12)
Draw.border(plate, Draw.INK, 3)
local scale = Instance.new("UIScale")
scale.Parent = plate

local title = Draw.text(plate, 26, Draw.BLACK, Draw.SNOW)
Draw.put(title, PAD, 10, 240, 32)
local status = Draw.text(plate, 20, Draw.BLACK, GOLD)
status.TextXAlignment = Enum.TextXAlignment.Right
status.TextTruncate = Enum.TextTruncate.AtEnd

-- Everything but the first line.
local body = Draw.frame(plate, 0, 0, WIDTH, HEIGHT)
local between = (WIDTH - 2 * PAD - 3 * BOX) / 2
local boxes: { { Box } } = {}
for stage, word in STAGES do
	local x = PAD + (stage - 1) * (BOX + between)
	local head = Draw.text(body, 14, Draw.BOLD, Draw.MIST)
	head.Text = word
	Draw.put(head, x, 50, BOX, 18)
	boxes[stage] = {}
	-- Every fight stands in the middle of the two that lead to it.
	local step = STEP * 2 ^ (stage - 1)
	for i = 1, 2 ^ (3 - stage) do
		local y = TOP + (step - STEP) / 2 + (i - 1) * step
		local frame = Draw.frame(body, x, y, BOX, 2 * ROW + 4, Draw.NAVY)
		Draw.corner(frame, 6)
		local rows = {}
		for k = 1, 2 do
			local at = 2 + (k - 1) * ROW
			local mark = Draw.frame(frame, 6, at + 5, 5, ROW - 10, Draw.EMPTY)
			local name = Draw.text(frame, 14, Draw.BOLD, Draw.SNOW)
			name.TextTruncate = Enum.TextTruncate.AtEnd
			Draw.put(name, 17, at, BOX - 24, ROW)
			rows[k] = { name = name, mark = mark }
		end
		local live = Draw.text(frame, 12, Draw.BLACK, GREEN)
		live.Text = "LIVE"
		live.TextXAlignment = Enum.TextXAlignment.Right
		Draw.put(live, BOX - 48, 0, 42, 2 * ROW + 4)
		boxes[stage][i] = { frame = frame, edge = Draw.border(frame, Draw.EMPTY, 2), rows = rows, live = live }
		-- The line to the next stage.
		if stage < 3 then
			Draw.frame(body, x + BOX + 2, y + ROW + 1, between - 4, 2, Draw.EMPTY)
		end
	end
end
local champion = Draw.text(body, 22, Draw.BLACK, GOLD)
champion.TextXAlignment = Enum.TextXAlignment.Center
champion.TextScaled = true
Draw.put(champion, PAD + 2 * (BOX + between), TOP + 1.5 * STEP + 2 * ROW + 14, BOX, 26)

local out = Draw.button(plate, WIDTH / 2 - 120, HEIGHT + 10, 240, LEAVE, Draw.INK)
out.Name = "LeaveCup"
Draw.border(out, Draw.EMPTY, 2)
local outText = Draw.text(out, 15, Draw.BOLD, Draw.SNOW)
outText.TextXAlignment = Enum.TextXAlignment.Center
outText.Size = UDim2.fromScale(1, 1)

local cheer = Sounds.around("Unlock")

-- The cup that is on the board, and what was connected for it.
local shown: Instance?
local connections: { RBXScriptConnection } = {}
local winner: string?

local function draw(cup: Instance)
	local ok, board = pcall(function()
		return HttpService:JSONDecode(cup:GetAttribute("Board") :: string)
	end)
	if not ok then
		return
	end
	winner = nil
	for stage, list in boxes do
		for i, box in list do
			local pair = ((board[stage] or {})[i] or {}) :: Pair
			local own = false
			for k, side in { pair.a or false, pair.b or false } :: { any } do
				local row = box.rows[k]
				local robot = if side then Robots.painted(side.r, side.p or Paints.USUAL) else nil
				local lost = pair.w ~= nil and pair.w ~= k
				row.name.Text = if side then side.n else "?"
				row.name.TextColor3 = if not side or lost then Draw.EMPTY:Lerp(Draw.MIST, 0.4) else Draw.SNOW
				row.mark.BackgroundColor3 = if robot and not lost then robot.bar else Draw.EMPTY
				own = own or side and side.u == player.UserId
				if stage == 3 and pair.w == k then
					winner = side.n
				end
			end
			box.live.Visible = pair.l == true
			box.edge.Color = if own then GOLD elseif pair.l then GREEN else Draw.EMPTY
			box.edge.Thickness = if own then 3 else 2
		end
	end
	champion.Text = if winner then `{winner} WINS!` else ""
end

local function follow(cup: Instance?)
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	shown = cup
	if not cup then
		return
	end
	local level = Levels.byId[(cup:GetAttribute("Level") :: string?) or ""]
	title.Text = `CUP{if level then `  {string.upper(level.id)}` else ""}`
	draw(cup)
	table.insert(
		connections,
		cup:GetAttributeChangedSignal("Board"):Connect(function()
			draw(cup)
		end)
	)
	table.insert(
		connections,
		cup:GetAttributeChangedSignal("Done"):Connect(function()
			if cup:GetAttribute("Done") then
				Sounds.play(cheer)
			end
		end)
	)
end

-- Out of the cup, back to the choice. The first press only asks.
local sureUntil = 0
local function leave()
	if not gui.Enabled or not out.Visible then
		return
	elseif os.clock() > sureUntil then
		sureUntil = os.clock() + SURE
		return
	end
	sureUntil = 0
	if People.wish("quit") then
		Helm.choose:Fire()
	end
end
out.Activated:Connect(leave)

local context = Instance.new("InputContext")
context.Name = "MechCupInput"
context.Enabled = false
local action = Instance.new("InputAction")
action.Name = "LeaveCup"
action.Type = Enum.InputActionType.Bool
for _, key in { Enum.KeyCode.X, Enum.KeyCode.ButtonB } do
	local binding = Instance.new("InputBinding")
	binding.KeyCode = key
	binding.Parent = action
end
action.Pressed:Connect(function()
	if not UserInputService:GetFocusedTextBox() then
		leave()
	end
end)
action.Parent = context
context.Parent = ReplicatedStorage

-- Since when this player has been in a cup without a mech; the camera starts once for that.
local waits: number?
local started = false

RunService.PreRender:Connect(function()
	local id = player:GetAttribute("MechCup") :: string?
	local cup = if id then cups:FindFirstChild(id) else nil
	if cup ~= shown then
		follow(cup)
	end
	local free = cup ~= nil and Helm.model == nil and not Helm.choosing
	gui.Enabled, context.Enabled = free, free
	if not cup or not free then
		waits, started = nil, false
		Helm.board = false
		return
	end
	waits = waits or os.clock()
	if not started and os.clock() - (waits :: number) > WATCHES then
		started = true
		if not Helm.watching then
			Helm.watch:Fire()
		end
	end

	local now = workspace:GetServerTimeNow()
	local nextAt = cup:GetAttribute("NextAt") :: number?
	local done = cup:GetAttribute("Done") == true
	status.Text = if done
		then `{winner or "?"} WINS THE CUP!`
		elseif nextAt then `NEXT FIGHTS IN {math.max(math.ceil(nextAt - now), 0)}`
		else "THE OTHERS STILL FIGHT"
	-- Small as long as there is something to see behind it.
	local small = not done and player:GetAttribute("MechRoom") ~= SHOW
	Helm.board = not small
	local size = gui.AbsoluteSize
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	body.Visible = not (small and touch)
	plate.Size = UDim2.fromOffset(WIDTH, if body.Visible then HEIGHT else LINE_HEIGHT)
	-- Between the title and the button's place, which is in the middle with touch.
	local from = if touch then 396 else 200
	Draw.put(status, from, 12, WIDTH - from - PAD, 28)
	status.TextSize = if touch then 17 else 20
	if touch then
		local fits = math.min(size.X * FINGER_SHARE / WIDTH, size.Y * FINGER_SHARE / HEIGHT)
		scale.Scale = math.clamp(fits, SMALLEST, LARGEST) * (if small then FINGER_LINE else 1)
		plate.AnchorPoint = if small then Vector2.new(0.5, 1) else Vector2.new(0.5, 0.5)
		plate.Position = if small then UDim2.new(0.5, 0, 1, -8) else UDim2.fromScale(0.5, 0.5)
		Draw.put(out, 196, 8, 190, LEAVE)
	else
		local fits = math.min(size.X * SHARE / WIDTH, size.Y * SHARE / (HEIGHT + LEAVE + 10))
		scale.Scale = math.clamp(fits, SMALLEST, LARGEST) * (if small then CORNER else 1)
		plate.AnchorPoint = if small then Vector2.new(0, 1) else Vector2.new(0.5, 0.5)
		-- The button hangs below the plate.
		local below = (LEAVE + 20) * scale.Scale
		plate.Position = if small then UDim2.new(0, 12, 1, -below) else UDim2.new(0.5, 0, 0.5, -below / 2)
		Draw.put(out, WIDTH / 2 - 120, HEIGHT + 10, 240, LEAVE)
	end
	out.Visible = not done
	local key = if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		then "  [X]"
		elseif UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then `  [{Keys.name(
			Enum.KeyCode.ButtonB
		)}]`
		else ""
	local again = if touch then "SURE? PRESS AGAIN" else "PRESS AGAIN TO LEAVE"
	outText.Text = (if os.clock() < sureUntil then again else "LEAVE THE CUP") .. key
end)

gui.Parent = player:WaitForChild("PlayerGui")
