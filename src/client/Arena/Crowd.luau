--!strict
-- The audience and the lights of the arena. Each half cheers for its robot, in its colour: the people jump when their
-- robot hits the other one, go wild when it wins, and fall silent when it lies on the ground. When not much happens, a wave
-- sometimes runs around the stands. The lights follow the same mood.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Mech = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Mech")
local Detail = require(Mech:WaitForChild("Detail"))
local Glow = require(Mech:WaitForChild("Glow"))
local Helm = require(Mech:WaitForChild("Helm"))
local Story = require(script.Parent:WaitForChild("Story"))

local Crowd = {}

-- How excited each side is, 0 to about 1.5. The sound listens to it too.
Crowd.mood = { [-1] = 0, [1] = 0 } :: { [number]: number }

type Fan = { part: BasePart, rest: CFrame, side: number, angle: number, group: number, still: boolean }
type Lamp = { part: BasePart, side: number, angle: number, shown: number }
-- Where each group of people belongs: they may be in the air when the map changes.
local places: { [BasePart]: CFrame } = {}

local WHITE, DARK = Color3.new(1, 1, 1), Color3.fromRGB(24, 28, 44)
local MOST = 1.5
-- The mood falls back to this in some seconds.
local CALM, FIGHTING, COOLS = 0.05, 0.2, 0.45
local JUMP = 2.3
-- After a knockout: so long one side is wild and the other one dark.
local PARTY = 6.5
-- Seconds between two waves, how long one takes for a round, how wide and how high it is.
local WAVE_EVERY, WAVE_TIME, WAVE_WIDTH, WAVE_HIGH = 32, 4.6, 0.55, 3.4
local LAMP_STEP, LEVELS = 1 / 20, 12

local fans: { Fan } = {}
local lamps: { Lamp } = {}
local flash: { [number]: number } = { [-1] = 0, [1] = 0 }
local winner, partyUntil = 0, 0
local time, sinceLamps, waveAt = 0, 0, WAVE_EVERY * 0.6
local frame = 0

local function excite(side: number, amount: number)
	Crowd.mood[side] = math.min(Crowd.mood[side] + amount, MOST)
end

local function paint(side: number)
	local entry = Story.sides[side]
	if entry then
		for _, fan in fans do
			if fan.side == side then
				local color = entry.robot.bar:Lerp(WHITE, 0.12)
				-- The people are painted, their light sticks glow.
				fan.part.Color = if fan.part.Material == Enum.Material.Neon then Glow.arena(color) else color
			end
		end
		for _, lamp in lamps do
			if lamp.side == side then
				lamp.shown = -1
			end
		end
	end
end

local moved: { BasePart } = {}
local frames: { CFrame } = {}

local function jump()
	table.clear(moved)
	table.clear(frames)
	local wave = (time - waveAt) / WAVE_TIME * 2 * math.pi - math.pi
	for _, fan in fans do
		local mood = Crowd.mood[fan.side]
		local hop = math.abs(math.sin(time * (4.4 + 0.45 * fan.group) + fan.angle * 5 + fan.group * 2.1))
		local height = JUMP * math.max(mood - 0.08, 0) * hop
		if wave > -math.pi then
			local near = 1 - math.abs(wave - fan.angle) / WAVE_WIDTH
			if near > 0 then
				height = math.max(height, WAVE_HIGH * near * near * (3 - 2 * near))
			end
		end
		if height > 0.02 then
			fan.still = false
			table.insert(moved, fan.part)
			table.insert(frames, fan.rest + Vector3.yAxis * height)
		elseif not fan.still then
			fan.still = true
			table.insert(moved, fan.part)
			table.insert(frames, fan.rest)
		end
	end
	if #moved > 0 then
		workspace:BulkMoveTo(moved, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

local function shine()
	local party = time < partyUntil
	for _, lamp in lamps do
		local entry = Story.sides[lamp.side]
		if not entry then
			continue
		end
		-- 0 is off, 1 the colour of the robot, 2 white.
		local level
		if party and lamp.side == winner then
			level = 1 + 0.6 * math.sin(lamp.angle * 8 - time * 11)
		elseif party then
			level = 0.18 + 0.12 * math.noise(time * 6, lamp.angle * 3)
		else
			local breath = 0.1 * math.sin(time * 1.1 + lamp.angle * 4)
			level = 0.72 + breath + 0.25 * Crowd.mood[lamp.side] + flash[lamp.side]
		end
		local shown = math.round(math.clamp(level, 0, 2) * LEVELS)
		if shown ~= lamp.shown then
			lamp.shown = shown
			local glow = entry.robot.glow
			local share = shown / LEVELS
			lamp.part.Color =
				Glow.arena(if share <= 1 then DARK:Lerp(glow, share) else glow:Lerp(WHITE, (share - 1) * 0.6))
		end
	end
end

local function update(dt: number)
	if Helm.choosing then
		return
	end
	time += dt
	local party = time < partyUntil
	local rest = if Story.fighting() then FIGHTING else CALM
	for side, mood in Crowd.mood do
		local goal = if party then (if side == winner then 1.2 else 0) else rest
		Crowd.mood[side] = mood + (goal - mood) * (1 - math.exp(-COOLS * dt * (if party then 5 else 1)))
		flash[side] = math.max(flash[side] - dt * 2.6, 0)
	end
	if party or math.max(Crowd.mood[-1], Crowd.mood[1]) > 0.5 then
		-- Not now.
		waveAt = math.max(waveAt, time + 3)
	elseif time > waveAt + WAVE_TIME * 1.2 then
		waveAt = time + WAVE_EVERY * (0.7 + 0.6 * math.random())
	end
	frame += 1
	if frame % Detail.crowd() == 0 then
		jump()
	end
	sinceLamps += dt
	if sinceLamps >= LAMP_STEP then
		sinceLamps = 0
		shine()
	end
end

Story.on(function(kind, side, amount)
	if kind == "join" then
		paint(side)
	elseif kind == "start" then
		partyUntil = 0
		excite(side, 0.9)
		flash[side] = 1
	elseif kind == "hurt" then
		excite(-side, 0.75 * math.min(amount, 1.4))
		Crowd.mood[side] *= 1 - 0.4 * math.min(amount, 1)
		if amount > 0.3 then
			flash[-side] = math.min(0.5 + 0.5 * amount, 1)
		end
	elseif kind == "power" then
		excite(side, 0.35)
	elseif kind == "cover" then
		excite(side, 0.3 * amount)
	elseif kind == "down" then
		winner, partyUntil = -side, time + PARTY
	end
end)

-- Takes over all parts that are in the arena now: again after every change of the map.
local running = false
function Crowd.watch(arena: Instance)
	table.clear(fans)
	table.clear(lamps)
	for _, part in arena:GetDescendants() do
		local side = part:GetAttribute("Team") :: number?
		if not part:IsA("BasePart") or not side then
			continue
		end
		local angle = part:GetAttribute("Angle") :: number
		local group = part:GetAttribute("Fans") :: number?
		if group then
			places[part] = places[part] or part.CFrame
			table.insert(fans, {
				part = part,
				rest = places[part],
				side = side,
				angle = angle,
				group = group,
				still = false,
			})
		else
			table.insert(lamps, { part = part, side = side, angle = angle, shown = -1 })
		end
	end
	paint(-1)
	paint(1)
	if not running then
		running = true
		RunService.PreRender:Connect(update)
	end
end

return Crowd
