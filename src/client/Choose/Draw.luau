--!strict
-- What the parts of the choice screen are drawn with: its colours and fonts, and frames, words and buttons placed in pixels.

local Draw = {}

Draw.INK, Draw.SNOW = Color3.fromRGB(13, 17, 34), Color3.fromRGB(240, 247, 255)
Draw.NAVY, Draw.MIST = Color3.fromRGB(20, 28, 58), Color3.fromRGB(178, 194, 220)
-- An empty cell of a bar, and the edge of what is not chosen.
Draw.EMPTY = Color3.fromRGB(50, 61, 100)

Draw.BLACK = Font.fromEnum(Enum.Font.GothamBlack)
Draw.BOLD = Font.fromEnum(Enum.Font.GothamBold)
Draw.MEDIUM = Font.fromEnum(Enum.Font.GothamMedium)

function Draw.corner(parent: Instance, radius: number)
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, radius)
	round.Parent = parent
end

function Draw.border(parent: Instance, color: Color3, thickness: number): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
end

function Draw.frame(parent: Instance, x: number, y: number, w: number, h: number, color: Color3?): Frame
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

function Draw.text(parent: Instance, size: number, font: Font, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.FontFace = font
	label.TextSize = size
	label.TextColor3 = color
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = ""
	if font == Draw.BLACK then
		local stroke = Instance.new("UIStroke")
		stroke.Color = Draw.INK
		stroke.Thickness = math.max(size / 11, 1.5)
		stroke.Parent = label
	end
	label.Parent = parent
	return label
end

function Draw.put(label: GuiObject, x: number, y: number, w: number, h: number)
	label.Position = UDim2.fromOffset(x, y)
	label.Size = UDim2.fromOffset(w, h)
end

-- The same light from above as on the bars of the fight.
function Draw.shine(parent: Instance)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(165, 165, 185))
	gradient.Parent = parent
end

-- What stands around the button that a gamepad is on.
local ring = Instance.new("Frame")
ring.BackgroundTransparency = 1
ring.Size = UDim2.fromScale(1, 1)
Draw.corner(ring, 9)
Draw.border(ring, Draw.SNOW, 4)

function Draw.button(parent: Instance, x: number, y: number, w: number, h: number, color: Color3): TextButton
	local new = Instance.new("TextButton")
	Draw.put(new, x, y, w, h)
	new.BackgroundColor3 = color
	new.BorderSizePixel = 0
	new.Text = ""
	new.SelectionImageObject = ring
	Draw.corner(new, 8)
	new.Parent = parent
	return new
end

return Draw
