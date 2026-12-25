--!strict
-- The colours of each mech. The pieces are drawn once, in the colours of Palette; `paint` turns those into the colours of
-- another mech. The model carries the name of its theme in the attribute `Theme`.

local Palette = require(script.Parent.Palette)

export type Theme = {
	name: string,
	paint: ((color: Color3) -> Color3)?,
	glow: Color3,
	-- What it shoots and kicks up is multiplied by this.
	snow: Color3,
	-- The health bar.
	bar: Color3,
}

-- Blue armour turns crimson, orange armour turns nearly black. Grey steel and white stay.
local function magma(color: Color3): Color3
	local hue, saturation, value = color:ToHSV()
	if saturation < 0.32 then
		return color
	end
	if hue > 0.5 and hue < 0.75 then
		return Color3.fromHSV(0.985, 0.86, math.min(value * 1.45, 1))
	end
	return Color3.fromHSV(0.66, 0.16, value * 0.2 + (1 - saturation) * 0.35)
end

local Themes: { [string]: Theme } = {
	Frost = {
		name = "Frost Breaker",
		glow = Palette.ice,
		snow = Color3.new(1, 1, 1),
		bar = Color3.fromRGB(70, 205, 245),
	},
	Magma = {
		name = "Magma Breaker",
		paint = magma,
		glow = Color3.fromRGB(255, 138, 24),
		snow = Color3.fromRGB(255, 112, 36),
		bar = Color3.fromRGB(255, 110, 50),
	},
}

return Themes
