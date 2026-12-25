--!strict
-- The colours of the armour, for each robot. The names say what a colour is for on the first robot; on the others `navy` is
-- the big dark armour, `orange` the plates in front of it, `rust` and `deep` the same in the shade.

local rgb = Color3.fromRGB

export type Colors = {
	navy: Color3,
	deep: Color3,
	orange: Color3,
	rust: Color3,
	steel: Color3,
	iron: Color3,
	snow: Color3,
}

local Frost: Colors = {
	navy = rgb(38, 50, 84),
	deep = rgb(22, 28, 50),
	orange = rgb(247, 104, 30),
	rust = rgb(196, 68, 22),
	steel = rgb(134, 144, 160),
	iron = rgb(70, 77, 94),
	snow = rgb(232, 240, 248),
}

-- Crimson over nearly black.
local Magma: Colors = {
	navy = rgb(122, 17, 26),
	deep = rgb(73, 10, 16),
	orange = rgb(51, 51, 61),
	rust = rgb(41, 42, 50),
	steel = rgb(150, 138, 132),
	iron = rgb(80, 72, 74),
	snow = rgb(248, 226, 206),
}

-- White over deep violet.
local Volt: Colors = {
	navy = rgb(66, 40, 112),
	deep = rgb(32, 22, 58),
	orange = rgb(226, 228, 240),
	rust = rgb(158, 152, 190),
	steel = rgb(150, 152, 172),
	iron = rgb(62, 60, 84),
	snow = rgb(248, 246, 255),
}

-- Army green with brass.
local Colossus: Colors = {
	navy = rgb(56, 84, 58),
	deep = rgb(30, 44, 36),
	orange = rgb(204, 156, 62),
	rust = rgb(140, 98, 40),
	steel = rgb(142, 148, 140),
	iron = rgb(68, 74, 70),
	snow = rgb(236, 240, 222),
}

return {
	Frost = Frost,
	Magma = Magma,
	Volt = Volt,
	Colossus = Colossus,
	line = rgb(9, 11, 20),
}
