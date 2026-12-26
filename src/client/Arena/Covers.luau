--!strict
-- The covers on this client, made for the map of the fight it sees. What client/Seen writes in the attributes of each comes from the
-- server: `Health` 0 to 1, `Standing`, and `From`, where the last hit came from. Here a hit throws a plate off, the last one blows it
-- to pieces, and later it comes out of the floor again.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Arena = Shared:WaitForChild("Arena")
local Maps = require(Arena:WaitForChild("Maps"))
local Plan = require(Arena:WaitForChild("Plan"))
local Themes = require(Arena:WaitForChild("Themes"))
local Mech = Shared:WaitForChild("Mech")
local Burst = require(Mech:WaitForChild("Burst"))
local Field = require(Mech:WaitForChild("Field"))
local Glow = require(Mech:WaitForChild("Glow"))
local Shake = require(Mech:WaitForChild("Shake"))
local Sounds = require(Mech:WaitForChild("Sounds"))
local Story = require(script.Parent:WaitForChild("Story"))

local Covers = {}

-- A plate or the core. A flying plate has its own place, speed and tilt (`angle` 0 is upright, it falls outwards).
type Piece = {
	parts: { BasePart },
	-- Of each part, in the frame of the piece.
	inside: { CFrame },
	-- Upright in its place, looking away from the pillar.
	rest: CFrame,
	state: "up" | "flying" | "going" | "gone" | "rising",
	age: number,
	position: Vector3,
	velocity: Vector3,
	angle: number,
	turning: number,
	yaw: number,
}
type Cover = {
	model: Model,
	center: Vector3,
	radius: number,
	colors: typeof(Themes.City.cover),
	plates: { Piece },
	core: Piece,
	glows: { BasePart },
	flash: number,
	heat: number,
	painted: number,
	voices: { [string]: Sounds.Voice },
	-- The next change is another fight, not something that happens.
	quiet: boolean,
}

local FLAT = Vector3.new(1, 0, 1)
local PARKED = CFrame.new(0, 20000, 0)
local WHITE = Color3.new(1, 1, 1)
local GRAVITY = 95
-- A plate lies so long, then sinks into the floor; half of its height and of its thickness.
local LIES, SINKS = 2.6, 1.1
local HALF_HIGH, HALF_THICK = Plan.COVER_HEIGHT / 2 - 1.4, 0.9
local RISE, DEEP = 1.25, Plan.COVER_HEIGHT + 3

local all: { Cover } = {}
local moved: { BasePart } = {}
local frames: { CFrame } = {}

-- Only while `update` runs: it moves all of them at once.
local function put(piece: Piece, frame: CFrame)
	for i, part in piece.parts do
		table.insert(moved, part)
		table.insert(frames, frame * piece.inside[i])
	end
end

local function movePiece(piece: Piece, dt: number)
	piece.age += dt
	if piece.state == "going" then
		piece.state = "gone"
		put(piece, PARKED)
	elseif piece.state == "rising" then
		local t = math.min(piece.age / RISE, 1)
		put(piece, piece.rest - Vector3.yAxis * (DEEP * (1 - t) ^ 3))
		if t >= 1 then
			piece.state = "up"
		end
	elseif piece.state == "flying" then
		piece.velocity -= Vector3.yAxis * (GRAVITY * dt)
		piece.position += piece.velocity * dt
		piece.angle += piece.turning * dt
		local floor = piece.rest.Y
			- HALF_HIGH
			+ HALF_HIGH * math.abs(math.cos(piece.angle))
			+ HALF_THICK * math.abs(math.sin(piece.angle))
		if piece.position.Y <= floor then
			piece.position = Vector3.new(piece.position.X, floor, piece.position.Z)
			piece.velocity *= Vector3.new(
				math.exp(-3.5 * dt),
				if piece.velocity.Y < -30 then -0.25 else 0,
				math.exp(-3.5 * dt)
			)
			-- It falls on its nearest flat side.
			local flat = (math.floor(piece.angle / math.pi) + 0.5) * math.pi
			local away = flat - piece.angle
			piece.turning += (away * 17 - piece.turning * 4) * dt
		end
		local sunk = math.max(piece.age - LIES, 0) / SINKS
		if sunk >= 1 then
			piece.state = "gone"
			put(piece, PARKED)
			return
		end
		put(
			piece,
			CFrame.new(piece.position - Vector3.yAxis * (3 * sunk * sunk))
				* CFrame.Angles(0, piece.yaw * math.min(piece.age, 1), 0)
				* piece.rest.Rotation
				* CFrame.Angles(-piece.angle, 0, 0)
		)
	end
end

local function between(low: number, high: number): number
	return low + math.random() * (high - low)
end

local function throw(piece: Piece, speed: number, lift: number)
	piece.state, piece.age = "flying", 0
	piece.position = piece.rest.Position
	piece.velocity = piece.rest.LookVector * (speed * between(0.85, 1.2)) + Vector3.yAxis * (lift * between(0.8, 1.2))
	piece.angle, piece.turning = 0, between(0.9, 1.5) * (1 + lift / 14)
	piece.yaw = between(-0.5, 0.5)
end

local function rise(piece: Piece)
	piece.state, piece.age = "rising", 0
end

local function debris(cover: Cover, way: Vector3, count: number, speed: number)
	local floor = cover.center.Y
	for _ = 1, count do
		local side = Vector3.new(between(-1, 1), between(0.2, 1.3), between(-1, 1)) * speed
		Burst.chunk(
			cover.center + Vector3.yAxis * between(6, 24) + way * cover.radius,
			side + way * speed * 0.7,
			between(0.4, 1.3),
			between(1, 1.9),
			floor,
			if math.random() < 0.3 then cover.colors.light else cover.colors.splinter
		)
	end
end

local function explode(cover: Cover)
	local center = cover.center
	for _, plate in cover.plates do
		if plate.state == "up" or plate.state == "rising" then
			throw(plate, 42, 30)
		end
	end
	cover.core.state = "going"
	debris(cover, Vector3.zero, 26, 34)
	for i = 1, 3 do
		Burst.ring(
			CFrame.new(center + Vector3.yAxis * (2 + 8 * (i - 1))),
			3,
			30 - 5 * i,
			0.35 + 0.1 * i,
			cover.colors.light
		)
	end
	for _ = 1, 16 do
		local out = Vector3.new(between(-1, 1), between(0, 1), between(-1, 1))
		Burst.puff(center + Vector3.yAxis * between(3, 22), out * 34, between(3, 5.5), between(0.6, 1.1))
	end
	Burst.sparks(center + Vector3.yAxis * 12, Vector3.yAxis * 0.4, 40, 95, 1, center.Y, cover.colors.spark)
	Sounds.play(cover.voices.CoverBreak)
	Shake.hit(center, 0.8, 190)
end

-- As it is in another fight, at once.
local function snap(cover: Cover, health: number, standing: boolean)
	local left = if standing then math.ceil(health * #cover.plates - 0.001) else 0
	for i, plate in cover.plates do
		plate.state, plate.age = if i <= left then "rising" else "going", RISE
	end
	cover.core.state, cover.core.age = if standing then "rising" else "going", RISE
	cover.flash = 0
end

-- After every change on the server, once for all attributes of that moment.
local function apply(cover: Cover)
	local model = cover.model
	local health, standing = model:GetAttribute("Health") :: number, model:GetAttribute("Standing") == true
	local core = cover.core
	local wasUp = core.state ~= "gone" and core.state ~= "going"
	cover.heat = 1 - health
	if cover.quiet then
		cover.quiet = false
		snap(cover, health, standing)
		return
	end
	if wasUp and not standing then
		explode(cover)
		for _, side in { -1, 1 } do
			Story.tell("cover", side, 1)
		end
		return
	elseif standing and not wasUp then
		rise(core)
		for _, plate in cover.plates do
			rise(plate)
		end
		return
	elseif not standing then
		return
	end

	local up: { Piece } = {}
	for _, plate in cover.plates do
		if plate.state == "up" or plate.state == "rising" then
			table.insert(up, plate)
		end
	end
	local wanted = math.ceil(health * #cover.plates - 0.001)
	if #up < wanted then
		-- A new round: the missing plates come back.
		for _, plate in cover.plates do
			if plate.state ~= "up" and plate.state ~= "rising" then
				rise(plate)
			end
		end
		return
	end
	local from = model:GetAttribute("From") :: Vector3?
	local way = if from then (from - cover.center) * FLAT else Vector3.xAxis
	way = if way.Magnitude > 0.1 then way.Unit else Vector3.xAxis
	if #up > wanted then
		table.sort(up, function(a, b)
			return a.rest.LookVector:Dot(way) > b.rest.LookVector:Dot(way)
		end)
		for i = 1, #up - wanted do
			throw(up[i], 15, 9)
		end
	end
	debris(cover, way, 7, 20)
	Burst.sparks(
		cover.center + Vector3.yAxis * 14 + way * cover.radius,
		way,
		14,
		70,
		0.8,
		cover.center.Y,
		cover.colors.spark
	)
	cover.flash = 1
	Sounds.play(cover.voices.CoverHit)
	for _, side in { -1, 1 } do
		Story.tell("cover", side, 0.3)
	end
end

local function update(dt: number)
	table.clear(moved)
	table.clear(frames)
	for _, cover in all do
		movePiece(cover.core, dt)
		for _, plate in cover.plates do
			movePiece(plate, dt)
		end
		cover.flash = math.max(cover.flash - dt * 3.5, 0)
		-- The energy inside changes its colour while it breaks.
		local tone = math.round((cover.heat + 4 * cover.flash) * 20)
		if tone ~= cover.painted then
			cover.painted = tone
			local color = cover.colors.light
				:Lerp(cover.colors.hot, math.clamp(cover.heat * 1.15, 0, 1))
				:Lerp(WHITE, 0.8 * cover.flash)
			for _, part in cover.glows do
				part.Color = Glow.arena(color)
			end
		end
	end
	if #moved > 0 then
		workspace:BulkMoveTo(moved, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

local function piece(look: Model, name: string, center: Vector3): Piece
	local parts: { BasePart }, inside: { CFrame } = {}, {}
	for _, part in look:GetChildren() do
		if part:IsA("BasePart") and string.match(part.Name, "^(%w+)_") == name then
			table.insert(parts, part)
		end
	end
	local body = look:FindFirstChild(name .. "_paint") :: BasePart
	local out = (body.Position - center) * FLAT
	local middle = Vector3.new(body.Position.X, center.Y + HALF_HIGH, body.Position.Z)
	local rest = CFrame.lookAlong(middle, if out.Magnitude > 1 then out.Unit else Vector3.zAxis)
	for i, part in parts do
		inside[i] = rest:ToObjectSpace(part.CFrame)
	end
	return {
		parts = parts,
		inside = inside,
		rest = rest,
		state = "up",
		age = 0,
		position = middle,
		velocity = Vector3.zero,
		angle = 0,
		turning = 0,
		yaw = 0,
	}
end

-- Brings the cover `model` to life with a copy of the template of its map.
local function add(model: Model, template: Model, colors: typeof(Themes.City.cover))
	local look = template:Clone()
	look.Name = "Look"
	look:PivotTo(model.WorldPivot)
	look.Parent = model
	local center = model.WorldPivot.Position
	local plates = {}
	for i = 1, Plan.COVER_PLATES do
		plates[i] = piece(look, `plate{i}`, center)
	end
	local glows = {}
	for _, part in look:GetChildren() do
		if part:IsA("BasePart") and string.find(part.Name, "_glow$") then
			table.insert(glows, part)
		end
	end
	local base = look:WaitForChild("base_paint") :: BasePart
	local voices = {}
	for _, name in { "CoverHit", "CoverBreak" } do
		voices[name] = Sounds.voice(name, base)
	end
	local cover: Cover = {
		model = model,
		center = center,
		radius = model:GetAttribute("Radius") :: number,
		colors = colors,
		plates = plates,
		core = piece(look, "core", center),
		glows = glows,
		flash = 0,
		heat = 0,
		painted = -1,
		voices = voices,
		quiet = false,
	}
	table.insert(all, cover)

	local waiting = false
	local function changed()
		if not waiting then
			waiting = true
			task.defer(function()
				waiting = false
				apply(cover)
			end)
		end
	end
	model:GetAttributeChangedSignal("Quiet"):Connect(function()
		cover.quiet = true
		changed()
	end)
	model:GetAttributeChangedSignal("Health"):Connect(changed)
	model:GetAttributeChangedSignal("Standing"):Connect(changed)
	if model:GetAttribute("Health") ~= 1 or not model:GetAttribute("Standing") then
		changed()
	end
end

function Covers.start()
	Burst.prepare()
	RunService.PreRender:Connect(update)
end

-- The covers of the map that are there now: the rules need them at once, their look comes when the models of the map are here.
local models: { Model } = {}

-- Takes the covers of the map before away and puts those of `map` into the arena, `at` its frame.
function Covers.map(map: Maps.Map, at: CFrame)
	table.clear(all)
	for _, model in models do
		model:Destroy()
	end
	table.clear(models)
	for i, spot in map.covers do
		local model = Instance.new("Model")
		model.Name = `Cover{i}`
		model.WorldPivot = at * CFrame.new(spot)
		model:SetAttribute("Radius", map.radius)
		model:SetAttribute("Health", 1)
		model:SetAttribute("Standing", true)
		-- What a player on foot can't walk through: an upright cylinder, its axis is the X of the part.
		local solid = Instance.new("Part")
		solid.Name = "Solid"
		solid.Anchored, solid.CanTouch, solid.CastShadow = true, false, false
		solid.Transparency = 1
		solid.Shape = Enum.PartType.Cylinder
		solid.Size = Vector3.new(Plan.COVER_HEIGHT, 2 * map.radius, 2 * map.radius)
		solid.CFrame = model.WorldPivot * CFrame.new(0, Plan.COVER_HEIGHT / 2, 0) * CFrame.Angles(0, 0, math.pi / 2)
		solid.Parent = model
		models[i] = model
		model.Parent = workspace
		CollectionService:AddTag(model, Field.TAG)
	end
end

-- Their look, a copy of `template` for each.
function Covers.look(id: string, template: Model)
	for _, model in models do
		add(model, template, Themes[id].cover)
	end
end

return Covers
