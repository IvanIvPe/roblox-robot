--!strict
-- One round button for a thumb: a sign, a word below it, and a level that rises while something loads. It may be held, and a finger
-- that moves on it says so: it turns the camera meanwhile.

local UserInputService = game:GetService("UserInputService")

local Icons = require(script.Parent:WaitForChild("Icons"))
local Letters = require(script.Parent.Parent:WaitForChild("Letters"))

local INK, NAVY = Color3.fromRGB(13, 17, 34), Color3.fromRGB(20, 28, 58)
local ICE, SNOW = Color3.fromRGB(70, 205, 245), Color3.fromRGB(235, 245, 255)
-- The sign while the button can't be used.
local ASLEEP = NAVY:Lerp(SNOW, 0.42)
local FONT = Font.fromEnum(Enum.Font.GothamBlack)

-- Shares of the button: the sign, how high it stands, and the word.
local SIGN, SIGN_AT, WORD_AT = 0.44, 0.41, 0.79
local WORD, LINE = 11, 2.6
local USUAL, PRESSED = 0.42, 0.1

local Round = {}
Round.__index = Round

type Data = {
	button: TextButton,
	ring: UIStroke,
	size: UIScale,
	sign: Frame,
	word: TextLabel,
	level: Frame,
	rises: UIGradient,
	-- The seconds until it is ready, and the word while they run: with letters that shake.
	seconds: Letters.Letters,
	shaking: Letters.Letters,
	shown: string,
	share: number,
	faded: boolean,
	-- The finger on it.
	finger: InputObject?,
	held: (down: boolean) -> (),
}
export type Round = typeof(setmetatable({} :: Data, Round))

-- `held` hears when a finger comes and goes, `moved` by how many pixels it moves meanwhile.
function Round.new(parent: Instance, name: string, held: (down: boolean) -> (), moved: (by: Vector2) -> ()): Round
	local button = Instance.new("TextButton")
	button.Name = name
	button.Text = ""
	button.AnchorPoint = Vector2.one / 2
	button.AutoButtonColor = false
	button.BackgroundColor3 = NAVY
	button.BackgroundTransparency = USUAL
	-- A gamepad has its own keys for all this.
	button.Selectable = false
	local function circle(one: GuiObject)
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = one
	end
	circle(button)
	local ring = Instance.new("UIStroke")
	ring.Color, ring.Thickness = ICE, 2
	ring.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ring.Parent = button
	local size = Instance.new("UIScale")
	size.Parent = button

	local level = Instance.new("Frame")
	level.Name = "Level"
	level.Size = UDim2.fromScale(1, 1)
	level.BorderSizePixel = 0
	level.Visible = false
	circle(level)
	local rises = Instance.new("UIGradient")
	rises.Rotation = 90
	rises.Parent = level
	level.Parent = button

	local sign = Instance.new("Frame")
	sign.Name = "Sign"
	sign.BackgroundTransparency = 1
	sign.AnchorPoint = Vector2.one / 2
	sign.Position, sign.Size = UDim2.fromScale(0.5, SIGN_AT), UDim2.fromScale(SIGN, SIGN)
	sign.ZIndex = 2
	sign.Parent = button

	local word = Instance.new("TextLabel")
	word.Name = "Word"
	word.BackgroundTransparency = 1
	word.AnchorPoint = Vector2.one / 2
	word.Position, word.Size = UDim2.fromScale(0.5, WORD_AT), UDim2.new(1, 0, 0, 14)
	word.FontFace, word.TextSize, word.TextColor3 = FONT, WORD, SNOW
	word.ZIndex = 2
	local line = Instance.new("UIStroke")
	line.Color, line.Thickness = INK, 1.2
	line.Parent = word
	word.Parent = button

	local function line_of(y: number, tall: number, text: number): Letters.Letters
		local place = Instance.new("Frame")
		place.BackgroundTransparency = 1
		place.AnchorPoint = Vector2.one / 2
		place.Position, place.Size = UDim2.fromScale(0.5, y), UDim2.new(1, 0, 0, tall)
		place.ZIndex = 2
		place.Parent = button
		return Letters.new(place, text, FONT)
	end

	local self = setmetatable(
		{
			button = button,
			ring = ring,
			size = size,
			sign = sign,
			word = word,
			level = level,
			rises = rises,
			seconds = line_of(SIGN_AT, 30, 26),
			shaking = line_of(WORD_AT, 14, WORD),
			shown = "",
			share = 1,
			faded = false,
			finger = nil,
			held = held,
		} :: Data,
		Round
	)

	local last = Vector2.zero
	button.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		local presses = kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1
		-- A finger that slides onto the button from elsewhere turns the camera there.
		if not presses or self.finger or input.UserInputState ~= Enum.UserInputState.Begin then
			return
		end
		self.finger, last = input, Vector2.new(input.Position.X, input.Position.Y)
		button.BackgroundTransparency, size.Scale = PRESSED, 0.92
		held(true)
	end)
	UserInputService.InputChanged:Connect(function(input)
		if input == self.finger then
			local at = Vector2.new(input.Position.X, input.Position.Y)
			moved(at - last)
			last = at
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input == self.finger then
			self:release()
		end
	end)
	button.Parent = parent
	return self
end

-- Lets go of it, also when the finger is still there: the button is gone.
function Round.release(self: Round)
	if self.finger then
		self.finger = nil
		self.button.BackgroundTransparency, self.size.Scale = USUAL, 1
		self.held(false)
	end
end

-- Its middle, from the lower right corner of the screen, and how wide it is.
function Round.place(self: Round, x: number, y: number, wide: number)
	self.button.Position = UDim2.new(1, -x, 1, -y)
	self.button.Size = UDim2.fromOffset(wide, wide)
end

function Round.show(self: Round, visible: boolean)
	if not visible then
		self:release()
	end
	self.button.Visible = visible
end

function Round.write(self: Round, sign: string, word: string)
	self.word.Text = word
	if self.shown ~= sign then
		self.shown = sign
		Icons.draw(self.sign, sign, if self.faded then ASLEEP else SNOW, LINE)
	end
end

-- Whether it can be used now.
function Round.wake(self: Round, awake: boolean)
	if self.faded == awake then
		self.faded = not awake
		Icons.paint(self.sign, if awake then SNOW else ASLEEP)
		self.word.TextTransparency = if awake then 0 else 0.5
	end
end

-- How much of it has loaded, 0 to 1.
function Round.load(self: Round, share: number, color: Color3)
	share = math.clamp(share, 0, 1)
	if math.abs(share - self.share) < 0.012 and (share < 1 or self.share == 1) then
		return
	end
	self.share = share
	self.level.Visible = share < 1
	self.level.BackgroundColor3 = color
	local top = math.clamp(1 - share, 0.001, 0.997)
	self.rises.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(top, 1),
		NumberSequenceKeypoint.new(top + 0.002, 0.55),
		NumberSequenceKeypoint.new(1, 0.55),
	})
end

local function white(): (Color3, number)
	return SNOW, 0
end

-- The seconds instead of the sign, all letters shaking with this strength; nil brings the sign back.
function Round.count(self: Round, seconds: number?, strength: number)
	local counts = seconds ~= nil
	self.sign.Visible, self.word.Visible = not counts, not counts
	if seconds then
		self.seconds.write(tostring(seconds), white)
		self.seconds.shake(strength)
		self.shaking.write(self.word.Text, white)
		self.shaking.shake(strength * 0.6)
	else
		self.seconds.hide()
		self.shaking.hide()
	end
end

return Round
