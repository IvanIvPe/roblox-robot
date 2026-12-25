--!strict
-- What one mech does to the world around it on this client: light, dust, sparks, electricity, smoke, sound and shaking, and what its
-- power looks like. Puppet says when.

local Burst = require(script.Parent.Burst)
local Fight = require(script.Parent.Fight)
local Glow = require(script.Parent.Glow)
local Palette = require(script.Parent.Palette)
local Robots = require(script.Parent.Robots)
local Shake = require(script.Parent.Shake)
local Sounds = require(script.Parent.Sounds)

local Effects = {}
Effects.__index = Effects

export type Fired = { at: number, target: Vector3, flight: number }
-- `body` is where the mech is that it hits, if it hits one.
type Flight = { from: Vector3, to: Vector3, start: number, length: number, body: (() -> Vector3)? }
type Data = {
	model: Model,
	robot: Robots.Robot,
	muzzle: BasePart,
	intake: BasePart,
	feet: { [string]: BasePart },
	-- Lights of the cannon from the back to the front, then the shield, then all others.
	glows: { { BasePart } },
	lit: { number },
	-- The lights go out when it falls: 1 is on.
	power: number,
	shown: number,
	tinted: number,
	on: boolean,
	shield: number,
	guarding: boolean,
	heat: number,
	core: BasePart,
	coreSize: Vector3,
	bolt: BasePart,
	boltSize: Vector3,
	streak: Trail,
	marker: BasePart,
	focus: Part,
	motes: ParticleEmitter,
	-- Sparks of energy: out of the mouth, and to all sides where the bolt hits.
	blast: ParticleEmitter,
	burst: ParticleEmitter,
	trail: ParticleEmitter,
	flakes: ParticleEmitter,
	-- One big star of light for a moment: where a bolt or a punch hits, and at the muzzle.
	stars: { hit: ParticleEmitter, spark: ParticleEmitter, muzzle: ParticleEmitter },
	-- The joints where a nearly broken mech throws sparks, and when it does so again.
	joints: { BasePart },
	hurtShare: number,
	nextSpark: number,
	nextArc: number,
	turn: number,
	vent: ParticleEmitter,
	-- On the body: where it was hit, and out of the back when it is nearly broken.
	sparks: ParticleEmitter,
	sparkPlace: Part,
	sparkLight: PointLight,
	smoke: ParticleEmitter,
	light: PointLight,
	hitLight: PointLight,
	hitPlace: Part,
	flight: Flight?,
	flash: number,
	hitFlash: number,
	sparkFlash: number,
	spin: number,
	voices: { [string]: Sounds.Voice },
	-- The power: energy that gathers around the chest, then fire, the streaks of a dash, or the dome of the fortress.
	chest: BasePart,
	chestMiddle: Vector3,
	aura: Part,
	auraIn: ParticleEmitter,
	auraLight: PointLight,
	inferno: ParticleEmitter,
	streaks: { Trail },
	-- The jets of a boost, and whether they burn.
	jets: Part,
	jetFires: { ParticleEmitter },
	jetFlames: { BasePart },
	-- 1 when they start, then less and less.
	thrust: number,
	jetLight: PointLight,
	boosting: boolean,
	dome: Part,
	gathering: boolean,
	gathered: number,
	breathing: boolean,
	sinceShake: number,
	fortress: number,
	-- What hits left on it: how frozen it looks, 0 to 1, and whether it burns.
	cold: number,
	mist: ParticleEmitter,
	flames: { ParticleEmitter },
	burning: boolean,
	-- The trails of the weapons, right and left, and whether they are drawn.
	cuts: { Trail },
	cutting: { boolean },
	things: { Instance },
}
export type Effects = typeof(setmetatable({} :: Data, Effects))

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"
local WHITE = Color3.new(1, 1, 1)
local DARK = Color3.fromRGB(26, 28, 36)
local ICE = Color3.fromRGB(170, 236, 255)
-- Sparks of metal.
local METAL = Color3.fromRGB(255, 124, 28)
local HOT = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 246, 200)),
	ColorSequenceKeypoint.new(0.35, Color3.fromRGB(255, 160, 40)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 30, 10)),
})
-- The nozzles of the jets, seen along the jet: how high they are and how far from the body, and the length of the flames.
local JETS = { Vector3.new(4.2, 5, 0), Vector3.new(-4.2, 5, 0), Vector3.new(3.4, -8, 0), Vector3.new(-3.4, -8, 0) }
local JETS_UP, JETS_OUT, JET, JET_LENGTH = 14, 6.5, 1.15, 13
-- How many of the streaks a boost has.
local BOOST_STREAKS = 4
local DOME = 48
local SHIELD, REST = 5, 6
local POWER_OFF, POWER_ON = 0.9, 1.3
local PARKED = CFrame.new(0, 20000, 0)
-- The ball of energy in front of the muzzle, and the bolt: radius and length.
local CORE, BOLT, BOLT_LENGTH = 1.9, 1.7, 26

local function emitter(parent: Instance, texture: string, set: (ParticleEmitter) -> ()): ParticleEmitter
	local particles = Instance.new("ParticleEmitter")
	particles.Texture = texture
	particles.Enabled = false
	particles.Color = ColorSequence.new(Palette.Frost.snow)
	particles.LightInfluence = 0.15
	set(particles)
	particles.Parent = parent
	return particles
end

local function holder(name: string, size: number): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	part.Transparency = 1
	part.Size = Vector3.one * size
	part.CFrame = PARKED
	part.Parent = workspace
	return part
end

-- Yields until the pieces and the snow are here.
function Effects.new(model: Model): Effects
	Burst.prepare()
	local robot = Robots.of(model)
	local size = robot.scale
	local function piece(name: string): BasePart
		return model:WaitForChild(name) :: BasePart
	end

	local glows: { { BasePart } } =
		{ {}, { piece("Barrel1_glow") }, { piece("Barrel2_glow") }, { piece("Muzzle_glow") } }
	table.insert(glows[1], piece("ForearmR_glow"))
	for row = 1, 4 do
		for _, letter in { "A", "B", "C" } do
			local glow = model:FindFirstChild(`Plate{row}{letter}_glow`)
			if glow then
				table.insert(glows[1], glow :: BasePart)
			end
		end
		table.insert(glows[4], piece(`Flap{row}_glow`))
	end
	glows[SHIELD] = { piece("Plough_glow") }
	glows[REST] = {}
	local cannon: { [Instance]: boolean } = {}
	for _, group in glows do
		for _, glow in group do
			cannon[glow] = true
		end
	end
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and not cannon[part] and string.find(part.Name, "_glow$") then
			table.insert(glows[REST], part)
		end
	end

	local muzzle, intake = piece("Muzzle"), piece("Intake")
	local focus, hitPlace, sparkPlace = holder("MechFocus", 9), holder("MechHit", 1), holder("MechSparks", 2)
	local snow = (game:GetService("ReplicatedStorage") :: any).MechTemplates
	local core = snow.Core.glow:Clone() :: BasePart
	local bolt = snow.Bolt.glow:Clone() :: BasePart
	local marker = snow.Ring.glow:Clone() :: BasePart
	marker.Color = Glow.robot(robot.glow)
	local energyColor = Glow.robot(robot.glow:Lerp(WHITE, 0.4), 1)
	core.Color, bolt.Color = energyColor, energyColor
	for _, part in { core, bolt, marker } do
		part.CastShadow = false
		part.CFrame = PARKED
		part.Parent = workspace
	end

	local aura = holder("MechAura", 26 * size)
	local auraIn = emitter(aura, SPARK, function(p)
		p.Shape = Enum.ParticleEmitterShape.Sphere
		p.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
		p.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		p.Speed = NumberRange.new(26 * size, 32 * size)
		p.Lifetime = NumberRange.new(0.3, 0.42)
		p.Rate = 160
		p.Orientation = Enum.ParticleOrientation.VelocityParallel
		p.Squash = NumberSequence.new(1.6)
		p.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.4, 2),
			NumberSequenceKeypoint.new(1, 0.4),
		})
		p.Color = ColorSequence.new(robot.glow, WHITE)
		p.LightEmission = 1
		p.LockedToPart = true
	end)
	local mouthOfFire = Instance.new("Attachment")
	mouthOfFire.Parent = aura
	local inferno = emitter(mouthOfFire, FIRE, function(p)
		local reach = robot.power.reach
		p.EmissionDirection = Enum.NormalId.Front
		p.SpreadAngle = Vector2.new(11, 11)
		p.Rate = 150
		p.Lifetime = NumberRange.new(0.45, 0.62)
		p.Speed = NumberRange.new(reach * 1.75, reach * 2)
		p.Drag = 0.8
		p.Rotation = NumberRange.new(0, 360)
		p.RotSpeed = NumberRange.new(-160, 160)
		p.Size = NumberSequence.new(3.5, 13)
		p.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.1),
			NumberSequenceKeypoint.new(0.7, 0.35),
			NumberSequenceKeypoint.new(1, 1),
		})
		p.Color = HOT
		p.LightEmission = 0.85
		p.LightInfluence = 0
	end)
	local chest = piece("Chest")
	-- The middle of the part, seen from the joint of the piece.
	local middle = (chest:WaitForChild("Joint") :: Motor6D).C1.Position * -1
	local mist = emitter(chest, SMOKE, function(p)
		p.Shape = Enum.ParticleEmitterShape.Box
		p.Rate = 26
		p.Lifetime = NumberRange.new(0.8, 1.5)
		p.Speed = NumberRange.new(1, 4)
		p.Acceleration = Vector3.new(0, -7, 0)
		p.Rotation = NumberRange.new(0, 360)
		p.Size = NumberSequence.new(3, 8)
		p.Transparency = NumberSequence.new(0.55, 1)
		p.Color = ColorSequence.new(ICE)
		p.LightEmission = 0.3
	end)
	local flames = {}
	for i, name in { "Chest", "ShoulderR", "ShoulderL", "Backpack" } do
		flames[i] = emitter(piece(name), FIRE, function(p)
			p.Shape = Enum.ParticleEmitterShape.Box
			p.EmissionDirection = Enum.NormalId.Top
			p.Rate = 22
			p.Lifetime = NumberRange.new(0.4, 0.8)
			p.Speed = NumberRange.new(6, 13)
			p.Acceleration = Vector3.new(0, 12, 0)
			p.Rotation = NumberRange.new(0, 360)
			p.Size = NumberSequence.new(4.2, 0.6)
			p.Transparency = NumberSequence.new(0.15, 1)
			p.Color = HOT
			p.LightEmission = 0.9
			p.LightInfluence = 0
		end)
	end

	-- A ribbon behind a part, between two places on it.
	local function ribbon(part: BasePart, from: Vector3, to: Vector3, life: number): Trail
		local trail = Instance.new("Trail")
		local tips = {}
		for i, place in { from, to } do
			local attachment = Instance.new("Attachment")
			attachment.Position = place
			attachment.Parent = part
			tips[i] = attachment
		end
		trail.Attachment0, trail.Attachment1 = tips[1], tips[2]
		trail.Lifetime = life
		trail.LightEmission, trail.LightInfluence = 1, 0
		trail.Color = ColorSequence.new(robot.glow:Lerp(WHITE, 0.6), robot.glow)
		trail.Transparency = NumberSequence.new(0.25, 1)
		trail.Enabled = false
		trail.Parent = part
		return trail
	end
	-- For the boost of every robot, and more of them for a power that dashes.
	local streaks = {}
	for i, name in { "ShoulderR", "ShoulderL", "ShinR", "ShinL", "Chest", "Head", "HandL" } do
		if i > BOOST_STREAKS and robot.power.kind ~= "dash" then
			break
		end
		local streak = ribbon(piece(name), Vector3.yAxis * 1.4, Vector3.yAxis * -1.4, 0.38)
		streak.FaceCamera = true
		streak.WidthScale = NumberSequence.new(1, 0.1)
		streaks[i] = streak
	end
	-- Four jets on the side that it comes from: two at the back, two at the calves. They blow along -Z of the part.
	local jets = holder("MechJets", 1)
	local jetFires, jetFlames = {}, {}
	for i, place in JETS do
		local flame = snow.Bolt.glow:Clone() :: BasePart
		flame.Color = energyColor
		flame.CastShadow = false
		flame.CFrame = PARKED
		flame.Parent = workspace
		jetFlames[i] = flame
		local nozzle = Instance.new("Attachment")
		nozzle.Position = place * size
		nozzle.Parent = jets
		jetFires[i] = emitter(nozzle, FIRE, function(p)
			p.EmissionDirection = Enum.NormalId.Front
			p.SpreadAngle = Vector2.new(7, 7)
			p.Rate = 110
			p.Lifetime = NumberRange.new(0.14, 0.3)
			p.Speed = NumberRange.new(20, 45)
			p.Rotation = NumberRange.new(0, 360)
			p.Size = NumberSequence.new(4.4 * size, 0.6)
			p.Transparency = NumberSequence.new(0.2, 1)
			p.Color = ColorSequence.new(robot.glow:Lerp(WHITE, 0.6), robot.glow)
			p.LightEmission = 0.8
			p.LightInfluence = 0
		end)
	end
	local cuts = {}
	if robot.punch.style ~= "thrust" then
		for _, name in { "Drill1", "BladeL" } do
			local part = model:FindFirstChild(name) :: BasePart?
			if part then
				-- The outer half of the weapon.
				local half = part.Size.Y / 2
				table.insert(cuts, ribbon(part, Vector3.yAxis * (half * 0.1), Vector3.yAxis * -half, 0.2))
			end
		end
	end

	local dome = holder("MechDome", 1)
	dome.Shape = Enum.PartType.Ball
	dome.Material = Enum.Material.ForceField
	dome.Color = robot.glow
	dome.CastShadow = false

	local motes = emitter(focus, SPARK, function(p)
		p.Shape = Enum.ParticleEmitterShape.Sphere
		p.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
		p.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		p.Speed = NumberRange.new(11, 14)
		p.Lifetime = NumberRange.new(0.28, 0.36)
		p.Rate = 130
		p.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.4, 0.9),
			NumberSequenceKeypoint.new(1, 0.2),
		})
		p.Color = ColorSequence.new(robot.glow, WHITE)
		p.LightEmission = 0.8
		p.LockedToPart = true
	end)
	local function energy(parent: Instance, spread: number): ParticleEmitter
		return emitter(parent, SPARK, function(p)
			p.EmissionDirection = Enum.NormalId.Front
			p.SpreadAngle = Vector2.new(spread, spread)
			p.Lifetime = NumberRange.new(0.2, 0.55)
			p.Speed = NumberRange.new(35, 130)
			p.Drag = 5
			p.Orientation = Enum.ParticleOrientation.VelocityParallel
			p.Squash = NumberSequence.new(2)
			p.Size = NumberSequence.new(2.4, 0)
			p.Color = ColorSequence.new(WHITE, robot.glow)
			p.LightEmission = 1
			p.LightInfluence = 0
		end)
	end
	local blast, burst = energy(focus, 34), energy(hitPlace, 180)
	local trail = emitter(bolt, SPARK, function(p)
		p.Rate = 260
		p.Lifetime = NumberRange.new(0.25, 0.6)
		p.Speed = NumberRange.new(2, 12)
		p.SpreadAngle = Vector2.new(180, 180)
		p.Rotation = NumberRange.new(0, 360)
		p.Size = NumberSequence.new(1.6, 0)
		p.Color = ColorSequence.new(WHITE, robot.glow)
		p.LightEmission = 0.9
	end)
	local streak = Instance.new("Trail")
	local ends = {}
	for i, y in { 1.1, -1.1 } do
		local attachment = Instance.new("Attachment")
		attachment.Position = Vector3.new(0, y, 0)
		attachment.Parent = bolt
		ends[i] = attachment
	end
	streak.Attachment0, streak.Attachment1 = ends[1], ends[2]
	streak.FaceCamera = true
	streak.Lifetime = 0.28
	streak.LightEmission, streak.LightInfluence = 1, 0
	streak.Color = ColorSequence.new(robot.glow:Lerp(WHITE, 0.5), robot.glow)
	streak.Transparency = NumberSequence.new(0.1, 1)
	streak.WidthScale = NumberSequence.new(1, 0.2)
	streak.Enabled = false
	streak.Parent = bolt
	local flakes = emitter(hitPlace, SPARK, function(p)
		p.Lifetime = NumberRange.new(1.4, 2.6)
		p.Speed = NumberRange.new(25, 60)
		p.Drag = 2.4
		p.Acceleration = Vector3.new(0, -14, 0)
		p.SpreadAngle = Vector2.new(75, 75)
		p.EmissionDirection = Enum.NormalId.Top
		p.Size = NumberSequence.new(1.1, 0.3)
		p.Color = ColorSequence.new(robot.snow)
		p.Transparency = NumberSequence.new(0, 1)
		p.LightEmission = 0.5
	end)
	local vent = emitter(intake, SMOKE, function(p)
		p.EmissionDirection = Enum.NormalId.Top
		p.Rate = 45
		p.Lifetime = NumberRange.new(0.5, 1)
		p.Speed = NumberRange.new(9, 16)
		p.Drag = 2
		p.Acceleration = Vector3.new(0, 7, 0)
		p.SpreadAngle = Vector2.new(22, 22)
		p.Rotation = NumberRange.new(0, 360)
		p.Size = NumberSequence.new(1.4, 4.5)
		p.Transparency = NumberSequence.new(0.45, 1)
	end)

	local sparks = emitter(sparkPlace, SPARK, function(p)
		p.EmissionDirection = Enum.NormalId.Front
		p.SpreadAngle = Vector2.new(80, 80)
		p.Lifetime = NumberRange.new(0.3, 0.85)
		p.Speed = NumberRange.new(30, 95)
		p.Drag = 2.6
		p.Acceleration = Vector3.new(0, -70, 0)
		p.Orientation = Enum.ParticleOrientation.VelocityParallel
		p.Squash = NumberSequence.new(1.6)
		p.Size = NumberSequence.new(1.5, 0.2)
		p.Color = ColorSequence.new(Color3.fromRGB(255, 240, 180), Color3.fromRGB(255, 120, 30))
		p.LightEmission = 1
		p.LightInfluence = 0
	end)
	local smoke = emitter(piece("Backpack"), SMOKE, function(p)
		p.EmissionDirection = Enum.NormalId.Top
		p.Lifetime = NumberRange.new(1.2, 2.2)
		p.Speed = NumberRange.new(5, 10)
		p.Acceleration = Vector3.new(0, 6, 0)
		p.SpreadAngle = Vector2.new(18, 18)
		p.Rotation = NumberRange.new(0, 360)
		p.RotSpeed = NumberRange.new(-40, 40)
		p.Size = NumberSequence.new(2, 8)
		p.Transparency = NumberSequence.new(0.35, 1)
		p.Color = ColorSequence.new(Color3.fromRGB(38, 38, 46), Color3.fromRGB(95, 95, 105))
		p.LightInfluence = 0.6
	end)

	local function star(parent: Instance, big: number, color: Color3): ParticleEmitter
		return emitter(parent, SPARK, function(p)
			p.Lifetime = NumberRange.new(0.1, 0.16)
			p.Speed = NumberRange.new(0)
			p.Rotation = NumberRange.new(0, 360)
			p.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, big * 0.4),
				NumberSequenceKeypoint.new(0.3, big),
				NumberSequenceKeypoint.new(1, 0),
			})
			p.Color = ColorSequence.new(WHITE, color)
			p.LightEmission = 1
			p.LightInfluence = 0
			p.ZOffset = 3
		end)
	end
	local stars = {
		hit = star(hitPlace, 20, robot.glow),
		spark = star(sparkPlace, 14, METAL),
		muzzle = star(focus, 16, robot.glow),
	}
	local joints = {}
	for _, name in { "ShoulderR", "ShoulderL", "Chest", "ShinR", "ShinL", "Backpack" } do
		table.insert(joints, piece(name))
	end

	local function lamp(parent: Instance, range: number): PointLight
		local light = Instance.new("PointLight")
		-- Nearly white: pure ice blue turns the orange armour yellow.
		light.Color = robot.glow:Lerp(WHITE, 0.7)
		light.Range = range
		light.Brightness = 0
		light.Parent = parent
		return light
	end

	local feet = { R = piece("FootR"), L = piece("FootL") }
	local voices = {}
	for name, parent in
		{
			StepR = feet.R,
			StepL = feet.L,
			Open = intake,
			Close = intake,
			Lock = intake,
			Charge = muzzle,
			Crash = hitPlace,
			Boom = chest,
			Drill = muzzle,
			Hit = sparkPlace,
			HitToo = sparkPlace,
			Sparks = sparkPlace,
			Clang = sparkPlace,
			Whoosh = muzzle,
			Slash = muzzle,
			Quake = hitPlace,
			Nova = chest,
			Flame = aura,
			Dash = chest,
			Boost = chest,
			Fortress = chest,
			Zap = hitPlace,
			Burn = chest,
			Off = intake,
			On = intake,
			Guard = chest,
			Slam = sparkPlace,
		} :: { [string]: BasePart }
	do
		voices[name] = Sounds.voice(name, parent)
	end
	voices.Fire = Sounds.voice(`Fire{robot.id}`, muzzle)

	return setmetatable(
		{
			model = model,
			robot = robot,
			muzzle = muzzle,
			intake = intake,
			feet = feet,
			glows = glows,
			lit = { 0, 0, 0, 0, 0, 0 },
			power = 1,
			shown = 1,
			tinted = 0,
			on = true,
			shield = 0,
			guarding = false,
			heat = 0,
			core = core,
			coreSize = core.Size,
			bolt = bolt,
			boltSize = bolt.Size,
			streak = streak,
			marker = marker,
			focus = focus,
			motes = motes,
			blast = blast,
			burst = burst,
			trail = trail,
			flakes = flakes,
			stars = stars,
			joints = joints,
			hurtShare = 0,
			nextSpark = 0,
			nextArc = 0,
			turn = 0,
			vent = vent,
			sparks = sparks,
			sparkPlace = sparkPlace,
			sparkLight = lamp(sparkPlace, 26),
			smoke = smoke,
			light = lamp(muzzle, 40),
			hitLight = lamp(hitPlace, 55),
			hitPlace = hitPlace,
			flight = nil :: Flight?,
			flash = 0,
			hitFlash = 0,
			sparkFlash = 0,
			spin = 0,
			voices = voices,
			chest = chest,
			chestMiddle = middle,
			aura = aura,
			auraIn = auraIn,
			auraLight = lamp(aura, 60),
			inferno = inferno,
			streaks = streaks,
			jets = jets,
			jetFires = jetFires,
			jetFlames = jetFlames,
			thrust = 0,
			jetLight = lamp(jets, 40),
			boosting = false,
			dome = dome,
			gathering = false,
			gathered = 0,
			breathing = false,
			sinceShake = 0,
			fortress = 0,
			cold = 0,
			mist = mist,
			flames = flames,
			burning = false,
			cuts = cuts,
			cutting = { false, false },
			things = { focus, hitPlace, sparkPlace, core, bolt, marker, aura, jets, dome },
		} :: Data,
		Effects
	)
end

-- The mouth of the barrel, with the shot along its -Z.
local function mouth(self: Effects): CFrame
	local frame = self.muzzle.CFrame
	return CFrame.lookAlong(frame.Position - frame.UpVector * (1.2 * self.robot.scale), -frame.UpVector)
end

-- `felt` is how much of the shaking the camera gets, 0 to 1.
function Effects.step(self: Effects, side: string, strength: number, felt: number)
	local foot = self.feet[side]
	local ground = foot.Position - Vector3.yAxis * (foot.Size.Y / 2 - 0.3)
	for i = 1, 7 do
		local angle = (i + math.random()) / 7 * 2 * math.pi
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		Burst.puff(
			ground + out * 2.2,
			out * (13 * strength) + Vector3.yAxis * 3,
			0.4 + 0.6 * strength,
			0.45 + 0.25 * math.random()
		)
	end
	Shake.hit(ground, 0.38 * strength * felt, 130)
	Sounds.play(self.voices["Step" .. side], strength)
end

function Effects.open(self: Effects)
	Sounds.play(self.voices.Open)
end

function Effects.lock(self: Effects)
	Sounds.play(self.voices.Lock)
	Shake.hit(self.muzzle.Position, 0.3, 120)
end

function Effects.close(self: Effects)
	Sounds.play(self.voices.Close)
end

function Effects.charge(self: Effects)
	Sounds.play(self.voices.Charge)
	self.motes.Enabled = true
end

-- `body` says where the mech is that the bolt hits; without it the bolt goes into the ground.
function Effects.fire(self: Effects, shot: Fired, body: (() -> Vector3)?)
	local out = mouth(self)
	self.motes.Enabled = false
	Sounds.stop(self.voices.Charge)
	Sounds.play(self.voices.Fire)
	Shake.hit(out.Position, 0.75, 220)

	Burst.ring(out * CFrame.Angles(math.pi / 2, 0, 0), 1.5, 11, 0.42, self.robot.glow)
	Burst.ring(out * CFrame.Angles(math.pi / 2, 0, 0) + out.LookVector * 5, 1, 6.5, 0.3, self.robot.glow)
	self.focus.CFrame = out
	self.blast:Emit(46)
	self.stars.muzzle:Emit(2)
	Burst.sparks(out.Position, out.LookVector, 14, 120, 0.35, self.feet.R.Position.Y - 1, self.robot.glow)

	self.flash, self.heat = 1, 1
	self.core.CFrame = PARKED
	local from = out.Position + out.LookVector * 2
	-- Put there before the trail starts, or it would come from far away.
	self.bolt.CFrame = CFrame.lookAt(from, if body then body() else shot.target)
	self.streak:Clear()
	self.flight = { from = from, to = shot.target, start = shot.at, length = shot.flight, body = body }
	self.trail.Enabled, self.streak.Enabled = true, true
	task.delay(0.35, function()
		self.vent.Enabled = true
		task.wait(1.1)
		self.vent.Enabled = false
	end)
end

-- Flew along `way`; `ground` is the height of the ground under a mech that it hit.
function Effects.hit(self: Effects, position: Vector3, way: Vector3, ground: number?)
	self.trail.Enabled, self.streak.Enabled = false, false
	self.bolt.CFrame = PARKED
	self.hitPlace.CFrame = CFrame.new(position + Vector3.yAxis * 2)
	local snow, glow, radius = self.robot.snow, self.robot.glow, self.robot.shot.radius
	if ground then
		Burst.sparks(position - way * 4, -way + Vector3.yAxis * 0.4, 26, 105, 0.9, ground, glow)
		Burst.sparks(position - way * 4, -way + Vector3.yAxis * 0.2, 10, 80, 1, ground, METAL)
		for _ = 1, 9 do
			local side = Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5) * 60
			Burst.chunk(position - way * 5, side - way * 12, 0.3 + 0.5 * math.random(), 1, ground, glow)
		end
		local across = CFrame.lookAlong(position - way * 5, way) * CFrame.Angles(math.pi / 2, 0, 0)
		Burst.ring(across, 2, 17, 0.4, glow)
		Burst.ring(CFrame.new(position.X, ground + 0.6, position.Z), 3, radius * 1.4, 0.5, glow)
	else
		Burst.splash(position, 0.45, snow)
		Burst.sparks(position + Vector3.yAxis, Vector3.yAxis * 0.8, 30, 90, 1, position.Y, glow)
		Burst.scorch(position, radius * 0.7, glow)
		Burst.ring(CFrame.new(position + Vector3.yAxis * 0.6), 3, radius * 1.7, 0.55, glow)
	end
	self.burst:Emit(70)
	self.stars.hit:Emit(3)
	self.flakes:Emit(if ground then 12 else 28)
	self.hitFlash = 1
	if self.robot.shot.shock then
		for i = 0, 3 do
			task.delay(i * 0.07, function()
				for _ = 1, 3 do
					local out = Vector3.new(math.random() - 0.5, math.random() * 0.7, math.random() - 0.5) * 26
					Burst.arc(position, position + out, glow, 0.4)
				end
			end)
		end
	end
	-- Every bolt crackles, that of the lightning most.
	Sounds.play(self.voices.Zap, if self.robot.shot.shock then 1 else 0.45)
	Sounds.play(self.voices.Crash)
	Shake.hit(position, 0.9, 200)
end

function Effects.punch(self: Effects)
	if self.robot.punch.style == "thrust" then
		Sounds.play(self.voices.Drill)
	end
end

-- Every step: how far the right and the left arm are thrown forward. The weapons draw their trails.
function Effects.swing(self: Effects, right: number, left: number)
	for i, amount in { right, left } do
		local on = amount > 0.12
		if on ~= self.cutting[i] then
			self.cutting[i] = on
			local trail = self.cuts[i]
			if trail then
				trail.Enabled = on
				if on then
					Sounds.play(if self.robot.punch.style == "slash" then self.voices.Slash else self.voices.Whoosh)
				end
			end
		end
	end
end

-- The moment a punch hits, whether somebody is there or not. The mech stands on `root`.
function Effects.strike(self: Effects, root: CFrame)
	if self.robot.punch.style ~= "smash" then
		return
	end
	-- The hammer comes down in front of the feet, and a wave runs over the ground.
	local size = self.robot.scale
	local place = root * Vector3.new(1.5 * size, 0.6, -18 * size)
	self.hitPlace.CFrame = CFrame.new(place)
	Burst.splash(place, 0.4, self.robot.snow)
	Burst.sparks(place, Vector3.yAxis * 0.5, 34, 100, 1, place.Y, METAL)
	Burst.scorch(place - Vector3.yAxis * 0.5, 8 * size, METAL)
	self.stars.hit:Emit(2)
	Burst.ring(CFrame.new(place), 3, self.robot.punch.reach, 0.5, self.robot.glow)
	Burst.ring(CFrame.new(place), 2, self.robot.punch.reach * 0.6, 0.7, WHITE)
	self.hitFlash = 0.8
	Sounds.play(self.voices.Quake)
	Shake.hit(place, 0.85, 190)
end

local function streak(self: Effects, first: number, last: number, on: boolean)
	for i = first, math.min(last, #self.streaks) do
		if on and not self.streaks[i].Enabled then
			self.streaks[i]:Clear()
		end
		self.streaks[i].Enabled = on
	end
end

-- A boost along `way`. The mech stands on `root`; the jets burn as long as `update` is told so.
function Effects.boost(self: Effects, root: CFrame, way: Vector3)
	local robot = self.robot
	local size, ground = robot.scale, root.Position + Vector3.yAxis * 0.6
	local across = way:Cross(Vector3.yAxis)
	local behind = CFrame.lookAlong(ground + Vector3.yAxis * (17 * size) - way * (7 * size), way)
	Burst.ring(behind * CFrame.Angles(math.pi / 2, 0, 0), 2, 11 * size, 0.32, robot.glow)
	for i = 1, 9 do
		local side = across * (math.random() - 0.5) * 12 * size
		Burst.puff(ground + side, side * 2 - way * (20 + 5 * i) + Vector3.yAxis * 2, 1.1 + 0.6 * math.random(), 0.5)
	end
	Burst.sparks(ground + Vector3.yAxis, Vector3.yAxis * 0.25 - way, 9, 70, 0.7, root.Y, METAL)
	-- The heavier, the deeper.
	Sounds.play(self.voices.Boost, 1, 0.32 / robot.boost.time)
	Shake.hit(ground, 0.32, 120)
end

-- The power gathers.
function Effects.gather(self: Effects)
	self.gathering = true
	self.auraIn.Enabled = true
	if self.robot.power.kind == "fortress" then
		Sounds.play(self.voices.Fortress)
	end
end

-- It breaks loose. The mech stands on `root`.
function Effects.release(self: Effects, root: CFrame)
	local robot, rules = self.robot, self.robot.power
	local size, ground = robot.scale, root.Position + Vector3.yAxis * 0.6
	self.gathering = false
	self.auraIn.Enabled = false
	if rules.kind == "nova" then
		for i, share in { 1, 0.8, 0.5 } do
			Burst.ring(
				CFrame.new(ground + Vector3.yAxis * (i * 1.5)),
				5,
				rules.reach * share * 1.1,
				0.42 + 0.1 * i,
				robot.glow
			)
		end
		for i = 1, 30 do
			local angle = (i + math.random()) / 30 * 2 * math.pi
			local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
			Burst.puff(
				ground + out * 7 + Vector3.yAxis * 2,
				out * (95 + 40 * math.random()) + Vector3.yAxis * 6,
				2.6 + 2 * math.random(),
				0.7 + 0.4 * math.random(),
				if i % 3 == 0 then ICE else nil
			)
			if i % 2 == 0 then
				local far = rules.reach * (0.25 + 0.6 * math.random())
				Burst.chunk(
					ground + out * far,
					Vector3.yAxis * (22 + 24 * math.random()) + out * 8,
					0.6 + 0.9 * math.random(),
					1.1,
					root.Y,
					robot.glow
				)
			end
		end
		Sounds.play(self.voices.Nova)
		Shake.hit(ground, 0.8, 190)
	elseif rules.kind == "inferno" then
		self.breathing = true
		self.inferno.Enabled = true
		Sounds.play(self.voices.Flame)
	elseif rules.kind == "dash" then
		streak(self, 1, #self.streaks, true)
		local behind = CFrame.lookAlong(ground + Vector3.yAxis * (18 * size), root.LookVector)
			* CFrame.Angles(math.pi / 2, 0, 0)
		Burst.ring(behind, 4, 19 * size, 0.45, robot.glow)
		Burst.ring(behind + root.LookVector * 14, 3, 12 * size, 0.4, WHITE)
		for i = 1, 10 do
			local side = root.RightVector * (math.random() - 0.5) * 10
			Burst.puff(ground + side, -root.LookVector * (30 + 6 * i) + side * 3, 1.8, 0.6)
		end
		task.delay(rules.till - rules.release, function()
			streak(self, 1, #self.streaks, false)
		end)
		for _ = 1, 5 do
			local out = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 24
			Burst.arc(ground + Vector3.yAxis * (16 * size * math.random()), ground + out, robot.glow, 0.35)
		end
		Sounds.play(self.voices.Dash)
		Shake.hit(ground, 0.5, 170)
	else
		Burst.ring(CFrame.new(ground), 4, 30 * size, 0.5, robot.glow)
		for i = 1, 14 do
			local angle = (i + math.random()) / 14 * 2 * math.pi
			local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
			Burst.puff(ground + out * 6, out * 34 + Vector3.yAxis * 4, 1.6 + math.random(), 0.8)
		end
		Sounds.play(self.voices.Lock)
		Shake.hit(ground, 0.6, 170)
	end
end

-- The power is over, or it was stopped.
function Effects.calm(self: Effects)
	self.gathering = false
	self.auraIn.Enabled = false
	if self.breathing then
		self.breathing = false
		self.inferno.Enabled = false
		Sounds.stop(self.voices.Flame)
	end
end

-- The body or the shield is hit at `position` and thrown along `way`.
function Effects.hurt(self: Effects, position: Vector3, way: Vector3, strength: number, blocked: boolean, kind: string)
	self.sparkPlace.CFrame = CFrame.lookAlong(position, -way)
	self.sparks:Emit(math.round((if blocked then 16 else 26) * strength) + 4)
	self.sparkFlash = 1
	-- A power can hit many times in a second, and has its own sound.
	local loud = kind ~= "power" or strength > 0.45
	local across = self.sparkPlace.CFrame * CFrame.Angles(math.pi / 2, 0, 0)
	local floor = self.feet.R.Position.Y - 1
	local glow = self.robot.glow
	if loud then
		self.stars.spark:Emit(if blocked then 1 else 2)
	end
	if blocked then
		-- The energy of the shield jumps to its edges.
		Burst.sparks(position, -way, if loud then 14 else 3, 70, 1.1, floor, glow)
		for _ = 1, if loud then 4 else 1 do
			local edge = across.RightVector * (math.random() - 0.5) + across.LookVector * (math.random() - 0.5)
			Burst.arc(position, position + edge * 20, glow)
		end
		Burst.ring(across, 3, 12, 0.35, self.robot.glow)
		if loud then
			Sounds.play(self.voices.Clang)
		end
		Shake.hit(position, 0.35, 150)
		return
	end
	Burst.ring(across, 1, 9 * strength, 0.3, Color3.fromRGB(255, 214, 120))
	Burst.sparks(
		position,
		-way + Vector3.yAxis * 0.25,
		math.round((if loud then 24 else 4) * strength) + 2,
		90,
		0.8,
		floor,
		METAL
	)
	for _ = 1, math.round(7 * strength) do
		local side = Vector3.new(math.random() - 0.5, math.random() * 0.9, math.random() - 0.5) * 50
		local size = 0.3 + 0.45 * math.random()
		Burst.chunk(position, side - way * 14, size, 0.9 + 0.6 * math.random(), floor, self.robot.bar)
	end
	if kind == "wall" then
		Sounds.play(self.voices.Slam)
	elseif loud then
		-- Two recordings in turns, or every punch is the same.
		self.turn += 1
		local loudness = 0.55 + 0.45 * strength
		Sounds.play(if self.turn % 2 == 0 then self.voices.Hit else self.voices.HitToo, loudness)
		Sounds.play(self.voices.Sparks, loudness)
	end
	Shake.hit(position, 0.62 * strength, 170)
end

-- A charge that never becomes a shot.
function Effects.cancel(self: Effects)
	self.motes.Enabled = false
	Sounds.stop(self.voices.Charge)
	self.core.CFrame = PARKED
end

function Effects.fall(self: Effects)
	self.on = false
	Sounds.play(self.voices.Off)
	Sounds.play(self.voices.Boom)
	-- Something inside blows up, and twice more while it goes down.
	for i, name in { "Chest", "ShoulderL", "Backpack" } do
		task.delay((i - 1) * 0.28, function()
			local part = self.model:FindFirstChild(name) :: BasePart?
			if not part then
				return
			end
			local place, floor = part.Position, self.feet.R.Position.Y - 1
			self.sparkPlace.CFrame = CFrame.new(place)
			self.sparkFlash = 1
			self.stars.spark:Emit(4)
			Burst.sparks(place, Vector3.yAxis * 0.6, if i == 1 then 40 else 18, 100, 1, floor, METAL)
			if i == 1 then
				Burst.ring(CFrame.new(place), 3, 20, 0.4, METAL)
				Shake.hit(place, 0.8, 190)
			end
			for _ = 1, 5 do
				local out = Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5)
				Burst.puff(place + out * 3, out * 40, 2.2 + 1.6 * math.random(), 0.9 + 0.5 * math.random(), DARK)
			end
			for _ = 1, 4 do
				local out = Vector3.new(math.random() - 0.5, math.random() - 0.3, math.random() - 0.5)
				Burst.arc(place, place + out * 18, self.robot.glow)
			end
		end)
	end
end

-- The knees hit the ground at `place`.
function Effects.knees(self: Effects, place: Vector3)
	for i = 1, 12 do
		local angle = (i + math.random()) / 12 * 2 * math.pi
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		Burst.puff(place + out * 5, out * 24 + Vector3.yAxis * 4, 1.3 + math.random(), 0.7 + 0.4 * math.random())
	end
	Shake.hit(place, 0.7, 170)
	Sounds.play(self.voices.StepR)
	Sounds.play(self.voices.StepL)
end

-- Comes into the ring in the middle of a fight: lightning runs down to the place, then a ring runs out.
function Effects.arrive(self: Effects, place: Vector3)
	local color = self.robot.glow
	for i = 1, 7 do
		local angle = i / 7 * 2 * math.pi
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle)) * 9
		Burst.arc(place + out + Vector3.yAxis * 60, place + out * 0.7, color)
	end
	Burst.ring(CFrame.new(place + Vector3.yAxis), 4, 34, 0.55, color)
	self:knees(place)
	Sounds.play(self.voices.On)
end

function Effects.rise(self: Effects)
	self.on = true
	Sounds.play(self.voices.On)
end

-- `health` 0 to 1: a mech that is nearly broken smokes.
function Effects.wounds(self: Effects, health: number)
	self.hurtShare = if health < Fight.HURT then 1 - health / Fight.HURT else 0
	self.smoke.Enabled = health < Fight.HURT
	self.smoke.Rate = 7 + 20 * math.max(1 - health / Fight.HURT, 0)
end

-- What the power looks like, and what hits have left on the mech, which stands on `root`.
local function updatePower(self: Effects, dt: number, now: number, root: CFrame)
	local model, size = self.model, self.robot.scale
	local ease = 1 - math.exp(-dt * 8)
	self.gathered += ((if self.gathering or self.breathing then 1 else 0) - self.gathered) * ease
	if self.gathered > 0.01 then
		-- Where the reactor is now, looking where the mech looks.
		local chest = self.chest
		local reactor = chest.CFrame * (self.robot.reactor * size - self.chestMiddle)
		self.aura.CFrame = CFrame.lookAlong(reactor, chest.CFrame.LookVector * Vector3.new(1, 0.35, 1))
		self.auraLight.Brightness = self.gathered
			* (if self.breathing then 1.2 + 0.4 * math.noise(now * 9 % 1000) else 0.7)
	elseif self.aura.Position.Y < 10000 then
		self.auraLight.Brightness = 0
		self.aura.CFrame = PARKED
	end
	if self.breathing then
		self.sinceShake += dt
		if self.sinceShake > 0.14 then
			self.sinceShake = 0
			Shake.hit(self.aura.Position, 0.3, 140)
		end
	end

	-- The dome springs up and goes out again.
	local fortress = now < (model:GetAttribute("FortressUntil") :: number)
	self.fortress += ((if fortress then 1 else 0) - self.fortress) * ease
	if self.fortress > 0.02 then
		self.dome.Size = Vector3.one * (DOME * size * (0.7 + 0.3 * self.fortress))
		self.dome.Transparency = 1 - self.fortress * (0.55 + 0.45 * self.sparkFlash)
		self.dome.CFrame = root * CFrame.new(0, 17 * size, 0)
	elseif self.dome.Position.Y < 10000 then
		self.dome.Transparency = 1
		self.dome.CFrame = PARKED
	end

	local frozen = now < (model:GetAttribute("ChillUntil") :: number)
	self.mist.Enabled = frozen
	self.cold += ((if frozen then 1 else 0) - self.cold) * ease

	local burning = model:GetAttribute("Burning") == true
	if burning ~= self.burning then
		self.burning = burning
		for _, flame in self.flames do
			flame.Enabled = burning
		end
		if burning then
			Sounds.play(self.voices.Burn)
		else
			Sounds.stop(self.voices.Burn)
		end
	end
end

local function updateJets(self: Effects, dt: number, root: CFrame, way: Vector3?)
	local on = way ~= nil
	if on ~= self.boosting then
		self.boosting = on
		for _, fire in self.jetFires do
			fire.Enabled = on
		end
		streak(self, 1, BOOST_STREAKS, on)
		self.jetLight.Brightness = if on then 0.9 else 0
		self.thrust = 1
		if not on then
			self.jets.CFrame = PARKED
			for _, flame in self.jetFlames do
				flame.CFrame = PARKED
			end
		end
	end
	if way then
		local size = self.robot.scale
		self.thrust = math.max(self.thrust - dt / self.robot.boost.time, 0)
		local frame = CFrame.lookAlong(root.Position + (Vector3.yAxis * JETS_UP - way * JETS_OUT) * size, -way)
		self.jets.CFrame = frame
		for i, flame in self.jetFlames do
			local length = JET_LENGTH * size * (0.35 + 0.65 * self.thrust) * (0.85 + 0.3 * math.random())
			local wide = JET * size * (0.5 + 0.5 * self.thrust)
			flame.Size = self.boltSize * Vector3.new(wide, wide, length)
			flame.CFrame = frame * CFrame.new(JETS[i] * size - Vector3.zAxis * (length / 2))
		end
	end
end

-- Electricity on the mech itself: around the ball in front of the muzzle, around the reactor when the power gathers, and out
-- of broken joints.
local function crackle(self: Effects, charge: number)
	local now = os.clock()
	local function around(center: Vector3, radius: number)
		local out = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5).Unit
		Burst.arc(center + out * radius, center + out * radius * 0.2, self.robot.glow, 0.22)
	end
	if now >= self.nextArc and (charge > 0.25 or self.gathering) then
		self.nextArc = now + 0.06
		if charge > 0.25 then
			around(self.core.Position, self.robot.scale * (2.5 + 4 * charge))
		else
			around(self.aura.Position, self.robot.scale * 10)
		end
	end
	if self.on and self.hurtShare > 0 and now >= self.nextSpark then
		-- The nearer to the end, the more often.
		self.nextSpark = now + (0.25 + 0.9 * math.random()) * (1.5 - self.hurtShare)
		local joint = self.joints[math.random(#self.joints)]
		local side = Vector3.new(math.random() - 0.5, math.random() * 0.5, math.random() - 0.5)
		local place = joint.Position + side * joint.Size
		Burst.sparks(place, side.Unit, 7, 45, 0.7, self.feet.R.Position.Y - 1, METAL)
		Burst.arc(
			place,
			joint.Position + Vector3.new(side.Z, -side.Y, side.X) * joint.Size * 1.3,
			self.robot.glow,
			0.25
		)
	end
end

-- Every frame. `charge` is 0 to 1 while the cannon fills up; the mech stands on `root`; `boost` is where a boost goes, while its
-- jets burn.
function Effects.update(
	self: Effects,
	dt: number,
	now: number,
	charge: number,
	target: Vector3?,
	guard: boolean,
	root: CFrame,
	boost: Vector3?
)
	updatePower(self, dt, now, root)
	updateJets(self, dt, root, boost)
	crackle(self, charge)
	if guard ~= self.guarding then
		self.guarding = guard
		if guard then
			Sounds.play(self.voices.Guard)
		end
	end
	self.spin += dt * (3 + 9 * charge)
	self.flash = math.max(self.flash - dt * 5, 0)
	self.hitFlash = math.max(self.hitFlash - dt * 3.2, 0)
	self.heat = math.max(self.heat - dt * 0.9, 0)
	self.sparkFlash = math.max(self.sparkFlash - dt * 6, 0)
	self.shield += ((if guard then 0.55 else 0) - self.shield) * (1 - math.exp(-dt * 12))

	-- The lights flicker while they go out or on.
	self.power = math.clamp(self.power + (if self.on then dt / POWER_ON else -dt / POWER_OFF), 0, 1)
	local shown = self.power
	if shown > 0 and shown < 1 then
		shown = math.clamp(shown + 1.3 * math.noise(now * 16 % 1000, 3.7), 0, 1)
	end
	-- Ice takes the colour out of the lights.
	local cold = math.round(self.cold * 20) / 20
	local dimmed = shown ~= self.shown or cold ~= self.tinted
	self.shown, self.tinted = shown, cold
	local color = self.robot.glow:Lerp(ICE, 0.75 * cold)

	-- The light runs from the elbow to the mouth, then cools down.
	for i, group in self.glows do
		local filled = math.clamp(charge * 1.9 - (i - 1) * 0.3, 0, 1)
		local pulse = filled * (0.8 + 0.2 * math.sin(now * 38))
		local value = math.max(pulse, self.heat * self.heat)
		if i == SHIELD then
			value = math.round(self.shield * 50) / 50
		elseif i == REST then
			-- They flare up with the power.
			value = math.round(math.max(self.gathered * (0.7 + 0.3 * math.sin(now * 30)), self.fortress * 0.5) * 20)
				/ 20
		end
		if value ~= self.lit[i] or dimmed then
			self.lit[i] = value
			for _, part in group do
				part.Color = DARK:Lerp(Glow.robot(color:Lerp(WHITE, value * 0.4), value), shown)
			end
		end
	end
	self.light.Brightness = charge * 0.6 + self.flash * 1.6
	self.hitLight.Brightness = self.hitFlash * 0.8
	self.sparkLight.Brightness = self.sparkFlash * 0.8

	local flight = self.flight
	if charge > 0 then
		local out = mouth(self)
		local radius = self.robot.scale * CORE * charge ^ 0.7 * (1 + 0.09 * math.sin(now * 45) * charge)
		local place = out.Position + out.LookVector * (radius * 0.6)
		self.focus.CFrame = CFrame.new(place)
		self.core.Size = self.coreSize * radius
		self.core.CFrame = CFrame.new(place) * CFrame.Angles(self.spin, self.spin * 0.6, 0)
		if target then
			-- Shows where it will land.
			local ring = self.robot.shot.radius * (1 - 0.6 * charge)
			self.marker.Size = Vector3.new(ring * 2, 0.25, ring * 2)
			self.marker.Transparency = 0.75 - 0.6 * charge
			self.marker.CFrame = CFrame.new(target + Vector3.yAxis * 0.3)
		end
	elseif self.marker.Position.Y < 10000 and not flight then
		self.marker.CFrame = PARKED
	end

	if flight then
		local share = (now - flight.start) / flight.length
		local to = if flight.body then flight.body() else flight.to
		local line = to - flight.from
		local way = line.Unit
		if share >= 1 then
			self.flight = nil
			self.marker.CFrame = PARKED
			self:hit(to, way, if flight.body then flight.to.Y else nil)
		else
			-- It comes out of the barrel first and never sticks through what it hits.
			share = math.max(share, 0)
			local gone, left = share * line.Magnitude, (1 - share) * line.Magnitude
			local length = math.min(BOLT_LENGTH, 4 + gone * 1.4, 6 + left * 1.6)
			self.bolt.Size = self.boltSize * Vector3.new(BOLT, BOLT, length)
			self.bolt.CFrame = CFrame.lookAlong(flight.from:Lerp(to, share), way)
		end
	end
end

function Effects.destroy(self: Effects)
	for _, list in { self.things, self.jetFlames } :: { { Instance } } do
		for _, thing in list do
			thing:Destroy()
		end
	end
end

return Effects
