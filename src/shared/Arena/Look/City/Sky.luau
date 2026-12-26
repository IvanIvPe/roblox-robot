--!strict
-- The evening sky of the city: a violet glow behind the towers that fades into deep blue, stars and two planets.

local Sky = require(script.Parent.Parent.Sky)

local rgb = Color3.fromRGB

local COLORS = {
	{ -4, rgb(84, 62, 112) },
	{ 5, rgb(92, 66, 122) },
	{ 11, rgb(66, 54, 108) },
	{ 20, rgb(42, 42, 88) },
	{ 34, rgb(25, 29, 64) },
	{ 55, rgb(16, 19, 44) },
	{ 90, rgb(10, 12, 30) },
}

-- Lit from one side.
local function planet(angle: number, elevation: number, size: number, lit: Color3, dark: Color3): Sky.Planet
	return {
		angle = angle,
		elevation = elevation,
		size = size,
		far = 940,
		rows = 5,
		sides = 28,
		color = function(x, y, height)
			local side = y * 0.56 - x * 0.83
			return dark:Lerp(lit, math.clamp((side * 0.95 + height * 0.25) * 1.1, 0, 1))
		end,
	}
end

return {
	around = 36,
	rows = { -4, 5, 11, 20, 34, 55, 90 },
	color = function(_, elevation)
		return Sky.blend(COLORS, elevation)
	end,
	stars = 170,
	planets = {
		planet(64, 27, 96, rgb(196, 150, 232), rgb(30, 26, 88)),
		planet(-112, 31, 52, rgb(140, 176, 236), rgb(22, 24, 78)),
	},
} :: Sky.Design
