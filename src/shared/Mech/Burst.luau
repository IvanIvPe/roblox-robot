--!strict
-- What flies on this client: puffs of dust, chunks, rings of light, glowing sparks that bounce, arcs of electricity, and burnt
-- places on the ground. Everything comes from a fixed number of parts that are used again; when all are busy, the oldest is taken.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Detail = require(script.Parent.Detail)
local Glow = require(script.Parent.Glow)
local Templates = require(script.Parent.Templates)

local Burst = {}

type Body = {
	parts: { BasePart },
	-- Size of each part when the body has a radius of 1.
	sizes: { Vector3 },
	-- The parts that take on a colour.
	colored: { BasePart },
	color: Color3,
	busy: boolean,
	age: number,
	life: number,
	frame: CFrame,
	velocity: Vector3,
	spin: Vector3,
	drag: number,
	gravity: number,
	floor: number,
	from: number,
	to: number,
	kind: string,
	-- How far a spark or a burnt place has cooled down.
	stage: number,
}

local COUNTS = { Snowball = 80, Chunk = 48, Ring = 12, Scorch = 6 }
-- These need no mesh.
local PLAIN = { Spark = 110, Arc = 48 }
local HOT, COLD = Color3.fromRGB(255, 246, 214), Color3.fromRGB(16, 17, 24)
-- Of these there may be fewer on a phone.
local MANY = { Snowball = true, Chunk = true, Spark = true }
local WHITE = Color3.new(1, 1, 1)
local ICE = Color3.fromRGB(40, 178, 224)
-- What feet and falls kick up from a metal floor.
local DUST = Color3.fromRGB(98, 106, 138)
local PARKED = CFrame.new(0, 20000, 0)

local pools: { [string]: { Body } } = {}
local folder: Folder?

local function outCubic(t: number): number
	return 1 - (1 - t) ^ 3
end

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local moved: { BasePart } = {}
local frames: { CFrame } = {}

local function update(dt: number)
	table.clear(moved)
	table.clear(frames)
	for kind, pool in pools do
		for _, body in pool do
			if not body.busy then
				continue
			end
			body.age += dt
			local t = body.age / body.life
			if t >= 1 then
				body.busy = false
				for _, part in body.parts do
					table.insert(moved, part)
					table.insert(frames, PARKED)
				end
				continue
			end

			local size = Vector3.one
			if kind == "Ring" then
				local radius = body.from + (body.to - body.from) * outCubic(t)
				size = Vector3.new(radius, 0.35, radius)
				for _, part in body.parts do
					part.Transparency = smooth((t - 0.25) / 0.75)
				end
			elseif kind == "Scorch" then
				-- Glows, goes dark, fades away.
				local radius = body.to * outCubic(math.min(body.age / 0.12, 1))
				size = Vector3.new(radius, 1, radius)
				local stage = math.min(math.floor(t * 40), 40)
				if stage ~= body.stage then
					body.stage = stage
					local cold = smooth(t / 0.35)
					for _, part in body.parts do
						part.Color = body.color:Lerp(COLD, cold)
						part.Transparency = 0.1 + 0.45 * cold + 0.45 * smooth((t - 0.5) / 0.5)
					end
				end
			elseif kind == "Arc" then
				local width = body.from * (1 - t) * (0.6 + 0.8 * math.random())
				size = Vector3.new(width, width, body.to)
			elseif kind == "Spark" then
				body.velocity = body.velocity * math.exp(-body.drag * dt) - Vector3.yAxis * (body.gravity * dt)
				local position = body.frame.Position + body.velocity * dt
				if position.Y < body.floor and body.velocity.Y < 0 then
					position = Vector3.new(position.X, body.floor, position.Z)
					body.velocity *= Vector3.new(0.6, -0.45, 0.6)
				end
				local speed = body.velocity.Magnitude
				body.frame = if speed > 0.1
					then CFrame.lookAlong(position, body.velocity)
					else body.frame.Rotation + position
				local width = body.from * (1 - smooth((t - 0.5) / 0.5))
				-- As long as the way it flies in a moment.
				size = Vector3.new(width, width, math.max(speed * 0.05, 0.4) * (1 - 0.6 * t))
				local stage = if t < 0.18 then 0 elseif t < 0.7 then 1 else 2
				if stage ~= body.stage then
					body.stage = stage
					body.parts[1].Color = if stage == 1 then body.color else body.color:Lerp(COLD, 0.45)
				end
			else
				body.velocity = body.velocity * math.exp(-body.drag * dt) - Vector3.yAxis * (body.gravity * dt)
				local position = body.frame.Position + body.velocity * dt
				if position.Y < body.floor and body.velocity.Y < 0 then
					position = Vector3.new(position.X, body.floor, position.Z)
					body.velocity *= Vector3.new(0.55, -0.35, 0.55)
				end
				body.frame = CFrame.new(position)
					* CFrame.Angles(body.spin.X * dt, body.spin.Y * dt, body.spin.Z * dt)
					* body.frame.Rotation
				local radius = body.from + (body.to - body.from) * outCubic(math.min(t / 0.4, 1))
				size = Vector3.one * (radius * (1 - smooth((t - 0.4) / 0.6)))
			end

			for i, part in body.parts do
				part.Size = (body.sizes[i] * size):Max(Vector3.one * 0.01)
				table.insert(moved, part)
				table.insert(frames, body.frame)
			end
		end
	end
	if #moved > 0 then
		workspace:BulkMoveTo(moved, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- Yields until the server has made the meshes; call it once before the first effect.
function Burst.prepare()
	if folder then
		return
	end
	local home = Instance.new("Folder")
	home.Name = "MechSnow"
	folder = home
	local templates = ReplicatedStorage:WaitForChild(Templates.FOLDER)
	for kind, count in COUNTS do
		local template = templates:WaitForChild(kind) :: Model
		local pool: { Body } = {}
		for i = 1, count do
			local parts, sizes, colored = {}, {}, {}
			for _, original in template:GetChildren() do
				local part = original:Clone() :: BasePart
				part.CastShadow = false
				part.CFrame = PARKED
				part.Parent = home
				table.insert(parts, part)
				table.insert(sizes, part.Size)
				if part.Name ~= "line" then
					table.insert(colored, part)
				end
			end
			pool[i] = {
				parts = parts,
				sizes = sizes,
				colored = colored,
				color = if kind == "Ring" then ICE else WHITE,
				busy = false,
				age = 0,
				life = 1,
				frame = PARKED,
				velocity = Vector3.zero,
				spin = Vector3.zero,
				drag = 0,
				gravity = 0,
				floor = -math.huge,
				from = 0,
				to = 1,
				kind = kind,
				stage = 0,
			}
		end
		pools[kind] = pool
	end
	for kind, count in PLAIN do
		local pool: { Body } = {}
		for i = 1, count do
			local part = Instance.new("Part")
			part.Anchored = true
			part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
			part.CastShadow = false
			part.Material = Enum.Material.Neon
			part.Size = Vector3.one * 0.1
			part.CFrame = PARKED
			part.Parent = home
			pool[i] = {
				parts = { part },
				sizes = { Vector3.one },
				colored = {},
				color = WHITE,
				busy = false,
				age = 0,
				life = 1,
				frame = PARKED,
				velocity = Vector3.zero,
				spin = Vector3.zero,
				drag = 0,
				gravity = 0,
				floor = -math.huge,
				from = 0,
				to = 1,
				kind = kind,
				stage = 0,
			}
		end
		pools[kind] = pool
	end
	home.Parent = workspace
	RunService.PreRender:Connect(update)
end

local function take(kind: string, color: Color3): Body?
	local pool = pools[kind]
	if not pool or MANY[kind] and math.random() > Detail.dust() then
		return nil
	end
	local best = pool[1]
	for _, body in pool do
		if not body.busy then
			best = body
			break
		elseif body.age / body.life > best.age / best.life then
			best = body
		end
	end
	best.busy = true
	best.age = 0
	if best.color ~= color then
		best.color = color
		for _, part in best.colored do
			part.Color = color
		end
	end
	return best
end

local function between(low: number, high: number): number
	return low + math.random() * (high - low)
end

local function anyTurn(): CFrame
	return CFrame.Angles(math.random() * 6.3, math.random() * 6.3, math.random() * 6.3)
end

-- A soft ball of snow that swells, slows down and shrinks away. `color` is multiplied with white; without one it is dust.
function Burst.puff(position: Vector3, velocity: Vector3, radius: number, life: number, color: Color3?)
	local body = take("Snowball", color or DUST)
	if body then
		-- Turns only around the vertical, so that the painted light stays on top.
		body.frame = CFrame.Angles(0, math.random() * 6.3, 0) + position
		body.velocity = velocity
		body.spin = Vector3.new(0, between(-1.5, 1.5), 0)
		body.drag, body.gravity, body.floor = 3.2, -2, -math.huge
		body.from, body.to, body.life = radius * 0.3, radius, life
	end
end

-- A hard piece that flies in an arc and bounces on the ground at height `floor`.
function Burst.chunk(position: Vector3, velocity: Vector3, radius: number, life: number, floor: number, color: Color3?)
	local body = take("Chunk", color or WHITE)
	if body then
		body.frame = CFrame.new(position) * anyTurn()
		body.velocity = velocity
		body.spin = Vector3.new(between(-9, 9), between(-9, 9), between(-9, 9))
		body.drag, body.gravity, body.floor = 0.2, 75, floor + radius * 0.6
		body.from, body.to, body.life = radius, radius, life
	end
end

-- A ring of light around the Y axis of `frame`.
function Burst.ring(frame: CFrame, from: number, to: number, life: number, color: Color3?)
	local body = take("Ring", Glow.robot(color or ICE))
	if body then
		body.frame, body.from, body.to, body.life = frame, from, to, life
	end
end

-- Glowing sparks that fly along `way`, spread by `spread` (0 straight, 1 half a ball, more to all sides), and bounce on `floor`.
function Burst.sparks(
	position: Vector3,
	way: Vector3,
	count: number,
	speed: number,
	spread: number,
	floor: number,
	color: Color3
)
	for _ = 1, count do
		local body = take("Spark", color)
		if body then
			local side = Vector3.new(between(-1, 1), between(-1, 1), between(-1, 1)) * spread
			local out = way + side
			out = if out.Magnitude > 0.05 then out.Unit else Vector3.yAxis
			body.velocity = out * speed * between(0.3, 1)
			body.frame = CFrame.lookAlong(position, body.velocity)
			body.drag, body.gravity, body.floor = 1.1, 85, floor + 0.15
			body.from, body.life = between(0.08, 0.19), between(0.35, 0.95)
			body.stage = 0
			body.parts[1].Color = HOT
		end
	end
end

-- Electricity that jumps from one place to the other.
function Burst.arc(from: Vector3, to: Vector3, color: Color3, width: number?)
	local line = to - from
	local pieces = math.clamp(math.round(line.Magnitude / 2.2), 2, 7)
	local wild = line.Magnitude / pieces * 0.55
	local last, life = from, between(0.07, 0.16)
	for i = 1, pieces do
		local place = from + line * (i / pieces)
		if i < pieces then
			place += Vector3.new(between(-1, 1), between(-1, 1), between(-1, 1)) * wild
		end
		local body = take("Arc", Glow.robot(color, 1))
		if body then
			body.parts[1].Color = color:Lerp(WHITE, 0.55)
			body.frame = CFrame.lookAt((last + place) / 2, place + Vector3.new(0, 0, 0.001))
			body.from, body.to, body.life = width or 0.3, (place - last).Magnitude + 0.1, life
		end
		last = place
	end
end

local burnt = 0
-- A burnt place on the ground that glows and cools down.
function Burst.scorch(position: Vector3, radius: number, color: Color3)
	local body = take("Scorch", Glow.robot(color))
	if body then
		-- Never two at the same height, or they flicker.
		burnt = (burnt + 1) % COUNTS.Scorch
		body.frame = CFrame.new(position + Vector3.yAxis * (0.08 + 0.02 * burnt))
			* CFrame.Angles(0, math.random() * 6.3, 0)
		body.to, body.life, body.stage = radius, 5, -1
	end
end

-- Snow thrown to all sides from a point on the ground. `power` 1 is the cannon's hit.
-- The pieces fall to the height `floor`, or stay at the height of the point.
function Burst.splash(position: Vector3, power: number, color: Color3?, floor: number?)
	local low = math.round(12 * power)
	for i = 1, low do
		local angle = (i + math.random() * 0.6) / low * 2 * math.pi
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		Burst.puff(
			position + out * (2 * power) + Vector3.yAxis,
			out * between(34, 50) * power + Vector3.yAxis * between(4, 14),
			between(2.4, 3.8) * math.sqrt(power),
			between(0.8, 1.25),
			color
		)
	end
	for _ = 1, math.round(9 * power) do
		local out = Vector3.new(between(-1, 1), 0, between(-1, 1))
		Burst.puff(
			position + out * 2 + Vector3.yAxis * 2,
			out * 12 + Vector3.yAxis * between(28, 62) * power,
			between(2.2, 4.4) * math.sqrt(power),
			between(0.9, 1.5),
			color
		)
	end
	for _ = 1, math.round(18 * power) do
		local angle = math.random() * 2 * math.pi
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle)) * between(10, 34)
		Burst.chunk(
			position + Vector3.yAxis * 1.5,
			(out + Vector3.yAxis * between(24, 56)) * math.sqrt(power),
			between(0.45, 1.15),
			between(1.1, 1.9),
			floor or position.Y,
			color
		)
	end
end

return Burst
