--!strict
-- The light of the game, on each client: in the arena that of the map (Themes), and in the hangar of the choice screen the light of the
-- place as it is saved. The server never touches Lighting, or its values would overwrite the hangar's.

local Lighting = game:GetService("Lighting")

local Maps = require(script.Parent:WaitForChild("Maps"))
local Themes = require(script.Parent:WaitForChild("Themes"))

local Light = {}

local outside = Themes[Maps.usual.id].light
-- What the place had, by the same names; nil until the first change.
local saved: { [string]: { [string]: any } }?
local inHangar = false

local function find(class: string): any
	return if class == "Lighting" then Lighting else Lighting:FindFirstChildOfClass(class)
end

local function apply()
	local old = saved
	if not old then
		old = {}
		for class, values in outside do
			local instance = find(class)
			if instance then
				old[class] = {}
				for name in values do
					old[class][name] = instance[name]
				end
			end
		end
		saved = old
	end
	for class, values in if inHangar then old :: any else outside do
		local instance = find(class)
		if instance then
			for name, value in values do
				instance[name] = value
			end
		end
	end
end

Light.start = apply

-- The light of the map `id`, now or when the player comes out of the hangar.
function Light.map(id: string)
	outside = Themes[id].light
	apply()
end

function Light.hangar(inside: boolean)
	inHangar = inside
	apply()
end

return Light
