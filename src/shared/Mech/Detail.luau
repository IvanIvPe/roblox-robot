--!strict
-- How much of the look is drawn on this client: 0 is all of it, 1 leaves out what is too small to be seen on a phone, 2 is for a
-- device that is still too slow. Client/Frames chooses the level. Nothing that matters in a fight is ever left out.
-- Nearly all of the drawing are the mechs: every piece has its own mesh, and a third of them are the dark lines around it
-- (measured on 2026-12-26: one mech 165 draw calls, of them 60 lines; the whole arena 35).

local Detail = {
	level = 0,
	changed = Instance.new("BindableEvent"),
}

-- The lines of pieces up to this size (studs, their longest side) are left out: of the own mech, and of the others, which are farther
-- away.
local OWN = { [0] = 0, [1] = 6, [2] = math.huge }
local OTHERS = { [0] = 0, [1] = 9, [2] = math.huge }
-- The strips of light up to this size, only of the others.
local LIGHTS = { [0] = 0, [1] = 0, [2] = 2.5 }
-- The share of dust, lumps and sparks that is left, and of snow and embers in the air.
local DUST = { [0] = 1, [1] = 0.7, [2] = 0.45 }
local WEATHER = { [0] = 1, [1] = 0.6, [2] = 0 }
-- The audience moves in every so many frames.
local CROWD = { [0] = 1, [1] = 2, [2] = 4 }

function Detail.set(level: number)
	if level ~= Detail.level then
		Detail.level = level
		Detail.changed:Fire()
	end
end

-- Takes away from a mech what is not drawn at this level. It does not come back: every round has new ones.
function Detail.trim(model: Instance, own: boolean)
	local lines = (if own then OWN else OTHERS)[Detail.level]
	local lights = if own then 0 else LIGHTS[Detail.level]
	if lines == 0 then
		return
	end
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			local size = math.max(part.Size.X, part.Size.Y, part.Size.Z)
			local name = part.Name
			if size < lines and string.sub(name, -5) == "_line" then
				part:Destroy()
			elseif size < lights and string.sub(name, -5) == "_glow" then
				-- Not destroyed: Effects waits for some of them.
				part.Transparency = 1
			end
		end
	end
end

function Detail.dust(): number
	return DUST[Detail.level]
end

function Detail.weather(): number
	return WEATHER[Detail.level]
end

function Detail.crowd(): number
	return CROWD[Detail.level]
end

return Detail
