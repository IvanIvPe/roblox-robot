--!strict
-- What a map changes beside its own models: the light, the tone of the stadium that all maps share, and the colours of what breaks.
-- By the id of the map (Maps). Only the clients use it.

local rgb = Color3.fromRGB

export type Theme = {
	-- What Light sets, by class. Every map sets the same properties.
	light: { [string]: { [string]: any } },
	-- White paint in the stadium becomes this.
	steel: Color3,
	-- The simple floor under the plates.
	plain: Color3,
	-- Stands stay only where |sin| of their angle is more than this: 0 is all around.
	stands: number,
	weather: ("snow" | "embers")?,
	-- The light in a cover, the light when it is nearly broken, its splinters and its sparks.
	cover: { light: Color3, hot: Color3, splinter: Color3, spark: Color3 },
}

-- Midnight for the engine: the moon stands high, a bit to one side of the line between the two gates, so the light is the same for both
-- robots and their shadows are short. What one sees of the sky comes from Look/Sky.
local function light(values: {
	brightness: number,
	ambient: Color3,
	outdoor: Color3,
	exposure: number,
	density: number,
	haze: number,
	air: Color3,
	decay: Color3,
}): { [string]: { [string]: any } }
	return {
		Lighting = {
			ClockTime = 0,
			GeographicLatitude = 45,
			Brightness = values.brightness,
			Ambient = values.ambient,
			OutdoorAmbient = values.outdoor,
			ExposureCompensation = values.exposure,
			ShadowSoftness = 0.25,
		},
		Atmosphere = {
			Density = values.density,
			Offset = 0,
			Color = values.air,
			Decay = values.decay,
			Glare = 0,
			Haze = values.haze,
		},
		BloomEffect = { Intensity = 0.32, Size = 18, Threshold = 2 },
		SunRaysEffect = { Enabled = false },
	}
end

return {
	-- The sky is dark and violet, but the robots stay bright and keep their colours: the same goes for all maps.
	City = {
		light = light({
			brightness = 5,
			ambient = rgb(110, 112, 140),
			outdoor = rgb(130, 132, 165),
			exposure = 0.2,
			density = 0.25,
			haze = 1.2,
			air = rgb(70, 60, 130),
			decay = rgb(40, 30, 90),
		}),
		steel = rgb(123, 143, 204),
		plain = rgb(51, 56, 73),
		stands = 0,
		cover = {
			light = rgb(176, 208, 255),
			hot = rgb(255, 92, 44),
			splinter = rgb(120, 136, 176),
			spark = rgb(255, 124, 28),
		},
	},
	Ice = {
		light = light({
			brightness = 4.4,
			ambient = rgb(108, 120, 142),
			outdoor = rgb(126, 142, 168),
			exposure = 0.12,
			density = 0.24,
			haze = 1.5,
			air = rgb(110, 158, 186),
			decay = rgb(60, 104, 140),
		}),
		steel = rgb(176, 208, 236),
		plain = rgb(34, 66, 106),
		stands = 0,
		weather = "snow",
		cover = {
			light = rgb(150, 236, 246),
			hot = rgb(236, 250, 255),
			splinter = rgb(170, 208, 230),
			spark = rgb(150, 220, 255),
		},
	},
	Lava = {
		light = light({
			brightness = 4.8,
			ambient = rgb(134, 108, 106),
			outdoor = rgb(156, 124, 120),
			exposure = 0.2,
			-- The haze takes the blue of the sky of the engine: here it is painted.
			density = 0,
			haze = 0,
			air = rgb(118, 52, 40),
			decay = rgb(80, 26, 20),
		}),
		steel = rgb(136, 112, 112),
		plain = rgb(30, 18, 18),
		stands = 0,
		weather = "embers",
		cover = {
			light = rgb(255, 118, 34),
			hot = rgb(255, 214, 92),
			splinter = rgb(86, 74, 76),
			spark = rgb(255, 124, 28),
		},
	},
	Orbit = {
		light = light({
			brightness = 5,
			ambient = rgb(104, 110, 134),
			outdoor = rgb(124, 130, 158),
			exposure = 0.16,
			density = 0.06,
			haze = 0,
			air = rgb(24, 30, 62),
			decay = rgb(10, 14, 34),
		}),
		steel = rgb(168, 178, 206),
		plain = rgb(30, 34, 52),
		stands = 0.86,
		cover = {
			light = rgb(120, 186, 255),
			hot = rgb(255, 92, 44),
			splinter = rgb(186, 194, 212),
			spark = rgb(140, 200, 255),
		},
	},
} :: { [string]: Theme }
