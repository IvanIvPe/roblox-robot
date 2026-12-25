--!strict
-- The view from inside the head (`Helm.cockpit`; Drive moves the camera): puts the cabin of the robot in front of the camera,
-- moves its sticks, and shows on it what happens to the mech: lights, screens, cracks in the glass.
-- The cabin hangs on the camera and lags a little behind it, so that it feels heavy but never shakes on the screen.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Mech = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Mech")
local Cabins = require(Mech:WaitForChild("Cabins"))
local Fight = require(Mech:WaitForChild("Fight"))
local Glow = require(Mech:WaitForChild("Glow"))
local Helm = require(Mech:WaitForChild("Helm"))
local Palette = require(Mech:WaitForChild("Palette")) :: any
local Paints = require(Mech:WaitForChild("Paints"))
local Robots = require(Mech:WaitForChild("Robots"))
local Clear = require(script:WaitForChild("Clear"))
local Displays = require(script:WaitForChild("Displays"))

local WHITE = Color3.new(1, 1, 1)
local RED, ICE = Color3.fromRGB(255, 50, 40), Color3.fromRGB(150, 230, 255)
local FIRE, OFF = Color3.fromRGB(255, 130, 40), Color3.fromRGB(14, 17, 26)
-- Dark armour would be a black hole around the window.
local LIFT = 0.14
-- Seconds until everything is lit after getting in.
local BOOT = 0.8
-- The cabin is this much smaller than drawn and so much closer to the eye, which looks the same: otherwise the arms of the
-- mech, which are outside, would reach through it.
local SMALL = 0.2
-- So close to the eyes the lights are weaker than on the robot.
local DIM = 0.45
-- How far the cabin stays behind a turning camera: radians for each radian a second, at most, and how quickly it follows.
local LAG, MOST_LAG, FOLLOWS = 0.016, math.rad(2.2), 9
-- The sticks lean by this much.
local LEAN = math.rad(20)
-- Cracks: below which health, where on the glass, how big, how it is turned.
local CRACKS = {
	{ below = 0.7, at = Vector3.new(4.5, 2.2, -4.9), size = 1.1, turn = 0.4 },
	{ below = 0.45, at = Vector3.new(-5.1, 0.5, -4.88), size = 1.35, turn = 2 },
	{ below = 0.22, at = Vector3.new(3.2, -1.5, -4.86), size = 1.6, turn = 4.1 },
}

type Piece = { part: BasePart, center: Vector3, size: Vector3 }

local player = Players.LocalPlayer

local guis = Instance.new("Folder")
guis.Name = "CabinScreens"
guis.Parent = player:WaitForChild("PlayerGui")
local folder = Instance.new("Folder")
folder.Name = "MechCabin"

local displays = Displays.new(folder, guis)
local bulb = Instance.new("Part")
bulb.Name = "Bulb"
bulb.Size = Vector3.one * 0.1
bulb.Transparency = 1
bulb.Anchored = true
bulb.CanCollide, bulb.CanTouch, bulb.CanQuery = false, false, false
bulb.Parent = folder
local lamp = Instance.new("PointLight")
lamp.Range = 9
lamp.Shadows = false
lamp.Parent = bulb

-- Copies of a template that go with the cabin.
local function copy(template: Instance): { Piece }
	local pieces = {}
	for _, child in template:GetChildren() do
		local part = child:Clone() :: BasePart
		part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
		part.Parent = folder
		table.insert(pieces, { part = part, center = part:GetAttribute("Center") :: Vector3, size = part.Size })
	end
	return pieces
end

local cabins: { [string]: { Piece } } = {}
local sticks: { { Piece } }?
local cracks: { { Piece } } = {}

-- The model the cabin was put up for, its pieces, and what hides those of the mech that are in the way.
local model: Model?
local shell: { Piece } = {}
local clear: Clear.Clear?
-- Every part that hangs on the cabin without moving in it, and where.
local fixed: { [BasePart]: CFrame } = {}
local wide = 0
local lights: { BasePart } = {}
local shown: Color3?

local power, hit, health = 0, 0, 1
local lean, twist, push = Vector3.zero, 0, 0
local lag, before = Vector2.zero, CFrame.identity

local function fit(ratio: number)
	wide = ratio
	local stretch = Vector3.new(ratio, 1, 1)
	table.clear(fixed)
	for _, piece in shell do
		piece.part.Size = piece.size * stretch * SMALL
		fixed[piece.part] = CFrame.new(piece.center * stretch * SMALL)
	end
	for part, place in displays:fit(ratio, SMALL) do
		fixed[part] = place
	end
	fixed[bulb] = CFrame.new(Vector3.new(0, -0.6, -2.2) * SMALL)
	for i, pieces in cracks do
		local crack = CRACKS[i]
		local place = CFrame.new(crack.at * stretch * SMALL) * CFrame.Angles(0, 0, crack.turn)
		for _, piece in pieces do
			piece.part.Size = piece.size * crack.size * SMALL
			fixed[piece.part] = place * CFrame.new(piece.center * crack.size * SMALL)
		end
	end
end

local function paint(robot: Robots.Robot)
	local usual = Palette[robot.id]
	local wears = if model then model:GetAttribute("Paint") :: string? else nil
	local colors = Paints.byId[robot.id][wears or Paints.USUAL] :: any
	for _, piece in shell do
		local name = piece.part.Name
		if name == "frame_paint" then
			piece.part.Color = (colors.navy or usual.navy):Lerp(WHITE, LIFT)
		elseif name == "trim_paint" then
			piece.part.Color = colors.orange or usual.orange
		end
	end
end

local function leave()
	model = nil
	folder.Parent = nil
	for _, screen in guis:GetChildren() do
		(screen :: SurfaceGui).Enabled = false
	end
	if clear then
		clear:stop()
		clear = nil
	end
end

local function enter(new: Model)
	local robot = Robots.of(new)
	-- The server makes them in the first seconds and brings them all at once.
	local templates = ReplicatedStorage:FindFirstChild(Cabins.FOLDER)
	local template = templates and templates:FindFirstChild(robot.id)
	local first, second =
		templates and templates:FindFirstChild("Stick"), templates and templates:FindFirstChild("Crack")
	if not template or not first or not second then
		return
	end
	if not sticks then
		sticks = { copy(first), copy(first) }
		for _, pieces in sticks :: { { Piece } } do
			for _, piece in pieces do
				piece.part.Size = piece.size * SMALL
			end
		end
		for i in CRACKS do
			cracks[i] = copy(second)
			for _, piece in cracks[i] do
				piece.part.Material = Enum.Material.SmoothPlastic
				piece.part.Color = Color3.fromRGB(196, 222, 240)
			end
		end
	end
	for _, piece in shell do
		piece.part.Parent = nil
	end
	shell = cabins[robot.id] or copy(template)
	cabins[robot.id] = shell
	model = new
	paint(robot)
	table.clear(lights)
	for _, piece in shell do
		piece.part.Parent = folder
		if string.find(piece.part.Name, "_glow$") then
			table.insert(lights, piece.part)
		end
	end
	for _, pieces in sticks :: { { Piece } } do
		for _, piece in pieces do
			if string.find(piece.part.Name, "_glow$") then
				table.insert(lights, piece.part)
			end
		end
	end
	clear = Clear.new(new, robot.scale)
	shown, power, hit = nil, 0, 0
	health = (new:GetAttribute("Health") :: number) / robot.health
	before = workspace.CurrentCamera.CFrame.Rotation
	lag, wide = Vector2.zero, 0
	for _, screen in guis:GetChildren() do
		(screen :: SurfaceGui).Enabled = true
	end
	folder.Parent = workspace
end

-- The colour of all lights: of the robot, red when it is hit or nearly broken, otherwise what the enemy did to it.
local function tone(robot: Robots.Robot, now: number): Color3
	local mech = model :: Model
	local color = robot.glow
	if now < ((mech:GetAttribute("ChillUntil") :: number?) or 0) then
		color = color:Lerp(ICE, 0.8)
	elseif mech:GetAttribute("Burning") == true then
		color = color:Lerp(FIRE, 0.6 + 0.4 * math.noise(now * 9 % 1000, 2.5))
	end
	local alarm = if health < Fight.HURT then 0.5 + 0.5 * math.sin(now * 6.5) else 0
	return color:Lerp(RED, math.clamp(math.max(hit, alarm * 0.9), 0, 1))
end

local function lastly(dt: number)
	local driven = Helm.model
	local inside = if Helm.cockpit and not Helm.choosing then driven else nil
	if inside ~= model then
		leave()
		if inside then
			enter(inside)
		end
	end
	local mech = model
	if not mech or not mech.Parent then
		return
	end
	local robot = Robots.of(mech)
	local now = workspace:GetServerTimeNow()
	local camera = workspace.CurrentCamera
	local view = camera.ViewportSize
	local ratio = math.clamp(view.X / math.max(view.Y, 1) / Cabins.ASPECT, 0.7, 1.45)
	if math.abs(ratio - wide) > 0.004 then
		fit(ratio)
	end

	local left = (mech:GetAttribute("Health") :: number) / robot.health
	if left < health - 0.004 then
		hit = math.clamp(hit + (health - left) * 7, 0.45, 1)
	end
	health = left
	hit = math.max(hit - dt * 2.2, 0)

	local down = mech:GetAttribute("Down") == true
	power = math.clamp(power + (if down then -dt * 3 else dt / BOOT), 0, 1)
	local lit = power
	if power > 0 and power < 1 then
		lit = math.clamp(power + 1.4 * math.noise(now * 15 % 1000, 6.1), 0, 1)
	end
	local color = tone(robot, now)
	local bright = OFF:Lerp(Glow.robot(color), lit * (1 - DIM))
	if bright ~= shown then
		shown = bright
		for _, part in lights do
			part.Color = bright
		end
	end
	lamp.Color = color:Lerp(WHITE, 0.35)
	lamp.Brightness = lit * (0.55 + 1.1 * hit)
	for i, pieces in cracks do
		for _, piece in pieces do
			piece.part.Transparency = if health < CRACKS[i].below then 0.5 else 1
		end
	end

	if clear then
		clear:update(camera.CFrame, dt)
	end

	-- Behind the camera by a little.
	local turned = before:ToObjectSpace(camera.CFrame.Rotation)
	before = camera.CFrame.Rotation
	local pitch, yaw = turned:ToEulerAnglesYXZ()
	local wanted = Vector2.zero
	if dt > 0 and not GuiService.ReducedMotionEnabled then
		wanted = Vector2.new(
			math.clamp(-pitch / dt * LAG, -MOST_LAG, MOST_LAG),
			math.clamp(-yaw / dt * LAG, -MOST_LAG, MOST_LAG)
		)
	end
	lag = lag:Lerp(wanted, 1 - math.exp(-FOLLOWS * dt))
	local base = camera.CFrame * CFrame.Angles(lag.X, lag.Y, lag.Y * 0.5)

	local parts, places = {}, {}
	local function put(part: BasePart, place: CFrame)
		table.insert(parts, part)
		table.insert(places, place)
	end
	for part, place in fixed do
		put(part, base * place)
	end

	-- The left one goes where the mech walks, the right one with the view, and jerks when a weapon is used.
	local _, heading = camera.CFrame:ToEulerAnglesYXZ()
	local flat = CFrame.Angles(0, heading, 0)
	local ease = 1 - math.exp(-dt * 12)
	lean = lean:Lerp(flat:VectorToObjectSpace(Helm.move), ease)
	twist += (math.clamp(-lag.Y / MOST_LAG, -1, 1) - twist) * ease
	push += ((if Helm.guard then 0.8 else 0) - push) * ease
	for i, pieces in sticks :: { { Piece } } do
		local way = if i == 1 then -1 else 1
		local foot = CFrame.new(Cabins.STICK * Vector3.new(way * wide, 1, 1) * SMALL) * CFrame.Angles(0, way * -0.35, 0)
		local tilt = if i == 1
			then CFrame.Angles(lean.Z * LEAN, 0, -lean.X * LEAN)
			else CFrame.Angles(-push * LEAN, 0, twist * LEAN)
		for _, piece in pieces do
			put(piece.part, base * foot * tilt * CFrame.new(piece.center * SMALL))
		end
	end
	workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	displays:update(mech, dt, lit, flat + Helm.root.Position, color, down)
end

leave()
RunService:BindToRenderStep("MechCabin", Enum.RenderPriority.Camera.Value + 8, lastly)
