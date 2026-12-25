--!strict
-- What attacks in the game "waves": the robots of every wave, how good they are and how much they can take. Pure numbers, Balance
-- plays through them. Five waves are one lap: one enemy, two, a strong one, three weak ones, and a golden boss. Every lap is harder.
-- With these numbers a computer on Normal survives about 5 waves, on Hard and Extreme 9 (`Balance(50, "Normal", 1)`).

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Levels = require(Shared.Mech.Levels)
local Robots = require(Shared.Mech.Robots)

local Waves = {}

-- `most`: the share of its usual health.
export type Foe = { robot: string, level: Levels.Level, most: number, gold: boolean }
type Kind = { count: number, most: number, better: number, gold: boolean? }

Waves.LAP = 5
local LAP: { Kind } = {
	{ count = 1, most = 0.32, better = 0 },
	{ count = 2, most = 0.15, better = 0 },
	{ count = 1, most = 0.45, better = 0 },
	{ count = 3, most = 0.11, better = 0 },
	{ count = 1, most = 0.55, better = 1, gold = true },
}
-- More of them at the same time would be too many for a small computer.
local MOST_AT_ONCE = 3
-- Every lap they take this much more; against two players there is one more of them, and each takes more.
local HARDER, TWO = 0.18, 1.2
-- What a player gets back after a wave, as a share of the health, and with how much one that was knocked out gets up again.
Waves.HEALS, Waves.BACK = 0.6, 0.6

function Waves.boss(wave: number): boolean
	return wave % Waves.LAP == 0
end

function Waves.foes(wave: number, players: number): { Foe }
	local lap = (wave - 1) // Waves.LAP
	local kind = LAP[(wave - 1) % Waves.LAP + 1]
	local level = Levels.list[math.clamp(1 + lap + kind.better, 1, #Levels.list)]
	local count = math.min(kind.count + (if players > 1 then 1 else 0), MOST_AT_ONCE)
	local most = kind.most * (1 + HARDER * lap) * (if players > 1 then TWO else 1)
	-- As different as possible.
	local ids = {}
	for _, robot in Robots.list do
		table.insert(ids, math.random(#ids + 1), robot.id)
	end
	local foes = {}
	for i = 1, count do
		foes[i] = { robot = ids[(i - 1) % #ids + 1], level = level, most = most, gold = kind.gold == true and i == 1 }
	end
	return foes
end

-- `count` places for them: on a circle of `radius` around the middle, as far as possible from everybody in `taken`. Flat.
function Waves.places(center: Vector3, radius: number, taken: { Vector3 }, count: number): { Vector3 }
	local places = {}
	local all = table.clone(taken)
	for _ = 1, count do
		local best, farthest = center, -1
		for i = 0, 15 do
			-- Between the covers in the corners of the arena.
			local angle = (i + 0.5) * math.pi / 8
			local spot = center + Vector3.new(math.cos(angle), 0, math.sin(angle)) * radius
			local nearest = math.huge
			for _, other in all do
				nearest = math.min(nearest, ((other - spot) * Vector3.new(1, 0, 1)).Magnitude)
			end
			if nearest > farthest then
				best, farthest = spot, nearest
			end
		end
		table.insert(places, best)
		table.insert(all, best)
	end
	return places
end

return Waves
