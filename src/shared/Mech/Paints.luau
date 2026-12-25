--!strict
-- **The colours a robot can wear**, and what each costs. Only looks: no paint makes a robot stronger.
-- `price` is in points, `wins` counts hard fights won with this robot (see Points). The first one everybody has.
-- The names of paints are saved (server/Save): never change an `id`, only the `name`.

local Palette = require(script.Parent.Palette)

local rgb = Color3.fromRGB

export type Paint = {
	id: string,
	name: string,
	price: number?,
	wins: number?,
	-- The big armour, the plates in front of it, and the metal, where they are not as on the first one. `deep` and `rust` are
	-- the shade of the first two.
	navy: Color3?,
	orange: Color3?,
	steel: Color3?,
	iron: Color3?,
	snow: Color3?,
	-- The lights and everything it shoots, and the bars and words on the screen.
	glow: Color3?,
	bar: Color3?,
}

local Paints = {}

-- What the four that are bought cost, and the wins for the last one. How long that takes: Points.table.
local FIRST, SECOND, THIRD, FOURTH = 60, 250, 700, 1500
Paints.WINS = 25

local function original(name: string): Paint
	return { id = "Original", name = name }
end

-- The one that can't be bought: it says that its owner can fight. The strongest computer wears it too. `dark` is what is
-- not gold on it.
local function gold(dark: "navy" | "orange"): Paint
	local paint: Paint = {
		id = "Gold",
		name = "Gold",
		wins = Paints.WINS,
		navy = rgb(255, 190, 44),
		orange = rgb(255, 190, 44),
		steel = rgb(214, 178, 110),
		iron = rgb(104, 78, 40),
		glow = rgb(255, 232, 150),
		bar = rgb(255, 208, 70),
	}
	(paint :: any)[dark] = rgb(66, 48, 24)
	return paint
end

Paints.lists = {
	Frost = {
		original("Glacier"),
		{
			id = "Reef",
			name = "Reef",
			price = FIRST,
			navy = rgb(16, 74, 92),
			orange = rgb(255, 116, 104),
			glow = rgb(60, 235, 196),
			bar = rgb(90, 240, 206),
		},
		{
			id = "Polar",
			name = "Polar",
			price = SECOND,
			navy = rgb(188, 202, 220),
			orange = rgb(34, 92, 196),
			iron = rgb(62, 78, 112),
			glow = rgb(70, 170, 255),
			bar = rgb(110, 190, 255),
		},
		{
			id = "Toxic",
			name = "Toxic",
			price = THIRD,
			navy = rgb(40, 48, 44),
			orange = rgb(152, 214, 36),
			glow = rgb(150, 255, 50),
			bar = rgb(172, 244, 80),
		},
		{
			id = "Midnight",
			name = "Midnight",
			price = FOURTH,
			navy = rgb(28, 25, 40),
			orange = rgb(122, 58, 222),
			steel = rgb(112, 106, 140),
			glow = rgb(255, 80, 214),
			bar = rgb(255, 122, 224),
		},
		gold("navy"),
	},
	Magma = {
		original("Crimson"),
		{
			id = "Ember",
			name = "Ember",
			price = FIRST,
			navy = rgb(38, 36, 44),
			orange = rgb(236, 96, 26),
			glow = rgb(255, 170, 40),
			bar = rgb(255, 150, 50),
		},
		{
			id = "BlueFlame",
			name = "Blue Flame",
			price = SECOND,
			navy = rgb(22, 50, 128),
			orange = rgb(44, 48, 66),
			glow = rgb(60, 170, 255),
			bar = rgb(96, 176, 255),
		},
		{
			id = "Bone",
			name = "Bone",
			price = THIRD,
			navy = rgb(214, 200, 174),
			orange = rgb(112, 24, 30),
			iron = rgb(92, 78, 66),
			glow = rgb(255, 72, 48),
			bar = rgb(255, 104, 84),
		},
		{
			id = "Nether",
			name = "Nether",
			price = FOURTH,
			navy = rgb(74, 28, 112),
			orange = rgb(34, 30, 48),
			glow = rgb(50, 255, 186),
			bar = rgb(90, 246, 194),
		},
		gold("navy"),
	},
	Volt = {
		original("Violet"),
		{
			id = "Cherry",
			name = "Cherry",
			price = FIRST,
			navy = rgb(104, 14, 48),
			orange = rgb(255, 128, 172),
			glow = rgb(255, 60, 120),
			bar = rgb(255, 128, 172),
		},
		{
			id = "Storm",
			name = "Storm",
			price = SECOND,
			navy = rgb(26, 36, 66),
			orange = rgb(76, 92, 126),
			glow = rgb(255, 222, 60),
			bar = rgb(255, 226, 92),
		},
		{
			id = "Jade",
			name = "Jade",
			price = THIRD,
			navy = rgb(12, 84, 70),
			orange = rgb(214, 238, 220),
			glow = rgb(50, 255, 160),
			bar = rgb(92, 246, 174),
		},
		{
			id = "Shadow",
			name = "Shadow",
			price = FOURTH,
			navy = rgb(96, 12, 24),
			orange = rgb(38, 35, 46),
			steel = rgb(104, 98, 112),
			glow = rgb(255, 46, 62),
			bar = rgb(255, 88, 98),
		},
		gold("navy"),
	},
	Colossus = {
		original("Army"),
		{
			id = "Desert",
			name = "Desert",
			price = FIRST,
			navy = rgb(190, 156, 104),
			orange = rgb(116, 72, 44),
			glow = rgb(255, 176, 60),
			bar = rgb(255, 190, 96),
		},
		{
			id = "Harbor",
			name = "Harbor",
			price = SECOND,
			navy = rgb(38, 64, 104),
			orange = rgb(222, 226, 234),
			glow = rgb(90, 206, 255),
			bar = rgb(120, 210, 255),
		},
		{
			id = "Rescue",
			name = "Rescue",
			price = THIRD,
			navy = rgb(182, 30, 26),
			orange = rgb(248, 204, 52),
			glow = rgb(255, 236, 190),
			bar = rgb(255, 112, 92),
		},
		{
			id = "Phantom",
			name = "Phantom",
			price = FOURTH,
			navy = rgb(36, 37, 48),
			orange = rgb(46, 196, 178),
			glow = rgb(60, 255, 226),
			bar = rgb(96, 244, 224),
		},
		gold("orange"),
	},
} :: { [string]: { Paint } }

Paints.byId = {} :: { [string]: { [string]: Paint } }
for robot, list in Paints.lists do
	local byId = {}
	for _, paint in list do
		byId[paint.id] = paint
	end
	Paints.byId[robot] = byId
end
Paints.USUAL = "Original"

local BLACK, WHITE = Vector3.zero, Vector3.one
-- How much darker the shade of the two big colours is.
local DEEP, RUST = 0.44, 0.24

local function vector(color: Color3): Vector3
	return Vector3.new(color.R, color.G, color.B)
end

local function color3(v: Vector3): Color3
	v = v:Max(BLACK):Min(WHITE)
	return Color3.new(v.X, v.Y, v.Z)
end

-- Turns a colour that the body of `robot` was drawn in into the one that this paint has there. Most colours of a body are
-- not in the palette: Shape makes edges lighter and sides darker. So this finds out from which one, and by how much,
-- and does the same to the new one. What a body mixed in beside that is added again.
function Paints.swap(robot: string, paint: Paint): (color: Color3) -> Color3
	local old: { [string]: Vector3 }, new: { [string]: Vector3 } = {}, {}
	for name, color in (Palette :: any)[robot] :: { [string]: Color3 } do
		old[name] = vector(color)
		new[name] = vector((paint :: any)[name] or color)
	end
	if paint.navy then
		new.deep = new.navy:Lerp(BLACK, DEEP)
	end
	if paint.orange then
		new.rust = new.orange:Lerp(BLACK, RUST)
	end
	return function(color)
		local from = vector(color)
		local best, least = from, math.huge
		for name, base in old do
			for _, target in { BLACK, WHITE } do
				local way = target - base
				local share = math.clamp((from - base):Dot(way) / math.max(way:Dot(way), 1e-6), 0, 1)
				local rest = from - base:Lerp(target, share)
				if rest.Magnitude < least then
					best, least = new[name]:Lerp(target, share) + rest, rest.Magnitude
				end
			end
		end
		return color3(best)
	end
end

return Paints
