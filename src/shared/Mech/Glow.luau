--!strict
-- How strongly things glow. Neon adds its own light to its colour, so with the full colour everything melts into white and
-- hurts the eyes: a darker colour keeps the edges sharp and the tone right. All Neon parts get their colour here.

local Glow = {}

-- The lights of a robot are brighter than those of the arena around it.
local ROBOT, HOTTEST, ARENA = 0.74, 0.92, 0.62

local function dim(color: Color3, share: number): Color3
	return Color3.new(color.R * share, color.G * share, color.B * share)
end

-- `heat` 0 to 1: while the cannon fills up or the power gathers.
function Glow.robot(color: Color3, heat: number?): Color3
	return dim(color, ROBOT + (HOTTEST - ROBOT) * (heat or 0))
end

function Glow.arena(color: Color3): Color3
	return dim(color, ARENA)
end

return Glow
