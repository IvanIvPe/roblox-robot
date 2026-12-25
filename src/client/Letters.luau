--!strict
-- A line of text whose letters can shake one by one. A text label moves only as a whole, so here every letter has a label
-- of its own.

local GuiService = game:GetService("GuiService")

-- A label with nothing but a space can come out with no width.
local SPACE = 5
-- How often a letter changes its way, per second.
local SPEED = 16
-- Pixels and degrees with a strength of 1.
local REACH, TURN = 1.6, 8
local CALM = 0.15

export type Letters = {
	write: (text: string, color: (place: number) -> (Color3, number)) -> (),
	shake: (strength: number) -> (),
	hide: () -> (),
}

local Letters = {}

function Letters.new(parent: GuiObject, size: number, font: Font): Letters
	local line = Instance.new("Frame")
	line.Name = "Letters"
	line.BackgroundTransparency = 1
	line.Size = UDim2.fromScale(1, 1)
	line.Visible = false
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = line
	line.Parent = parent

	-- The cell is unseen and holds the place in the line, the letter in it is free to move.
	local cells: { { cell: TextLabel, letter: TextLabel } } = {}
	local written = ""

	local function label(): TextLabel
		local new = Instance.new("TextLabel")
		new.BackgroundTransparency = 1
		new.FontFace = font
		new.TextSize = size
		return new
	end

	local function write(text: string, color: (place: number) -> (Color3, number))
		line.Visible = true
		if text == written then
			return
		end
		written = text
		for i = #cells + 1, #text do
			local cell, letter = label(), label()
			cell.LayoutOrder = i
			cell.TextTransparency = 1
			letter.Size = UDim2.fromScale(1, 1)
			letter.Parent = cell
			cell.Parent = line
			cells[i] = { cell = cell, letter = letter }
		end
		for i, one in cells do
			local sign = string.sub(text, i, i)
			one.cell.Visible = sign ~= ""
			one.cell.AutomaticSize = if sign == " " then Enum.AutomaticSize.None else Enum.AutomaticSize.X
			one.cell.Size = if sign == " " then UDim2.new(0, SPACE, 1, 0) else UDim2.fromScale(0, 1)
			one.cell.Text, one.letter.Text = sign, sign
			if sign ~= "" then
				one.letter.TextColor3, one.letter.TextTransparency = color(i)
			end
		end
	end

	local function shake(strength: number)
		-- Some people get sick from things that shake.
		local much = if GuiService.ReducedMotionEnabled then strength * CALM else strength
		local clock = os.clock() * SPEED
		for i = 1, #written do
			local letter = cells[i].letter
			-- Noise runs from about -0.5 to 0.5, and is always 0 at whole numbers.
			letter.Position = UDim2.fromOffset(
				math.noise(clock, i * 7.3, 0.5) * 2 * REACH * much,
				math.noise(clock, i * 7.3, 20.5) * 2 * REACH * much
			)
			letter.Rotation = math.noise(clock, i * 7.3, 40.5) * 2 * TURN * much
		end
	end

	return {
		write = write,
		shake = shake,
		hide = function()
			line.Visible = false
		end,
	}
end

return Letters
