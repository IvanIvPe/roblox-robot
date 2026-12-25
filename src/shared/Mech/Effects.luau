--!strict
-- What one mech does to the world around it on this client: light, snow, sparks, smoke, sound and shaking. Puppet says
-- when.

local Burst = require(script.Parent.Burst)
local Fight = require(script.Parent.Fight)
local Palette = require(script.Parent.Palette)
local Shake = require(script.Parent.Shake)
local Shot = require(script.Parent.Shot)
local Sounds = require(script.Parent.Sounds)
local Themes = require(script.Parent.Themes)

local Effects = {}
Effects.__index = Effects

export type Fired = { at: number, target: Vector3, flight: number }
-- `body` is where the mech is that it hits, if it hits one.
type Flight = { from: Vector3, to: Vector3, start: number, length: number, body: (() -> Vector3)? }
type Data = {
	theme: Themes.Theme,
	muzzle: BasePart,
	intake: BasePart,
	feet: { [string]: BasePart },
	-- Lights of the cannon from the back to the front, then the shield, then all others.
	glows: { { BasePart } },
	lit: { number },
	-- The lights go out when it falls: 1 is on.
	power: number,
	shown: number,
	on: boolean,
	shield: number,
	heat: number,
	core: BasePart,
	coreSize: Vector3,
	bolt: BasePart,
	boltSize: Vector3,
	streak: Trail,
	marker: BasePart,
	focus: Part,
	gather: ParticleEmitter,
	-- Sparks of energy: out of the mouth, and to all sides where the bolt hits.
	blast: ParticleEmitter,
	burst: ParticleEmitter,
	trail: ParticleEmitter,
	flakes: ParticleEmitter,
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
	things: { Instance },
}
export type Effects = typeof(setmetatable({} :: Data, Effects))

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local WHITE = Color3.new(1, 1, 1)
local DARK = Color3.fromRGB(26, 28, 36)
local SHIELD, REST = 5, 6
local POWER_OFF, POWER_ON = 0.9, 1.3
local PARKED = CFrame.new(0, 20000, 0)
-- The ball of energy in front of the muzzle, and the bolt: radius and length.
local CORE, BOLT, BOLT_LENGTH = 1.9, 1.7, 26

local function emitter(parent: Instance, texture: string, set: (ParticleEmitter) -> ()): ParticleEmitter
	local particles = Instance.new("ParticleEmitter")
	particles.Texture = texture
	particles.Enabled = false
	particles.Color = ColorSequence.new(Palette.snow)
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
	local theme = Themes[model:GetAttribute("Theme") :: string]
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
	marker.Color = theme.glow
	core.Color, bolt.Color = theme.glow:Lerp(WHITE, 0.55), theme.glow:Lerp(WHITE, 0.55)
	for _, part in { core, bolt, marker } do
		part.CastShadow = false
		part.CFrame = PARKED
		part.Parent = workspace
	end

	local gather = emitter(focus, SPARK, function(p)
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
		p.Color = ColorSequence.new(theme.glow, WHITE)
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
			p.Color = ColorSequence.new(WHITE, theme.glow)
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
		p.Color = ColorSequence.new(WHITE, theme.glow)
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
	streak.Color = ColorSequence.new(theme.glow:Lerp(WHITE, 0.5), theme.glow)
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
		p.Color = ColorSequence.new(theme.snow)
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

	local function lamp(parent: Instance, range: number): PointLight
		local light = Instance.new("PointLight")
		-- Nearly white: pure ice blue turns the orange armour yellow.
		light.Color = theme.glow:Lerp(WHITE, 0.7)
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
			Vent = intake,
			Charge = muzzle,
			Fire = muzzle,
			Blast = muzzle,
			Crash = hitPlace,
			Snow = hitPlace,
			Drill = muzzle,
			Hit = sparkPlace,
			Clang = sparkPlace,
			Off = intake,
			On = intake,
		} :: { [string]: BasePart }
	do
		voices[name] = Sounds.voice(name, parent)
	end

	return setmetatable(
		{
			theme = theme,
			muzzle = muzzle,
			intake = intake,
			feet = feet,
			glows = glows,
			lit = { 0, 0, 0, 0, 0, 0 },
			power = 1,
			shown = 1,
			on = true,
			shield = 0,
			heat = 0,
			core = core,
			coreSize = core.Size,
			bolt = bolt,
			boltSize = bolt.Size,
			streak = streak,
			marker = marker,
			focus = focus,
			gather = gather,
			blast = blast,
			burst = burst,
			trail = trail,
			flakes = flakes,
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
			things = { focus, hitPlace, sparkPlace, core, bolt, marker },
		} :: Data,
		Effects
	)
end

-- The mouth of the barrel, with the shot along its -Z.
local function mouth(self: Effects): CFrame
	local frame = self.muzzle.CFrame
	return CFrame.lookAlong(frame.Position - frame.UpVector * 1.2, -frame.UpVector)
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
			0.5 + 0.8 * strength,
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
	self.gather.Enabled = true
end

-- `body` says where the mech is that the bolt hits; without it the bolt goes into the ground.
function Effects.fire(self: Effects, shot: Fired, body: (() -> Vector3)?)
	local out = mouth(self)
	self.gather.Enabled = false
	Sounds.stop(self.voices.Charge)
	Sounds.play(self.voices.Fire)
	Sounds.play(self.voices.Blast)
	Shake.hit(out.Position, 0.75, 220)

	Burst.ring(out * CFrame.Angles(math.pi / 2, 0, 0), 1.5, 11, 0.42, self.theme.glow)
	Burst.ring(out * CFrame.Angles(math.pi / 2, 0, 0) + out.LookVector * 5, 1, 6.5, 0.3, self.theme.glow)
	self.focus.CFrame = out
	self.blast:Emit(46)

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
		Sounds.play(self.voices.Vent)
		task.wait(1.1)
		self.vent.Enabled = false
		Sounds.stop(self.voices.Vent)
	end)
end

-- Flew along `way`; `ground` is the height of the ground under a mech that it hit.
function Effects.hit(self: Effects, position: Vector3, way: Vector3, ground: number?)
	self.trail.Enabled, self.streak.Enabled = false, false
	self.bolt.CFrame = PARKED
	self.hitPlace.CFrame = CFrame.new(position + Vector3.yAxis * 2)
	local snow, glow = self.theme.snow, self.theme.glow
	if ground then
		for _ = 1, 9 do
			local side = Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5) * 60
			Burst.chunk(position - way * 5, side - way * 12, 0.3 + 0.5 * math.random(), 1, ground, glow)
		end
		local across = CFrame.lookAlong(position - way * 5, way) * CFrame.Angles(math.pi / 2, 0, 0)
		Burst.ring(across, 2, 17, 0.4, glow)
		Burst.ring(CFrame.new(position.X, ground + 0.6, position.Z), 3, Shot.RADIUS * 1.4, 0.5, glow)
	else
		Burst.splash(position, 1, snow)
		Burst.mound(position, Shot.RADIUS * 0.85, 6, snow)
		Burst.ring(CFrame.new(position + Vector3.yAxis * 0.6), 3, Shot.RADIUS * 1.7, 0.55, glow)
	end
	self.burst:Emit(70)
	self.flakes:Emit(if ground then 20 else 60)
	self.hitFlash = 1
	Sounds.play(self.voices.Crash)
	Sounds.play(self.voices.Snow)
	Shake.hit(position, 0.9, 200)
end

function Effects.punch(self: Effects)
	Sounds.play(self.voices.Drill)
end

-- The body or the shield is hit at `position` and thrown along `way`.
function Effects.hurt(self: Effects, position: Vector3, way: Vector3, strength: number, blocked: boolean)
	self.sparkPlace.CFrame = CFrame.lookAlong(position, -way)
	self.sparks:Emit(math.round((if blocked then 26 else 48) * strength) + 6)
	self.sparkFlash = 1
	local across = self.sparkPlace.CFrame * CFrame.Angles(math.pi / 2, 0, 0)
	if blocked then
		Burst.ring(across, 3, 12, 0.35, self.theme.glow)
		Sounds.play(self.voices.Clang)
		Shake.hit(position, 0.35, 150)
		return
	end
	Burst.ring(across, 1, 9 * strength, 0.3, Color3.fromRGB(255, 214, 120))
	local floor = self.feet.R.Position.Y - 1
	for _ = 1, math.round(7 * strength) do
		local side = Vector3.new(math.random() - 0.5, math.random() * 0.9, math.random() - 0.5) * 50
		local size = 0.3 + 0.45 * math.random()
		Burst.chunk(position, side - way * 14, size, 0.9 + 0.6 * math.random(), floor, self.theme.bar)
	end
	Sounds.play(self.voices.Hit, 0.55 + 0.45 * strength)
	Shake.hit(position, 0.62 * strength, 170)
end

-- A charge that never becomes a shot.
function Effects.cancel(self: Effects)
	self.gather.Enabled = false
	Sounds.stop(self.voices.Charge)
	self.core.CFrame = PARKED
end

function Effects.fall(self: Effects)
	self.on = false
	Sounds.play(self.voices.Off)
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

function Effects.rise(self: Effects)
	self.on = true
	Sounds.play(self.voices.On)
end

-- `health` 0 to 1: a mech that is nearly broken smokes.
function Effects.wounds(self: Effects, health: number)
	self.smoke.Enabled = health < Fight.HURT
	self.smoke.Rate = 7 + 20 * math.max(1 - health / Fight.HURT, 0)
end

-- Every frame. `charge` is 0 to 1 while the cannon fills up.
function Effects.update(self: Effects, dt: number, now: number, charge: number, target: Vector3?, guard: boolean)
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
	local dimmed = shown ~= self.shown
	self.shown = shown

	-- The light runs from the elbow to the mouth, then cools down.
	for i, group in self.glows do
		local filled = math.clamp(charge * 1.9 - (i - 1) * 0.3, 0, 1)
		local pulse = filled * (0.8 + 0.2 * math.sin(now * 38))
		local value = math.max(pulse, self.heat * self.heat)
		if i == SHIELD then
			value = math.round(self.shield * 50) / 50
		elseif i == REST then
			value = 0
		end
		if value ~= self.lit[i] or dimmed then
			self.lit[i] = value
			for _, part in group do
				part.Color = DARK:Lerp(self.theme.glow:Lerp(WHITE, value * 0.75), shown)
			end
		end
	end
	self.light.Brightness = charge * 1.2 + self.flash * 4
	self.hitLight.Brightness = self.hitFlash * 1.8
	self.sparkLight.Brightness = self.sparkFlash * 1.8

	local flight = self.flight
	if charge > 0 then
		local out = mouth(self)
		local radius = CORE * charge ^ 0.7 * (1 + 0.09 * math.sin(now * 45) * charge)
		local place = out.Position + out.LookVector * (radius * 0.6)
		self.focus.CFrame = CFrame.new(place)
		self.core.Size = self.coreSize * radius
		self.core.CFrame = CFrame.new(place) * CFrame.Angles(self.spin, self.spin * 0.6, 0)
		if target then
			-- Shows where it will land.
			local ring = 15 - 9 * charge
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
	for _, thing in self.things do
		thing:Destroy()
	end
end

return Effects
