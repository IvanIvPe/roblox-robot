--!strict
-- Snow (or whatever another mech throws, by its colour) that flies on this client: puffs, chunks, rings of light and mounds left on the ground. Everything comes from a
-- fixed number of parts that are used again; when all are busy, the oldest one is taken.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Palette = require(script.Parent.Palette)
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
}

local COUNTS = { Snowball = 60, Chunk = 40, Ring = 8, Mound = 4 }
local WHITE = Color3.new(1, 1, 1)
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
			elseif kind == "Mound" then
				-- Falls into place, stays, melts away.
				local radius = body.to * outCubic(math.min(body.age / 0.35, 1)) * (1 - smooth((t - 0.75) / 0.25))
				size = Vector3.new(radius, math.sqrt(radius) * 3, radius)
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
				color = if kind == "Ring" then Palette.ice else WHITE,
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
			}
		end
		pools[kind] = pool
	end
	home.Parent = workspace
	RunService.PreRender:Connect(update)
end

local function take(kind: string, color: Color3): Body?
	local pool = pools[kind]
	if not pool then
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

-- A soft ball of snow that swells, slows down and shrinks away. `color` is multiplied with the white of the snow.
function Burst.puff(position: Vector3, velocity: Vector3, radius: number, life: number, color: Color3?)
	local body = take("Snowball", color or WHITE)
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
	local body = take("Ring", color or Palette.ice)
	if body then
		body.frame, body.from, body.to, body.life = frame, from, to, life
	end
end

function Burst.mound(position: Vector3, radius: number, life: number, color: Color3?)
	local body = take("Mound", color or WHITE)
	if body then
		body.frame = CFrame.new(position) * CFrame.Angles(0, math.random() * 6.3, 0)
		body.to, body.life = radius, life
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
