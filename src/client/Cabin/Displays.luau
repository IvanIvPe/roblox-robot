--!strict
-- The three screens on the desk: armour and shield on the left, the radar in the middle, the weapon and the power on the
-- right. They show the attributes of the model; nothing is decided here.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Mech = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Mech")
local Cabins = require(Mech:WaitForChild("Cabins"))
local Field = require(Mech:WaitForChild("Field"))
local Fight = require(Mech:WaitForChild("Fight"))
local Helm = require(Mech:WaitForChild("Helm"))
local Pilot = require(Mech:WaitForChild("Pilot"))
local Puppet = require(Mech:WaitForChild("Puppet"))
local Robots = require(Mech:WaitForChild("Robots"))

local Displays = {}
Displays.__index = Displays

local DARK, SNOW = Color3.fromRGB(6, 10, 22), Color3.fromRGB(226, 240, 255)
local RED, COVER = Color3.fromRGB(255, 72, 60), Color3.fromRGB(120, 140, 190)
local FRIEND = Color3.fromRGB(110, 226, 120)
local PIXELS = 190
-- The radar shows this many studs from its middle to its edge.
local RANGE = 190
local COVERS = 6
-- Other mechs at the same time.
local OTHERS = 4
local FONT = Font.fromEnum(Enum.Font.GothamBlack)

type Bar = { fill: Frame, back: Frame }
type Data = {
	parts: { [number]: Part },
	guis: { [number]: SurfaceGui },
	faces: { CanvasGroup },
	-- Everything that takes the colour of the lights.
	tinted: { [Instance]: string },
	color: Color3?,
	armor: TextLabel,
	armorBar: Bar,
	shieldBar: Bar,
	far: TextLabel,
	speed: TextLabel,
	others: { Frame },
	covers: { Frame },
	sweep: Frame,
	weapon: TextLabel,
	weaponState: TextLabel,
	power: TextLabel,
	powerState: TextLabel,
	powerBar: Bar,
	dead: { TextLabel },
	before: Vector3?,
	pace: number,
}
export type Displays = typeof(setmetatable({} :: Data, Displays))

local function round(frame: GuiObject, share: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(share, 0)
	corner.Parent = frame
end

local function box(parent: Instance, x: number, y: number, w: number, h: number, color: Color3): Frame
	local frame = Instance.new("Frame")
	frame.BorderSizePixel = 0
	frame.BackgroundColor3 = color
	frame.Position, frame.Size = UDim2.fromScale(x, y), UDim2.fromScale(w, h)
	frame.Parent = parent
	return frame
end

-- Text as high as its box, `h` a share of the screen.
local function text(parent: Instance, x: number, y: number, w: number, h: number, align: Enum.TextXAlignment): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.FontFace = FONT
	label.TextScaled = true
	label.TextColor3 = SNOW
	label.TextXAlignment = align
	label.Text = ""
	label.Position, label.Size = UDim2.fromScale(x, y), UDim2.fromScale(w, h)
	label.Parent = parent
	return label
end

-- `folder` holds the parts, `guis` what is drawn on them.
function Displays.new(folder: Instance, guis: Instance): Displays
	local left, right = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
	local parts, screens, faces, tinted, dead = {}, {}, {}, {}, {}
	local function face(i: number): CanvasGroup
		local part = Instance.new("Part")
		part.Name = `Screen{i}`
		part.Anchored = true
		part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
		part.Material = Enum.Material.SmoothPlastic
		part.Color = DARK
		part.Parent = folder
		parts[i] = part
		local gui = Instance.new("SurfaceGui")
		gui.Name = part.Name
		gui.Adornee = part
		gui.Face = Enum.NormalId.Front
		gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.LightInfluence = 0
		gui.Brightness = 1.1
		gui.ResetOnSpawn = false
		gui.Active = false
		gui.Parent = guis
		screens[i] = gui
		local group = Instance.new("CanvasGroup")
		group.Size = UDim2.fromScale(1, 1)
		group.BackgroundColor3 = DARK
		group.BorderSizePixel = 0
		group.Parent = gui
		table.insert(faces, group)
		local edge = Instance.new("UIStroke")
		edge.Thickness = 4
		edge.BorderStrokePosition = Enum.BorderStrokePosition.Inner
		edge.Parent = group
		tinted[edge] = "Color"
		local note = text(gui, 0.1, 0.32, 0.8, 0.36, Enum.TextXAlignment.Center)
		note.TextColor3 = RED
		table.insert(dead, note)
		return group
	end
	local function bar(parent: Instance, x: number, y: number, w: number, h: number): Bar
		local back = box(parent, x, y, w, h, Color3.fromRGB(28, 36, 62))
		local fill = box(back, 0, 0, 1, 1, SNOW)
		return { back = back, fill = fill }
	end

	local first = face(-1)
	text(first, 0.05, 0.08, 0.5, 0.17, left).Text = "ARMOR"
	local armor = text(first, 0.5, 0.05, 0.45, 0.3, right)
	local armorBar = bar(first, 0.05, 0.38, 0.9, 0.17)
	text(first, 0.05, 0.64, 0.5, 0.14, left).Text = "SHIELD"
	local shieldBar = bar(first, 0.05, 0.82, 0.9, 0.1)

	local middle = face(0)
	local disc = box(middle, 0.5, 0.5, 0.92, 0.92, Color3.fromRGB(12, 20, 40))
	disc.AnchorPoint = Vector2.one / 2
	disc.ClipsDescendants = true
	local square = Instance.new("UIAspectRatioConstraint")
	square.Parent = disc
	round(disc, 0.5)
	for _, share in { 0.98, 0.5 } do
		local circle = box(disc, 0.5, 0.5, share, share, DARK)
		circle.AnchorPoint = Vector2.one / 2
		circle.BackgroundTransparency = 1
		round(circle, 0.5)
		local line = Instance.new("UIStroke")
		line.Thickness = 2
		line.Transparency = if share < 0.6 then 0.6 else 0
		line.Parent = circle
		tinted[line] = "Color"
	end
	-- Turns around its middle, so its box is as wide as the disc and only one half of it is filled.
	local sweep = box(disc, 0.5, 0.5, 1, 0.012, SNOW)
	sweep.AnchorPoint = Vector2.one / 2
	local fade = Instance.new("UIGradient")
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.499, 1),
		NumberSequenceKeypoint.new(0.5, 0.35),
		NumberSequenceKeypoint.new(1, 0.6),
	})
	fade.Parent = sweep
	tinted[sweep] = "BackgroundColor3"
	local covers = {}
	for i = 1, COVERS do
		local blip = box(disc, 0.5, 0.5, 0.09, 0.09, COVER)
		blip.AnchorPoint = Vector2.one / 2
		covers[i] = blip
	end
	local me = box(disc, 0.5, 0.5, 0.07, 0.07, SNOW)
	me.AnchorPoint, me.Rotation = Vector2.one / 2, 45
	local others = {}
	for i = 1, OTHERS do
		local blip = box(disc, 0.5, 0.5, 0.13, 0.13, RED)
		blip.AnchorPoint = Vector2.one / 2
		round(blip, 0.5)
		others[i] = blip
	end
	text(middle, 0.04, 0.12, 0.25, 0.13, left).Text = "ENEMY"
	local far = text(middle, 0.04, 0.28, 0.25, 0.24, left)
	text(middle, 0.71, 0.12, 0.25, 0.13, right).Text = "SPEED"
	local speed = text(middle, 0.71, 0.28, 0.25, 0.24, right)

	local last = face(1)
	local weapon = text(last, 0.05, 0.08, 0.56, 0.17, left)
	local weaponState = text(last, 0.63, 0.08, 0.32, 0.17, right)
	local power = text(last, 0.05, 0.42, 0.56, 0.17, left)
	local powerState = text(last, 0.63, 0.36, 0.32, 0.26, right)
	local powerBar = bar(last, 0.05, 0.72, 0.9, 0.18)
	tinted[powerBar.fill] = "BackgroundColor3"
	tinted[armorBar.fill] = "BackgroundColor3"

	return setmetatable(
		{
			parts = parts,
			guis = screens,
			faces = faces,
			tinted = tinted,
			armor = armor,
			armorBar = armorBar,
			shieldBar = shieldBar,
			far = far,
			speed = speed,
			others = others,
			covers = covers,
			sweep = sweep,
			weapon = weapon,
			weaponState = weaponState,
			power = power,
			powerState = powerState,
			powerBar = powerBar,
			dead = dead,
			pace = 0,
		} :: Data,
		Displays
	)
end

-- For a cabin that is `wide` times as wide as drawn, and `small` times as big: the places of the screens in the frame of the camera.
function Displays.fit(self: Displays, wide: number, small: number): { [BasePart]: CFrame }
	local places = {}
	for i, part in self.parts do
		local frame, size = Cabins.screen(i, wide)
		part.Size = Vector3.new(size.X, size.Y, 0.05) * small
		self.guis[i].CanvasSize = size * PIXELS
		places[part] = frame.Rotation + frame.Position * small
	end
	return places
end

local function blip(frame: Frame, from: CFrame, to: Vector3): number
	local offset = from:PointToObjectSpace(to) * Vector3.new(1, 0, 1)
	local far = offset.Magnitude
	-- What is further away stays on the edge.
	local shown = if far > RANGE * 0.92 then offset * (RANGE * 0.92 / far) else offset
	frame.Position = UDim2.fromScale(0.5 + shown.X / RANGE / 2, 0.5 + shown.Z / RANGE / 2)
	return far
end

-- `on` 0 to 1: how far the screens are lit. `look` is where the camera looks, flat.
function Displays.update(
	self: Displays,
	model: Model,
	dt: number,
	on: number,
	look: CFrame,
	color: Color3,
	down: boolean
)
	local robot = Robots.of(model)
	local now = workspace:GetServerTimeNow()
	if color ~= self.color then
		self.color = color
		for thing, property in self.tinted do
			(thing :: any)[property] = color
		end
	end
	for _, group in self.faces do
		group.Visible = on > 0.02
		group.GroupTransparency = 1 - on
	end
	local blink = down and now * 2.5 % 1 < 0.6
	for i, note in self.dead do
		note.Text = if blink and on < 0.1 then ({ "NO POWER", "SYSTEM DOWN", "NO POWER" })[i] else ""
	end
	local function number(name: string): number
		return (model:GetAttribute(name) :: number?) or 0
	end

	local health = Robots.left(model)
	self.armor.Text = `{math.ceil(health * 100)}%`
	self.armor.TextColor3 = if health < Fight.HURT then RED else SNOW
	self.armorBar.fill.Size = UDim2.fromScale(health, 1)
	local energy = math.clamp(number("Energy") / Fight.ENERGY, 0, 1)
	self.shieldBar.fill.Size = UDim2.fromScale(energy, 1)
	self.shieldBar.fill.BackgroundColor3 = if energy * Fight.ENERGY <= Fight.ENERGY_LEAST then RED else SNOW

	-- Friends too; the number is for the nearest enemy.
	local count, nearest = 0, math.huge
	for other, theirs in Puppet.mechs do
		local frame = self.others[count + 1]
		if other ~= model and frame and other:GetAttribute("Down") ~= true then
			count += 1
			local far = blip(frame, look, theirs.position)
			local hostile = Puppet.hostile(model, other)
			frame.BackgroundColor3 = if hostile then RED else FRIEND
			nearest = if hostile then math.min(nearest, far) else nearest
		end
	end
	for i, frame in self.others do
		frame.Visible = i <= count
	end
	self.far.Text = if nearest < math.huge then `{math.round(nearest)}` else "-"
	local seen = Field.seen()
	for i, frame in self.covers do
		local cover = seen[i]
		frame.Visible = cover ~= nil and cover.standing
		if cover and cover.standing then
			blip(frame, look, cover.position)
			frame.Rotation = 22
		end
	end
	self.sweep.Rotation = now * 150 % 360
	local position = Helm.root.Position
	local moved = if self.before and dt > 0 then (position - self.before).Magnitude / dt else 0
	self.before = position
	self.pace += (math.min(moved, 199) - self.pace) * (1 - math.exp(-dt * 7))
	self.speed.Text = `{math.round(self.pace)}`

	local cannon = model:GetAttribute("Cannon") == true
	local open = number("Open")
	self.weapon.Text = string.upper(if cannon then robot.shot.name else robot.punch.name)
	self.weaponState.Text = if not cannon
		then "READY"
		elseif open < Pilot.OPEN then "OPENING"
		elseif Helm.ready then "READY"
		else "AIMING"
	self.weaponState.TextColor3 = if self.weaponState.Text == "READY" then color else SNOW
	local wait = math.max(number("PowerAt") - now, 0)
	self.power.Text = string.upper(robot.power.name)
	self.powerState.Text = if wait > 0 then `{math.ceil(wait)}` elseif now * 2 % 1 < 0.7 then "READY" else ""
	self.powerState.TextColor3 = if wait > 0 then SNOW else color
	self.powerBar.fill.Size = UDim2.fromScale(1 - math.clamp(wait / robot.power.cooldown, 0, 1), 1)
end

return Displays
