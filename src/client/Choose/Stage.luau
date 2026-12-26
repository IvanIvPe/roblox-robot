--!strict
-- The hangar where the player looks at the robots: a turntable, a gate with a ring of light, and one robot that shows what
-- it can do. Only on this client. Nothing here runs by itself: the caller calls `step` before the physics step and puts the
-- camera where `view` says.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Mech = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Mech")
local Glow = require(Mech:WaitForChild("Glow"))
local Motion = require(Mech:WaitForChild("Motion"))
local Paints = require(Mech:WaitForChild("Paints"))
local Pilot = require(Mech:WaitForChild("Pilot"))
local Pose = require(Mech:WaitForChild("Pose"))
local Robots = require(Mech:WaitForChild("Robots"))
local mech = require(Mech) :: any
local rigOf, wear = mech.rig, mech.paint

local Stage = {}
Stage.__index = Stage

local rgb, v3 = Color3.fromRGB, Vector3.new

local STEEL, DARK, DEEP = rgb(58, 66, 92), rgb(36, 42, 62), rgb(22, 26, 42)
local COLD = rgb(190, 215, 255)
-- The colour of everything that glows while no robot is there.
local SLEEP = rgb(52, 64, 92)
-- How much of the robot's colour the strips of light have when nothing happens.
local CALM = 0.72

-- The hangar: half its width, its height, the back wall and the wall behind the camera.
local SIDE, TOP, BACK, FRONT = 84, 78, 52, -128
local TABLE = 25
local RING, RING_HEIGHT, RING_BLOCKS = 29, 27, 20
-- The gate stands this far to the left of the table, so that from the camera the ring is right behind the robot.
local GATE = 12

-- The camera sees at least this much of the robot's place: height, and width beside the panel.
local FOV = 42
local SEEN_HEIGHT, SEEN_WIDTH = 84, 54
-- Where the middle of the robot is on the screen, from the top.
local DOWN = 0.53
local MIDDLE = 21
local FARTHEST = 116

-- The robot looks past the camera, and the table turns this fast by itself.
local START_ANGLE, TURN = math.rad(-26), math.rad(9)
-- How fast a push by hand fades.
local DRAG_FADE = 3.2

-- The show, in seconds: the punch after it was chosen, then the power, then the cannon, then only breathing.
local FIRST, BETWEEN, REST, HOLD, PAUSE = 0.55, 0.7, 2.6, 2.2, 7
-- The cannon closes this much faster than it opens, as in Pilot.
local CLOSING = 1.35

local LONGEST_STEP, MOST_STEPS = 1 / 30, 6

type Shown = {
	robot: Robots.Robot,
	model: Model,
	motion: Motion.Motion,
	apply: (pose: Motion.Pose) -> (),
	clock: number,
	open: number,
}
type Data = {
	at: CFrame,
	folder: Folder,
	glowing: { BasePart },
	lamps: { Light },
	-- The parts that turn with the table, and where they are on it.
	marks: { BasePart },
	places: { CFrame },
	shown: Shown?,
	warmed: { [string]: boolean },
	-- How many pieces of the arena lie behind the wall.
	stored: number,
	color: Color3,
	wanted: Color3,
	flash: number,
	angle: number,
	spin: number,
	held: boolean,
}
export type Stage = typeof(setmetatable({} :: Data, Stage))

-- `at` is the middle of the table's top. The robot looks along its -Z, to the camera.
function Stage.new(parent: Instance, at: CFrame): Stage
	local folder = Instance.new("Folder")
	folder.Name = "MechStage"
	local glowing: { BasePart }, lamps: { Light } = {}, {}

	local function block(size: Vector3, place: CFrame, color: Color3, material: Enum.Material?): Part
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
		part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		part.Size = size
		part.CFrame = at * place
		part.Color = color
		part.Material = material or Enum.Material.Metal
		part.Parent = folder
		return part
	end
	local function box(x: number, y: number, z: number, w: number, h: number, d: number, color: Color3): Part
		return block(v3(w, h, d), CFrame.new(x, y, z), color)
	end
	-- `turn` in degrees around the way to the camera.
	local function light(x: number, y: number, z: number, w: number, h: number, d: number, turn: number?): Part
		local place = CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.rad(turn or 0))
		local part = block(v3(w, h, d), place, SLEEP, Enum.Material.Neon)
		part.CastShadow = false
		table.insert(glowing, part)
		return part
	end
	local function disc(radius: number, top: number, thick: number, color: Color3): Part
		local place = CFrame.new(0, top - thick / 2, 0) * CFrame.Angles(0, 0, math.rad(90))
		local part = block(v3(thick, 2 * radius, 2 * radius), place, color)
		part.Shape = Enum.PartType.Cylinder
		return part
	end

	local deep, middle = BACK - FRONT, (BACK + FRONT) / 2
	-- Closed on all sides, or the sun and the sky of the place would come in.
	box(0, -3.5, middle, 2 * SIDE, 3, deep, DEEP).Reflectance = 0.06
	box(0, TOP + 1, middle, 2 * SIDE, 2, deep, DEEP)
	box(0, TOP / 2 - 2, BACK + 1, 2 * SIDE, TOP + 4, 2, DEEP)
	box(0, TOP / 2 - 2, FRONT - 1, 2 * SIDE, TOP + 4, 2, DEEP)
	for _, way in { -1, 1 } do
		box(way * (SIDE + 1), TOP / 2 - 2, middle, 2, TOP + 4, deep, DEEP)
		-- Ribs along the side walls, slanted beams under the roof, and a line of light at the floor.
		for i = 0, 4 do
			local z = BACK - 14 - i * 24
			box(way * (SIDE - 2), TOP / 2 - 2, z, 5, TOP + 4, 5, DARK)
			block(
				v3(5, 34, 4.6),
				CFrame.new(way * (SIDE - 13), TOP - 11, z) * CFrame.Angles(0, 0, math.rad(way * 48)),
				DARK
			)
		end
		light(way * (SIDE - 0.4), 5, middle, 0.8, 0.8, deep - 4)
		-- The pylons of the gate.
		box(GATE + way * 46, 30, BACK - 4, 10, 64, 8, DARK)
		box(GATE + way * 46, 30, BACK - 8.6, 5, 64, 2, STEEL)
		light(GATE + way * 46, 32, BACK - 9.8, 1.1, 38, 0.8)
		for _, x in { 58, 70 } do
			box(GATE + way * x, TOP / 2, BACK - 1, 5, TOP, 3, DARK)
		end
		light(GATE + way * 64, 26, BACK - 0.3, 0.7, 30, 0.8)
	end
	box(GATE, 65, BACK - 4, 102, 7, 9, DARK)
	box(GATE, 61, BACK - 6, 78, 2.4, 6, STEEL)

	-- The gate behind the robot: a dark round door in a ring of light, with bolts between the pieces of the ring.
	local door = block(
		v3(2, 2 * RING + 4, 2 * RING + 4),
		CFrame.new(GATE, RING_HEIGHT, BACK - 1) * CFrame.Angles(0, math.rad(90), 0),
		DARK
	)
	door.Shape = Enum.PartType.Cylinder
	local core = block(
		v3(2, 2 * RING - 8, 2 * RING - 8),
		CFrame.new(GATE, RING_HEIGHT, BACK - 1.6) * CFrame.Angles(0, math.rad(90), 0),
		DEEP
	)
	core.Shape = Enum.PartType.Cylinder
	for i = 1, RING_BLOCKS do
		local turn = CFrame.new(GATE, RING_HEIGHT, 0) * CFrame.Angles(0, 0, 2 * math.pi * i / RING_BLOCKS)
		local place = turn * CFrame.new(0, RING, BACK - 2.4)
		if place.Position.Y > -1 then
			local long = 2 * math.pi * RING / RING_BLOCKS
			local lit = block(v3(long - 2.6, 1.5, 1), place, SLEEP, Enum.Material.Neon)
			lit.CastShadow = false
			table.insert(glowing, lit)
			block(
				v3(1.6, 4.4, 2),
				turn * CFrame.Angles(0, 0, math.pi / RING_BLOCKS) * CFrame.new(0, RING, BACK - 2.4),
				STEEL
			)
		end
	end
	for i = 0, 2 do
		local spoke = CFrame.new(GATE, RING_HEIGHT, BACK - 2.8) * CFrame.Angles(0, 0, math.rad(60 * i + 30))
		block(v3(3, 2 * RING - 9, 1), spoke, DARK)
	end

	-- Lamps under the roof.
	for _, x in { -30, 30 } do
		for _, z in { 18, -26 } do
			box(x, TOP - 3, z, 20, 3, 8, DARK)
			local lamp = box(x, TOP - 4.8, z, 17, 0.6, 5, COLD)
			lamp.Material = Enum.Material.Neon
			lamp.CastShadow = false
		end
	end

	-- The turntable: a step, a line of light, and the plate with marks, so that one sees it turn.
	disc(TABLE + 6, -1.3, 0.9, DARK)
	local rim = disc(TABLE + 0.35, -0.55, 0.4, SLEEP)
	rim.Material = Enum.Material.Neon
	rim.CastShadow = false
	table.insert(glowing, rim)
	disc(TABLE, 0, 0.9, STEEL)
	disc(TABLE - 5, 0.05, 0.2, DARK)
	local marks: { BasePart }, places: { CFrame } = {}, {}
	for i = 1, 8 do
		local place = CFrame.Angles(0, 2 * math.pi * i / 8, 0) * CFrame.new(0, 0.05, -(TABLE - 2.4))
		table.insert(marks, block(v3(if i % 2 == 0 then 7 else 2, 0.3, 1.6), place, DARK))
		table.insert(places, place)
	end

	-- A holder that nobody sees, with a light that shines from `from` on `to`.
	local function shine(from: Vector3, to: Vector3, color: Color3, brightness: number, angle: number): SpotLight
		local holder = block(Vector3.one, CFrame.lookAt(from, to), DEEP)
		holder.Transparency = 1
		holder.CastShadow = false
		local lamp = Instance.new("SpotLight")
		lamp.Face = Enum.NormalId.Front
		lamp.Color = color
		lamp.Brightness = brightness
		lamp.Angle = angle
		lamp.Range = 120
		lamp.Parent = holder
		return lamp
	end
	-- Weak and nearly white: the sun shines in here too, and with more the armour loses its own colours.
	shine(v3(-30, 58, -56), v3(0, 20, 0), rgb(255, 246, 235), 0.6, 60).Shadows = true
	shine(v3(44, 20, -52), v3(0, 22, 0), rgb(190, 205, 255), 0.25, 70)
	-- From behind in the colour of the robot: it draws the outline against the dark.
	for _, x in { -40, 40 } do
		table.insert(lamps, shine(v3(x, 40, 40), v3(0, 24, 0), SLEEP, 0.6, 60))
	end
	table.insert(lamps, shine(v3(0, 1, -30), v3(0, 16, 0), SLEEP, 0.08, 90))

	folder.Parent = parent
	return setmetatable(
		{
			at = at,
			folder = folder,
			glowing = glowing,
			lamps = lamps,
			marks = marks,
			places = places,
			shown = nil :: Shown?,
			warmed = {},
			stored = 0,
			color = SLEEP,
			wanted = SLEEP,
			flash = 0,
			angle = START_ANGLE,
			spin = TURN,
			held = false,
		} :: Data,
		Stage
	)
end

-- It is only a picture of a mech: without its tags nothing else on this client takes care of it.
local function picture(template: Model): Model
	local model = template:Clone()
	for _, tag in model:GetTags() do
		model:RemoveTag(tag)
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
		end
	end
	return model
end

-- A client loads a mesh when it has to draw it, piece by piece for up to three seconds, and the table looked empty so
-- long. One copy of every robot stands behind the back wall, where nobody sees it, and is loaded there.
-- (ContentProvider:PreloadAsync does nothing for meshes made by code; tried on 2026-12-25.)
-- The pictures of the paints are loaded the same way: for a second a robot was pale all over when its paint was new here.
-- One small piece of the robot wears each of them back there.
function Stage.warm(self: Stage, robot: Robots.Robot, template: Model)
	if self.warmed[robot.id] then
		return
	end
	self.warmed[robot.id] = true
	local index = table.find(Robots.list, robot) or 1
	local model = picture(template)
	model:PivotTo(self.at * CFrame.new(((index - 0.5) / #Robots.list - 0.5) * SIDE, 0, BACK + 40))
	model.Parent = self.folder

	local small: MeshPart?
	for _, part in template:GetChildren() do
		if part:IsA("MeshPart") and part:GetAttribute("Painted") then
			small = if small and small.Size.Magnitude <= part.Size.Magnitude then small else part
		end
	end
	for i, paint in Paints.lists[robot.id] do
		local piece = (small :: MeshPart):Clone()
		piece:ClearAllChildren()
		piece.Anchored = true
		piece.CanCollide, piece.CanTouch, piece.CanQuery = false, false, false
		piece.TextureContent = (template :: any).Paints[paint.id].TextureContent
		piece.CFrame = self.at * CFrame.new((i - 3.5) * 6, 8 + 7 * index, BACK + 12)
		piece.Parent = self.folder
	end
end

-- The meshes of the arena are loaded the same way, a small copy of each different one, or a fight on a map that is new here would stand
-- still again and again in its first second. One in every frame; yields.
function Stage.store(self: Stage, model: Instance)
	-- Chosen before the first wait: the arena may lose pieces while this runs.
	local known: { [string]: boolean } = {}
	local parts: { MeshPart } = {}
	for _, part in model:GetDescendants() do
		local name = `{(part.Parent :: Instance).Name}/{part.Name}`
		if part:IsA("MeshPart") and not known[name] then
			known[name] = true
			table.insert(parts, part)
		end
	end
	for _, part in parts do
		local piece = part:Clone()
		piece:ClearAllChildren()
		piece.CanCollide, piece.CanTouch, piece.CanQuery = false, false, false
		piece.CastShadow = false
		piece.Size *= 4 / math.max(part.Size.X, part.Size.Y, part.Size.Z)
		piece.CFrame = self.at
			* CFrame.new((self.stored % 24 - 11.5) * 5, 8 + 5 * math.floor(self.stored / 24), BACK + 60)
		piece.Parent = self.folder
		self.stored += 1
		task.wait()
		if not self.folder.Parent then
			return
		end
	end
end

-- Puts a copy of `template` in this paint on the table; without a template the table stays empty in the robot's colour.
-- `robot` is the painted one (`Robots.painted`).
function Stage.show(self: Stage, robot: Robots.Robot, paint: string, template: Model?)
	if self.shown then
		self.shown.model:Destroy()
		self.shown = nil
	end
	self.wanted = if template then robot.glow else robot.glow:Lerp(SLEEP, 0.6)
	self.flash = if template then 1 else 0
	self.angle, self.spin = START_ANGLE, TURN
	if not template then
		return
	end
	local model = picture(template)
	wear(model, paint)
	local shown: Shown = {
		robot = robot,
		model = model,
		motion = Motion.new(rigOf(robot.id), CFrame.identity, robot),
		apply = Pose.bind(model),
		clock = 0,
		open = 0,
	}
	self.shown = shown
	self:step(0)
	model.Parent = self.folder
end

-- Another paint on the robot that stands there: it goes on with what it does.
function Stage.paint(self: Stage, robot: Robots.Robot, paint: string)
	local shown = self.shown
	if shown then
		wear(shown.model, paint)
		shown.robot = robot
		self.wanted = robot.glow
		self.flash = 1
	end
end

-- One moment of the show. Everything is counted on a mech that stands still; the table turns what comes out.
local function perform(self: Stage, shown: Shown, dt: number): Motion.Pose
	local robot = shown.robot
	local before = shown.clock - FIRST
	shown.clock += dt
	local now = shown.clock - FIRST

	local powerAt = robot.punch.length + BETWEEN
	local cannonAt = powerAt + robot.power.length + REST
	local closeAt = cannonAt + Pilot.OPEN / robot.opening + HOLD
	local doneAt = closeAt + Pilot.OPEN / (robot.opening * CLOSING) + PAUSE

	-- The hangar flares up with every hit.
	for _, hit in robot.punch.hits do
		if before < hit and now >= hit then
			self.flash = 0.8
		end
	end
	if before < powerAt + robot.power.release and now >= powerAt + robot.power.release then
		self.flash = 1.4
	end

	if now >= cannonAt and now < closeAt then
		shown.open = math.min(shown.open + dt * robot.opening, Pilot.OPEN)
	else
		shown.open = math.max(shown.open - dt * robot.opening * CLOSING, 0)
	end
	if now >= doneAt then
		shown.clock = 0
	end

	return shown.motion:step(dt, {
		root = CFrame.identity,
		velocity = Vector3.zero,
		turn = 0,
		open = shown.open,
		target = nil,
		charge = 0,
		punch = if now >= 0 and now < robot.punch.length then now else nil,
		power = if now >= powerAt and now < powerAt + robot.power.length then now - powerAt else nil,
	})
end

-- Call it before the physics step.
function Stage.step(self: Stage, dt: number)
	if not self.held then
		self.spin += (TURN - self.spin) * (1 - math.exp(-dt * DRAG_FADE))
		self.angle += self.spin * dt
	end
	local turned = CFrame.Angles(0, self.angle, 0)
	local frames = table.create(#self.places)
	for i, place in self.places do
		frames[i] = self.at * turned * place
	end
	workspace:BulkMoveTo(self.marks, frames, Enum.BulkMoveMode.FireCFrameChanged)

	local shown = self.shown
	if shown then
		-- After a freeze: several short steps, or the springs would jump.
		local steps = math.clamp(math.ceil(dt / LONGEST_STEP), 1, MOST_STEPS)
		local pose: Motion.Pose
		for _ = 1, steps do
			pose = perform(self, shown, math.min(dt / steps, LONGEST_STEP))
		end
		local ground = Pose.scaled(self.at * turned, 1 / shown.robot.scale)
		shown.apply({ hips = ground * pose.hips, joints = pose.joints })
	end

	self.flash *= math.exp(-dt * 4)
	local color = self.color:Lerp(self.wanted, 1 - math.exp(-dt * 7))
	self.color = color
	-- Full colours would drown the robot in light.
	local bright = SLEEP:Lerp(color, CALM):Lerp(Color3.new(1, 1, 1), math.clamp(self.flash * 0.4, 0, 1))
	for _, part in self.glowing do
		part.Color = Glow.robot(bright)
	end
	for _, lamp in self.lamps do
		lamp.Color = color
	end
end

-- Turns the table by hand, in radians. `dt` is the time since the last call: letting go keeps that speed for a moment.
function Stage.drag(self: Stage, by: number, dt: number)
	self.held = true
	self.angle += by
	self.spin = self.spin * 0.6 + math.clamp(by / math.max(dt, 1 / 240), -9, 9) * 0.4
end

function Stage.release(self: Stage)
	self.held = false
end

-- Where the camera stands on a screen of this size, and its field of view. The robot is to be `across` (a share of the
-- screen, from the left) with `free` to each side: the camera looks straight ahead and stands beside the robot.
function Stage.view(self: Stage, screen: Vector2, across: number, free: number): (CFrame, number)
	local aspect = screen.X / math.max(screen.Y, 1)
	local height = math.max(SEEN_HEIGHT, SEEN_WIDTH / (2 * free * aspect))
	local distance = math.min(height / (2 * math.tan(math.rad(FOV / 2))), FARTHEST)
	height = 2 * distance * math.tan(math.rad(FOV / 2))
	-- To the right on the screen is -X here.
	local place = v3(-(0.5 - across) * height * aspect, MIDDLE - (0.5 - DOWN) * height, -distance)
	return self.at * CFrame.lookAlong(place, Vector3.zAxis), FOV
end

function Stage.destroy(self: Stage)
	self.shown = nil
	self.folder:Destroy()
end

return Stage
