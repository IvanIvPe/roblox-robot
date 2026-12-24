--!strict
-- What one mech does to the world around it on this client: light, snow, sound and shaking. Puppet says when.

local Burst = require(script.Parent.Burst)
local Palette = require(script.Parent.Palette)
local Shake = require(script.Parent.Shake)
local Shot = require(script.Parent.Shot)
local Sounds = require(script.Parent.Sounds)

local Effects = {}
Effects.__index = Effects

export type Fired = { at: number, target: Vector3, flight: number }
type Flight = { from: Vector3, to: Vector3, start: number, length: number }
type Data = {
	muzzle: BasePart,
	intake: BasePart,
	feet: { [string]: BasePart },
	-- Lights of the cannon from the back to the front.
	glows: { { BasePart } },
	lit: { number },
	heat: number,
	ball: BasePart,
	ballLine: BasePart,
	ballSize: Vector3,
	lineSize: Vector3,
	marker: BasePart,
	focus: Part,
	gather: ParticleEmitter,
	trail: ParticleEmitter,
	flakes: ParticleEmitter,
	vent: ParticleEmitter,
	light: PointLight,
	hitLight: PointLight,
	hitPlace: Part,
	flight: Flight?,
	flash: number,
	hitFlash: number,
	spin: number,
	voices: { [string]: Sounds.Voice },
	things: { Instance },
}
export type Effects = typeof(setmetatable({} :: Data, Effects))

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local WHITE = Color3.new(1, 1, 1)
local PARKED = CFrame.new(0, 20000, 0)
-- The ball in front of the muzzle, and in flight.
local SMALL, BIG = 1.5, 3.4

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

	local muzzle, intake = piece("Muzzle"), piece("Intake")
	local focus, hitPlace = holder("MechFocus", 9), holder("MechHit", 1)
	local snow = (game:GetService("ReplicatedStorage") :: any).MechTemplates
	local ball = snow.Snowball.paint:Clone() :: BasePart
	local ballLine = snow.Snowball.line:Clone() :: BasePart
	local marker = snow.Ring.glow:Clone() :: BasePart
	for _, part in { ball, ballLine, marker } do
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
		p.Color = ColorSequence.new(Palette.ice, WHITE)
		p.LightEmission = 0.8
		p.LockedToPart = true
	end)
	local trail = emitter(ball, SMOKE, function(p)
		p.Rate = 110
		p.Lifetime = NumberRange.new(0.5, 0.9)
		p.Speed = NumberRange.new(0, 3)
		p.SpreadAngle = Vector2.new(180, 180)
		p.Rotation = NumberRange.new(0, 360)
		p.RotSpeed = NumberRange.new(-60, 60)
		p.Size = NumberSequence.new(4.2, 1)
		p.Transparency = NumberSequence.new(0.35, 1)
	end)
	local flakes = emitter(hitPlace, SPARK, function(p)
		p.Lifetime = NumberRange.new(1.4, 2.6)
		p.Speed = NumberRange.new(25, 60)
		p.Drag = 2.4
		p.Acceleration = Vector3.new(0, -14, 0)
		p.SpreadAngle = Vector2.new(75, 75)
		p.EmissionDirection = Enum.NormalId.Top
		p.Size = NumberSequence.new(1.1, 0.3)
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

	local function lamp(parent: Instance, range: number): PointLight
		local light = Instance.new("PointLight")
		-- Nearly white: pure ice blue turns the orange armour yellow.
		light.Color = Palette.ice:Lerp(WHITE, 0.7)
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
		} :: { [string]: BasePart }
	do
		voices[name] = Sounds.voice(name, parent)
	end

	return setmetatable(
		{
			muzzle = muzzle,
			intake = intake,
			feet = feet,
			glows = glows,
			lit = { 0, 0, 0, 0 },
			heat = 0,
			ball = ball,
			ballLine = ballLine,
			ballSize = ball.Size,
			lineSize = ballLine.Size,
			marker = marker,
			focus = focus,
			gather = gather,
			trail = trail,
			flakes = flakes,
			vent = vent,
			light = lamp(muzzle, 40),
			hitLight = lamp(hitPlace, 55),
			hitPlace = hitPlace,
			flight = nil :: Flight?,
			flash = 0,
			hitFlash = 0,
			spin = 0,
			voices = voices,
			things = { focus, hitPlace, ball, ballLine, marker },
		} :: Data,
		Effects
	)
end

-- The mouth of the barrel, with the shot along its -Z.
local function mouth(self: Effects): CFrame
	local frame = self.muzzle.CFrame
	return CFrame.lookAlong(frame.Position - frame.UpVector * 1.2, -frame.UpVector)
end

local function placeBall(self: Effects, position: Vector3, radius: number)
	local frame = CFrame.new(position) * CFrame.Angles(self.spin, self.spin * 0.6, 0)
	self.ball.Size, self.ballLine.Size = self.ballSize * radius, self.lineSize * radius
	self.ball.CFrame, self.ballLine.CFrame = frame, frame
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

function Effects.fire(self: Effects, shot: Fired)
	local out = mouth(self)
	self.gather.Enabled = false
	Sounds.stop(self.voices.Charge)
	Sounds.play(self.voices.Fire)
	Sounds.play(self.voices.Blast)
	Shake.hit(out.Position, 0.75, 220)

	Burst.ring(out * CFrame.Angles(math.pi / 2, 0, 0), 1.5, 11, 0.42)
	for i = 1, 9 do
		local angle = i / 9 * 2 * math.pi
		local side = out.RightVector * math.cos(angle) + out.UpVector * math.sin(angle)
		Burst.puff(
			out.Position + side,
			side * 26 + out.LookVector * 20,
			1.2 + math.random() * 0.9,
			0.45 + math.random() * 0.25
		)
	end
	for _ = 1, 4 do
		Burst.puff(
			out.Position,
			out.LookVector * (30 + math.random() * 45),
			1.8 + math.random(),
			0.4 + math.random() * 0.3
		)
	end

	self.flash, self.heat = 1, 1
	self.flight = { from = out.Position + out.LookVector * 2, to = shot.target, start = shot.at, length = shot.flight }
	self.trail.Enabled = true
	task.delay(0.35, function()
		self.vent.Enabled = true
		Sounds.play(self.voices.Vent)
		task.wait(1.1)
		self.vent.Enabled = false
		Sounds.stop(self.voices.Vent)
	end)
end

function Effects.hit(self: Effects, position: Vector3)
	self.trail.Enabled = false
	self.hitPlace.CFrame = CFrame.new(position + Vector3.yAxis * 2)
	Burst.splash(position, 1)
	Burst.mound(position, Shot.RADIUS * 0.85, 6)
	Burst.ring(CFrame.new(position + Vector3.yAxis * 0.6), 3, Shot.RADIUS * 1.7, 0.55)
	self.flakes:Emit(70)
	self.hitFlash = 1
	Sounds.play(self.voices.Crash)
	Sounds.play(self.voices.Snow)
	Shake.hit(position, 0.9, 200)
end

-- Every frame. `charge` is 0 to 1 while the cannon fills up.
function Effects.update(self: Effects, dt: number, now: number, charge: number, target: Vector3?)
	self.spin += dt * (3 + 9 * charge)
	self.flash = math.max(self.flash - dt * 5, 0)
	self.hitFlash = math.max(self.hitFlash - dt * 3.2, 0)
	self.heat = math.max(self.heat - dt * 0.9, 0)

	-- The light runs from the elbow to the mouth, then cools down.
	for i, group in self.glows do
		local filled = math.clamp(charge * 1.9 - (i - 1) * 0.3, 0, 1)
		local pulse = filled * (0.8 + 0.2 * math.sin(now * 38))
		local value = math.max(pulse, self.heat * self.heat)
		if value ~= self.lit[i] then
			self.lit[i] = value
			for _, part in group do
				part.Color = Palette.ice:Lerp(WHITE, value * 0.75)
			end
		end
	end
	self.light.Brightness = charge * 1.2 + self.flash * 4
	self.hitLight.Brightness = self.hitFlash * 4

	local flight = self.flight
	if charge > 0 then
		local out = mouth(self)
		local radius = SMALL * charge ^ 0.7 * (1 + 0.05 * math.sin(now * 45) * charge)
		local place = out.Position + out.LookVector * (radius * 0.6)
		self.focus.CFrame = CFrame.new(place)
		if not flight then
			placeBall(self, place, radius)
		end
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
		if share >= 1 then
			self.flight = nil
			self.marker.CFrame = PARKED
			self.ball.CFrame, self.ballLine.CFrame = PARKED, PARKED
			self:hit(flight.to)
		else
			share = math.max(share, 0)
			local radius = SMALL + (BIG - SMALL) * math.min(share * flight.length / 0.16, 1)
			placeBall(self, Shot.at(flight.from, flight.to, share), radius)
		end
	end
end

function Effects.destroy(self: Effects)
	for _, thing in self.things do
		thing:Destroy()
	end
end

return Effects
