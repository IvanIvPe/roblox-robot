--!strict
-- The light of the game, on each client: evening in the arena, and in the hangar of the choice screen the light of the place
-- as it is saved. The server never touches Lighting, or its values would overwrite the hangar's.

local Lighting = game:GetService("Lighting")

local Light = {}

local rgb = Color3.fromRGB

-- The sky is dark and violet, but the robots stay bright and keep their colours.
local EVENING: { [string]: { [string]: any } } = {
	Lighting = {
		-- Midnight for the engine: the moon stands high, a bit to one side of the line between the two gates, so the light is the
		-- same for both robots and their shadows are short. What one sees of the sky comes from Look/Sky.
		ClockTime = 0,
		GeographicLatitude = 45,
		Brightness = 5,
		Ambient = rgb(110, 112, 140),
		OutdoorAmbient = rgb(130, 132, 165),
		ExposureCompensation = 0.2,
		ShadowSoftness = 0.25,
	},
	-- Violet haze between the arena and the city.
	Atmosphere = {
		Density = 0.25,
		Offset = 0,
		Color = rgb(70, 60, 130),
		Decay = rgb(40, 30, 90),
		Glare = 0,
		Haze = 1.2,
	},
	BloomEffect = { Intensity = 0.32, Size = 18, Threshold = 2 },
	SunRaysEffect = { Enabled = false },
}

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
		for class, values in EVENING do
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
	for class, values in if inHangar then old :: any else EVENING do
		local instance = find(class)
		if instance then
			for name, value in values do
				instance[name] = value
			end
		end
	end
end

Light.start = apply

function Light.hangar(inside: boolean)
	inHangar = inside
	apply()
end

return Light
