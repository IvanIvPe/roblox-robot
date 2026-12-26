--!strict
-- **The robots to choose from**: names, looks and everything that makes one stronger, quicker or tougher than another. The
-- body of each is drawn in Bodies/<id>. The model carries its id in the attribute `Robot`.
-- Distances are in studs, times in seconds, angles in degrees. The balance is measured with server/Balance.

local Paints = require(script.Parent.Paints)

export type Punch = {
	-- How the arms move, see Motion: a thrust with the drill, a hook from the side, two cuts (the second one with the left
	-- hand), or a smash on the ground.
	style: "thrust" | "hook" | "slash" | "smash",
	name: string,
	-- Seconds from the start until each hit, until it is over, and until the next punch may start.
	hits: { number },
	length: number,
	next: number,
	damage: number,
	-- From middle to middle, and to each side.
	reach: number,
	arc: number,
	push: number,
	-- It steps into the punch with this speed, at this moment.
	lunge: number,
	step: number,
	burn: number?,
}
export type Shot = {
	name: string,
	charge: number,
	cooldown: number,
	-- In the middle of the hit and at its edge.
	damage: number,
	edge: number,
	radius: number,
	push: number,
	-- What it leaves behind: seconds of being slow, damage by fire, shield energy taken away.
	chill: number?,
	burn: number?,
	shock: number?,
}
export type Shield = {
	-- The share of a hit from the front that it stops, and what holding it costs each second.
	stops: number,
	drain: number,
	perDamage: number,
	-- The middle of its face, in the frame of the piece `Plough`, and how far from the usual place it is held up: to the
	-- right, up, back.
	middle: Vector3,
	hold: Vector3,
}
export type Power = {
	kind: "nova" | "inferno" | "dash" | "fortress",
	name: string,
	-- One line for the screen where the player chooses.
	text: string,
	cooldown: number,
	-- Seconds from the start until it acts, until it stops acting, and until the mech can do something else.
	release: number,
	till: number,
	length: number,
	reach: number,
	arc: number,
	damage: number,
	-- Only the inferno hits more than once.
	hits: number,
	push: number,
	stun: number,
	chill: number?,
	burn: number?,
	-- The speed of the dash; how long the fortress stands, and the share of the damage that still gets through.
	speed: number?,
	lasts: number?,
	takes: number?,
}
-- A quick jump on the thrusters to any side, to get out of the way or near the enemy.
export type Boost = {
	-- How many are ready at most, and the seconds until one is loaded again.
	count: number,
	reload: number,
	-- How far one goes, and how long that takes.
	distance: number,
	time: number,
}
export type Robot = {
	id: string,
	name: string,
	-- One line about how it fights.
	text: string,
	glow: Color3,
	-- What it shoots and kicks up is multiplied by this.
	snow: Color3,
	-- The health bar.
	bar: Color3,
	-- 1 to 5, for the screen where the player chooses.
	strength: number,
	speed: number,
	armor: number,

	-- The size of the whole body.
	scale: number,
	health: number,
	-- Compared with the first robot: walking and turning, and opening the cannon.
	pace: number,
	opening: number,
	-- Where the muzzle is with the cannon out, seen from the ground under the mech, before `scale`.
	muzzle: Vector3,
	-- The middle of the reactor, in the frame of the chest: powers come from there.
	reactor: Vector3,
	-- How much higher than the first robot it kneels, because of thick knees and a wide weapon.
	kneel: number,
	boost: Boost,
	punch: Punch,
	shot: Shot,
	shield: Shield,
	power: Power,
}

local rgb = Color3.fromRGB
local v3 = Vector3.new

local Frost: Robot = {
	id = "Frost",
	name = "Frost Breaker",
	text = "The all-rounder. Slows its enemy down, then drills.",
	glow = rgb(40, 178, 224),
	snow = rgb(255, 255, 255),
	bar = rgb(70, 205, 245),
	strength = 3,
	speed = 3,
	armor = 3,
	scale = 1,
	health = 102,
	pace = 1,
	opening = 1,
	muzzle = v3(11.1, 20, -20.5),
	reactor = v3(0, 4.4, -4),
	kneel = 0,
	boost = { count = 2, reload = 4, distance = 22, time = 0.34 },
	punch = {
		style = "thrust",
		name = "Drill Thrust",
		hits = { 0.46 },
		length = 1.05,
		next = 1.5,
		damage = 14,
		reach = 30,
		arc = 42,
		push = 20,
		lunge = 9,
		step = 0.26,
	},
	shot = {
		name = "Ice Bolt",
		charge = 1.3,
		cooldown = 1.2,
		damage = 14,
		edge = 5,
		radius = 15,
		push = 20,
		chill = 3,
	},
	shield = { stops = 0.85, drain = 9, perDamage = 2.3, middle = v3(-2.4, -0.8, 0), hold = Vector3.zero },
	power = {
		kind = "nova",
		name = "Ice Nova",
		text = "A ring of cold freezes everything around it.",
		cooldown = 14,
		release = 0.55,
		till = 0.6,
		length = 1.25,
		reach = 44,
		arc = 180,
		damage = 12,
		hits = 1,
		push = 6,
		stun = 1.5,
		chill = 3,
	},
}

local Magma: Robot = {
	id = "Magma",
	name = "Magma Breaker",
	text = "Slow and strong. What it hits keeps burning.",
	glow = rgb(255, 138, 24),
	snow = rgb(255, 112, 36),
	bar = rgb(255, 110, 50),
	strength = 5,
	speed = 2,
	armor = 3,
	scale = 1.06,
	health = 105,
	pace = 0.84,
	opening = 0.95,
	muzzle = v3(12.8, 19.7, -20.8),
	reactor = v3(0, 4.45, -4.7),
	kneel = 0,
	boost = { count = 2, reload = 5, distance = 19, time = 0.4 },
	punch = {
		style = "hook",
		name = "Lava Hook",
		hits = { 0.62 },
		length = 1.35,
		next = 1.9,
		damage = 16,
		reach = 31,
		arc = 60,
		push = 24,
		lunge = 8,
		step = 0.4,
		burn = 4,
	},
	shot = {
		name = "Fire Bolt",
		charge = 1.5,
		cooldown = 1.3,
		damage = 12,
		edge = 5,
		radius = 15,
		push = 20,
		burn = 8,
	},
	shield = { stops = 0.85, drain = 10, perDamage = 2.3, middle = v3(-2.4, -0.8, 0), hold = v3(1, -1.5, 0) },
	power = {
		kind = "inferno",
		name = "Inferno",
		text = "Its chest opens and breathes fire.",
		cooldown = 14,
		release = 0.45,
		till = 1.75,
		length = 2.1,
		reach = 46,
		arc = 26,
		damage = 5,
		hits = 5,
		push = 3,
		stun = 0,
		burn = 3,
	},
}

local Volt: Robot = {
	id = "Volt",
	name = "Volt Reaper",
	text = "Quick and thin. Two blades and gone again.",
	glow = rgb(176, 84, 255),
	snow = rgb(196, 140, 255),
	bar = rgb(186, 110, 255),
	strength = 2,
	speed = 5,
	armor = 1,
	scale = 0.95,
	health = 90,
	pace = 1.35,
	opening = 1.35,
	muzzle = v3(9.3, 22, -21.1),
	reactor = v3(0, 4, -3.4),
	kneel = 0,
	boost = { count = 3, reload = 3, distance = 24, time = 0.28 },
	punch = {
		style = "slash",
		name = "Twin Cut",
		hits = { 0.34, 0.66 },
		length = 1.05,
		next = 1.3,
		damage = 7.5,
		reach = 28,
		arc = 48,
		push = 9,
		lunge = 9,
		step = 0.16,
	},
	shot = {
		name = "Shock Bolt",
		charge = 0.9,
		cooldown = 1,
		damage = 9,
		edge = 4,
		radius = 13,
		push = 12,
		shock = 25,
	},
	shield = { stops = 0.8, drain = 11, perDamage = 2.6, middle = v3(-2.4, -0.8, 0), hold = Vector3.zero },
	power = {
		kind = "dash",
		name = "Lightning Dash",
		text = "Shoots forward like lightning and cuts.",
		cooldown = 9,
		release = 0.22,
		till = 0.62,
		length = 0.9,
		reach = 25,
		arc = 70,
		damage = 14,
		hits = 1,
		push = 22,
		stun = 0.6,
		speed = 115,
	},
}

local Colossus: Robot = {
	id = "Colossus",
	name = "Iron Colossus",
	text = "A walking fortress. Its hammer shakes the ground.",
	glow = rgb(96, 255, 128),
	snow = rgb(170, 230, 150),
	bar = rgb(110, 225, 120),
	strength = 4,
	speed = 1,
	armor = 5,
	scale = 1.16,
	health = 134,
	pace = 0.7,
	opening = 0.85,
	muzzle = v3(13.3, 19.05, -19.2),
	reactor = v3(0, 4.75, -5.6),
	kneel = 1.5,
	boost = { count = 1, reload = 5, distance = 20, time = 0.5 },
	punch = {
		style = "smash",
		name = "Quake Hammer",
		hits = { 0.8 },
		length = 1.6,
		next = 2.3,
		damage = 13.5,
		reach = 34,
		arc = 180,
		push = 28,
		lunge = 7,
		step = 0.5,
	},
	shot = {
		name = "Siege Blast",
		charge = 1.7,
		cooldown = 1.5,
		damage = 16,
		edge = 8,
		radius = 20,
		push = 34,
	},
	shield = { stops = 0.92, drain = 6, perDamage = 1.8, middle = v3(-2.4, -2.4, 0), hold = v3(4.5, 0, 0) },
	power = {
		kind = "fortress",
		name = "Fortress",
		text = "For five seconds hardly anything hurts or stops it.",
		cooldown = 18,
		release = 0.5,
		till = 0.55,
		length = 1,
		reach = 0,
		arc = 0,
		damage = 0,
		hits = 0,
		push = 0,
		stun = 0,
		lasts = 5,
		takes = 0.45,
	},
}

local byId: { [string]: Robot } = { Frost = Frost, Magma = Magma, Volt = Volt, Colossus = Colossus }

local Robots = {
	-- In the order in which they are shown.
	list = { Frost, Magma, Volt, Colossus },
	byId = byId,
}

local WHITE = Color3.new(1, 1, 1)
local painted: { [string]: Robot } = {}

-- The same robot with the lights of a paint: its shots, its bar and everything else on the screen follow from that.
function Robots.painted(id: string, paint: string): Robot
	local key = `{id}/{paint}`
	local robot = painted[key]
	if not robot then
		robot = table.clone(byId[id])
		local colors = Paints.byId[id][paint]
		if colors.glow then
			robot.glow = colors.glow
			robot.bar = colors.bar or colors.glow
			robot.snow = colors.glow:Lerp(WHITE, 0.3)
		end
		painted[key] = robot
	end
	return robot
end

-- The robot of a model, in the paint that it wears.
function Robots.of(model: Instance): Robot
	return Robots.painted(
		model:GetAttribute("Robot") :: string,
		(model:GetAttribute("Paint") :: string?) or Paints.USUAL
	)
end

-- How much of its health a model has left, 0 to 1. In the waves some have less than usual (`Full`).
function Robots.left(model: Instance): number
	local full = (model:GetAttribute("Full") :: number?) or Robots.of(model).health
	return math.clamp(((model:GetAttribute("Health") :: number?) or full) / full, 0, 1)
end

return Robots
