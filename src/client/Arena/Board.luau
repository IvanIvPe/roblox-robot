--!strict
-- What the leaderboards on the wall show: the ten players with the most points ever earned, and the own place. The rows come
-- from the server (server/Ranking) in the attribute `MechTop`.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Mech = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Mech")
local Points = require(Mech:WaitForChild("Points"))

local Mine = require(script.Parent.Parent:WaitForChild("Mine"))

local Board = {}

local INK, SNOW = Color3.fromRGB(10, 13, 26), Color3.fromRGB(240, 247, 255)
local ROW, OWN = Color3.fromRGB(22, 28, 50), Color3.fromRGB(44, 74, 128)
local MIST = Color3.fromRGB(160, 178, 212)
local MEDALS = { Color3.fromRGB(255, 208, 70), Color3.fromRGB(214, 224, 238), Color3.fromRGB(232, 150, 88) }
local PIXELS = 40
local COUNT, ROWS = 10, 5
local MARGIN, HEAD, GAP = 34, 104, 10

type Line = { back: Frame, place: TextLabel, name: TextLabel, score: TextLabel }
type View = { lines: { Line }, own: TextLabel, empty: TextLabel }

local function label(
	parent: Instance,
	size: number,
	align: Enum.TextXAlignment,
	x: number,
	y: number,
	w: number,
	h: number
)
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.FontFace = Font.fromEnum(Enum.Font.GothamBlack)
	text.TextSize = size
	text.TextColor3 = SNOW
	text.TextXAlignment = align
	text.TextTruncate = Enum.TextTruncate.AtEnd
	text.Position, text.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	text.Text = ""
	text.Parent = parent
	return text
end

local function view(part: BasePart): View
	local left, right = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PIXELS
	gui.LightInfluence = 0
	gui.Brightness = 1.3
	gui.MaxDistance = 320
	local width, height = part.Size.X * PIXELS, part.Size.Y * PIXELS
	local back = Instance.new("Frame")
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = INK
	back.BorderSizePixel = 0
	back.Parent = gui

	label(back, 58, left, MARGIN + 60, 26, width / 2, 62).Text = "BEST PILOTS"
	local own = label(back, 38, right, width / 2, 34, width / 2 - MARGIN - 60, 50)
	own.TextColor3 = MIST
	local lines: { Line } = {}
	local wide = (width - 2 * MARGIN - GAP) / 2
	local high = (height - HEAD - MARGIN) / ROWS
	for i = 1, COUNT do
		local column, row = (i - 1) // ROWS, (i - 1) % ROWS
		local line = Instance.new("Frame")
		line.Position = UDim2.fromOffset(MARGIN + column * (wide + GAP), HEAD + row * high)
		line.Size = UDim2.fromOffset(wide, high - GAP)
		line.BackgroundColor3 = ROW
		line.BorderSizePixel = 0
		line.Parent = back
		local place = label(line, 40, Enum.TextXAlignment.Center, 6, 0, 64, high - GAP)
		place.Text = tostring(i)
		place.TextColor3 = MEDALS[i] or MIST
		lines[i] = {
			back = line,
			place = place,
			name = label(line, 38, left, 78, 0, wide - 78 - 170, high - GAP),
			score = label(line, 38, right, wide - 176, 0, 160, high - GAP),
		}
	end
	local empty = label(back, 44, Enum.TextXAlignment.Center, 0, HEAD, width, height - HEAD - MARGIN)
	empty.Text = "Win a fight, and your name stands here."
	gui.Parent = part
	return { lines = lines, own = own, empty = empty }
end

-- 1234567 -> "1,234,567"
local function spaced(number: number): string
	local text = tostring(number)
	local count
	repeat
		text, count = string.gsub(text, "^(%d+)(%d%d%d)", "%1,%2")
	until count == 0
	return text
end

-- Takes over the boards of the finished arena.
function Board.watch(look: Instance)
	local views: { View } = {}
	for _, part in look:GetDescendants() do
		if part:IsA("BasePart") and part.Name == "Board" then
			table.insert(views, view(part))
		end
	end
	local function show()
		local text = ReplicatedStorage:GetAttribute("MechTop") :: string?
		local ok, rows = pcall(function()
			return HttpService:JSONDecode(text or "[]") :: { Points.Row }
		end)
		local list = if ok then rows else {}
		local me = Players.LocalPlayer.UserId
		local placed
		for _, one in views do
			for i, line in one.lines do
				local row = list[i]
				local own = row ~= nil and row.id == me
				line.back.Visible = #list > 0
				line.back.BackgroundColor3 = if own then OWN else ROW
				-- A free place is darker.
				line.back.BackgroundTransparency = if row then 0 else 0.6
				line.place.TextTransparency = if row then 0 else 0.6
				line.name.Text = if row then row.name else ""
				line.score.Text = if row then spaced(row.score) else ""
				placed = if own then i else placed
			end
			one.empty.Visible = #list == 0
			local save = Mine.save
			one.own.Text = if not save then "" elseif placed then `YOU: PLACE {placed}` else `YOU: {spaced(save.Earned)}`
		end
	end
	show()
	ReplicatedStorage:GetAttributeChangedSignal("MechTop"):Connect(show)
	Mine.changed.Event:Connect(show)
end

return Board
