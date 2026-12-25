--!strict
-- The colours of the chosen robot on the choice screen: how many points the player has, one tile for each paint, and a button
-- that unlocks the one that is tried on. Everybody may try every paint on. It only draws and says what was pressed.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Mech = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Mech")
local Paints = require(Mech:WaitForChild("Paints"))
local Palette = require(Mech:WaitForChild("Palette"))
local Points = require(Mech:WaitForChild("Points"))
local Robots = require(Mech:WaitForChild("Robots"))

local Draw = require(script.Parent:WaitForChild("Draw"))

local Colors = {}
Colors.__index = Colors

-- Two tiles beside each other, three rows, as big as a finger needs them.
local TILE_WIDTH, TILE, GAP = 50, 44, 6
local COLUMNS, ROWS = 2, 3
local TILES = 38
local BUTTON = TILES + ROWS * (TILE + GAP)
Colors.WIDTH = COLUMNS * TILE_WIDTH + (COLUMNS - 1) * GAP
Colors.HEIGHT = BUTTON + TILE

local GOLD = Color3.fromRGB(255, 208, 70)

type Tile = {
	button: TextButton,
	line: UIStroke,
	plates: Frame,
	armor: Frame,
	light: Frame,
	shade: Frame,
	price: TextLabel,
}
type Data = {
	group: Frame,
	points: TextLabel,
	name: TextLabel,
	tiles: { Tile },
	unlock: TextButton,
	line: UIStroke,
	need: TextLabel,
	call: TextLabel,
	key: string,
	-- On the button that unlocks.
	buy: string,
	-- What `show` was called with last.
	save: Points.Save?,
	robot: string,
	paint: string,
}
export type Colors = typeof(setmetatable({} :: Data, Colors))

-- `picked` gets the id of a paint, `unlock` is a press on the button.
function Colors.new(parent: Frame, picked: (id: string) -> (), unlock: () -> ()): Colors
	local points = Draw.text(parent, 16, Draw.BLACK, GOLD)
	points.Name = "Points"
	Draw.put(points, 0, 0, Colors.WIDTH + 60, 18)
	local name = Draw.text(parent, 14, Draw.BLACK, Draw.SNOW)
	name.Name = "PaintName"
	Draw.put(name, 0, 19, Colors.WIDTH + 60, 16)

	local self: Colors
	local tiles: { Tile } = {}
	for i = 1, COLUMNS * ROWS do
		local column, row = (i - 1) % COLUMNS, (i - 1) // COLUMNS
		local button =
			Draw.button(parent, column * (TILE_WIDTH + GAP), TILES + row * (TILE + GAP), TILE_WIDTH, TILE, Draw.INK)
		button.Name = `Paint{i}`
		-- The armour, the plates in front of it, and a strip of light, as on the robot.
		local armor = Draw.frame(button, 4, 4, TILE_WIDTH - 8, TILE - 8, Draw.NAVY)
		Draw.corner(armor, 5)
		local plates = Draw.frame(button, 4, 4, (TILE_WIDTH - 8) * 0.56, TILE - 8, Draw.NAVY)
		Draw.corner(plates, 5)
		local light = Draw.frame(button, 4 + (TILE_WIDTH - 8) * 0.56 - 2, 9, 5, TILE - 18, Draw.SNOW)
		local shade = Draw.frame(button, 3, 3, TILE_WIDTH - 6, TILE - 6, Draw.INK)
		shade.BackgroundTransparency = 0.45
		Draw.corner(shade, 6)
		local price = Draw.text(button, 14, Draw.BLACK, Draw.SNOW)
		price.TextXAlignment = Enum.TextXAlignment.Center
		Draw.put(price, 0, TILE / 2 - 8, TILE_WIDTH, 16)
		tiles[i] = {
			button = button,
			line = Draw.border(button, Draw.EMPTY, 2),
			armor = armor,
			plates = plates,
			light = light,
			shade = shade,
			price = price,
		}
		local function press()
			local paint = Paints.lists[self.robot][i]
			if paint then
				picked(paint.id)
			end
		end
		button.Activated:Connect(press)
		button.SelectionGained:Connect(press)
	end

	local button = Draw.button(parent, 0, BUTTON, Colors.WIDTH, TILE, Draw.NAVY)
	button.Name = "Unlock"
	local need = Draw.text(button, 13, Draw.BOLD, Draw.MIST)
	local call = Draw.text(button, 15, Draw.BLACK, Draw.SNOW)
	for i, label in { need, call } do
		label.TextXAlignment = Enum.TextXAlignment.Center
		Draw.put(label, 0, if i == 1 then 5 else 21, Colors.WIDTH, 17)
	end
	button.Activated:Connect(unlock)

	self = setmetatable(
		{
			group = parent,
			points = points,
			name = name,
			tiles = tiles,
			unlock = button,
			line = Draw.border(button, Draw.EMPTY, 2),
			need = need,
			call = call,
			key = "",
			buy = "",
			save = nil,
			robot = Robots.list[1].id,
			paint = Paints.USUAL,
		} :: Data,
		Colors
	)
	return self
end

-- `save` is nil until the server has loaded it. `paint` is on the robot now, whether the player has it or not.
function Colors.show(self: Colors, save: Points.Save?, robot: string, paint: string)
	self.save, self.robot, self.paint = save, robot, paint
	self.points.Text = if save then `{save.Points} POINTS` else "LOADING POINTS"
	local list = Paints.lists[robot]
	local usual = (Palette :: any)[robot]
	for i, tile in self.tiles do
		local entry = list[i]
		tile.button.Visible = entry ~= nil
		if entry then
			local owns = if save then Points.owns(save, robot, entry.id) else entry.id == Paints.USUAL
			tile.armor.BackgroundColor3 = entry.navy or usual.navy
			tile.plates.BackgroundColor3 = entry.orange or usual.orange
			tile.light.BackgroundColor3 = Robots.painted(robot, entry.id).glow
			tile.shade.Visible = not owns
			tile.price.Visible = not owns
			tile.price.Text = if entry.price then tostring(entry.price) else "WINS"
			local enough = save ~= nil and entry.price ~= nil and save.Points >= entry.price
			tile.price.TextColor3 = if enough then GOLD else Draw.MIST
			local tried = entry.id == paint
			tile.line.Color = if tried then Draw.SNOW elseif enough and not owns then GOLD else Draw.EMPTY
			tile.line.Thickness = if tried then 3 else 2
		end
	end

	local entry = Paints.byId[robot][paint]
	self.name.Text = string.upper(entry.name) .. (if self.key ~= "" then `  {self.key}` else "")
	local need, call, on = "", "", false
	if not save then
		need, call = "COLOR", "..."
	elseif Points.owns(save, robot, paint) then
		need, call = "COLOR", "YOURS"
	elseif entry.wins then
		need, call = "HARD WINS", `{save.HardWins[robot] or 0} / {entry.wins}`
	elseif entry.price then
		on = save.Points >= entry.price
		need = `{entry.price} POINTS`
		call = if on
			then (if self.buy ~= "" then `UNLOCK {self.buy}` else "UNLOCK")
			else `{entry.price - save.Points} TO GO`
	end
	self.need.Text, self.call.Text = need, call
	self.need.TextColor3 = if on then Draw.INK else Draw.MIST
	self.unlock.BackgroundColor3 = if on then GOLD else Draw.NAVY
	self.line.Color = if on then Draw.SNOW else Draw.EMPTY
end

-- The keys for the next paint, written beside the name, and for unlocking it; nothing on touch.
function Colors.hint(self: Colors, key: string, buy: string)
	self.key, self.buy = key, buy
	self:show(self.save, self.robot, self.paint)
end

return Colors
