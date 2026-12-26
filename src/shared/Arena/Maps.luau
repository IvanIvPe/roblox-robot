--!strict
-- The maps one can fight on. They all lie in the same circle (Plan) and have the same rules but one: what stands in the ring,
-- where, and how much of it breaks. The id goes over the network and into the save. How a map looks is in Look and Themes.
-- Every map is the same after half a turn around its middle, so both sides get the same; after a change of COVERS run
-- Demo.Check and Balance for this map.

local v3, rgb = Vector3.new, Color3.fromRGB

export type Map = {
	id: string,
	name: string,
	-- What is special about it.
	text: string,
	-- Where the covers stand, in the frame of the arena.
	covers: { Vector3 },
	-- Of each cover: how wide, how much damage until it breaks (a shot does about 12), and seconds until it comes up again.
	radius: number,
	health: number,
	back: number,
	-- The colours of its button: the sky and the ground.
	sky: Color3,
	ground: Color3,
}

local Maps = {}

Maps.list = {
	{
		id = "City",
		name = "CITY",
		text = "Night in the big city",
		covers = { v3(0, 0, 38), v3(0, 0, -38), v3(62, 0, 62), v3(-62, 0, -62), v3(62, 0, -62), v3(-62, 0, 62) },
		radius = 8,
		health = 36,
		back = 18,
		sky = rgb(120, 84, 214),
		ground = rgb(34, 40, 78),
	},
	{
		id = "Ice",
		name = "ICE",
		text = "Ice breaks fast and grows back fast",
		covers = { v3(), v3(36, 0, 66), v3(-36, 0, -66), v3(36, 0, -66), v3(-36, 0, 66) },
		radius = 8,
		health = 24,
		back = 11,
		sky = rgb(74, 206, 214),
		ground = rgb(150, 190, 216),
	},
	{
		id = "Lava",
		name = "LAVA",
		text = "Thick rocks that hardly break",
		covers = { v3(34, 0, 36), v3(-34, 0, -36), v3(34, 0, -36), v3(-34, 0, 36), v3(0, 0, 84), v3(0, 0, -84) },
		radius = 10,
		health = 60,
		back = 25,
		sky = rgb(232, 92, 36),
		ground = rgb(58, 40, 42),
	},
	{
		id = "Orbit",
		name = "ORBIT",
		text = "Open space, little to hide behind",
		covers = { v3(22, 0, -46), v3(-22, 0, 46), v3(74, 0, 56), v3(-74, 0, -56) },
		radius = 8,
		health = 36,
		back = 18,
		sky = rgb(52, 116, 232),
		ground = rgb(16, 20, 38),
	},
} :: { Map }

Maps.byId = {} :: { [string]: Map }
for _, map in Maps.list do
	Maps.byId[map.id] = map
end
-- The first one that is built, and the one for the training.
Maps.usual = Maps.list[1]
-- What a player chooses who wants another one every time.
Maps.RANDOM = "Random"

-- Whether `id` can be chosen.
function Maps.known(id: any): boolean
	return id == Maps.RANDOM or type(id) == "string" and Maps.byId[id] ~= nil
end

return Maps
