--!strict
-- How good the computer is. On every level it has the same robot with the same numbers as a player: a better one only sees
-- sooner, aims better, defends itself more often and rests less. Brain plays by these, the choice screen shows the names.

export type Level = {
	id: string,
	color: Color3,
	-- Seconds until it sees what the enemy starts.
	reaction: number,
	-- How often it raises the shield against a punch or a power it sees, and how often it blocks or runs from a shot.
	blocks: number,
	blocksShot: number,
	runs: number,
	-- How often it boosts out of a punch, a power or a shot, and away after its own punch. Rushing at the enemy it boosts now and
	-- then, more often on a better level.
	boosts: number,
	-- Studs it aims beside a walking enemy at most, and how well it leads a shot (0 not at all, 1 perfectly).
	miss: number,
	leadLeast: number,
	leadMost: number,
	-- How likely it is to use its power in one thought, when that would hit.
	power: number,
	-- Seconds it waits longer between two punches, and after a plan before it makes the next one, at most.
	lazy: number,
	rests: number,
}

local Levels = {}

Levels.list = {
	{
		id = "Easy",
		color = Color3.fromRGB(120, 230, 130),
		reaction = 0.4,
		blocks = 0.05,
		blocksShot = 0.04,
		runs = 0.08,
		boosts = 0.05,
		miss = 30,
		leadLeast = 0,
		leadMost = 0.3,
		power = 0.04,
		lazy = 1.8,
		rests = 5,
	},
	{
		id = "Normal",
		color = Color3.fromRGB(110, 205, 255),
		reaction = 0.17,
		blocks = 0.45,
		blocksShot = 0.3,
		runs = 0.4,
		boosts = 0.3,
		miss = 9,
		leadLeast = 0,
		leadMost = 0.8,
		power = 0.16,
		lazy = 0.7,
		rests = 0,
	},
	{
		id = "Hard",
		color = Color3.fromRGB(255, 180, 70),
		reaction = 0.13,
		blocks = 0.65,
		blocksShot = 0.4,
		runs = 0.45,
		boosts = 0.55,
		miss = 4,
		leadLeast = 0.4,
		leadMost = 1,
		power = 0.3,
		lazy = 0.35,
		rests = 0,
	},
	{
		id = "Extreme",
		color = Color3.fromRGB(255, 92, 78),
		reaction = 0.1,
		blocks = 0.88,
		blocksShot = 0.5,
		runs = 0.5,
		boosts = 0.8,
		miss = 1,
		leadLeast = 0.8,
		leadMost = 1,
		power = 0.6,
		lazy = 0.1,
		rests = 0,
	},
} :: { Level }

Levels.byId = {} :: { [string]: Level }
for _, level in Levels.list do
	Levels.byId[level.id] = level
end
Levels.usual = Levels.byId.Normal

return Levels
