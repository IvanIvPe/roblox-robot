--!strict
-- The look of the arena, made completely by code. `stadium` is what all maps share: gates, stands, audience, screens and pads. `map` is
-- everything else of one map, with its cover as a template. The measures come from Plan, what stands in the ring from Maps; the
-- colliders are in server/Arena, the light and the tone of the stadium in Themes.
--
-- What the clients read: every part has `Angle` (around the middle, in radians). One that takes the colour of a robot has `Team` (-1 for
-- the half with x < 0, 1 for the other), a part of the audience also `Fans`, the number of its group, and one that takes the tone
-- of the map `Tinted`.

local Boards = require(script.Boards)
local Cover = require(script.Cover)
local Fans = require(script.Fans)
local Gate = require(script.Gate)
local Kit = require(script.Kit)
local Pads = require(script.Pads)
local Screens = require(script.Screens)
local Signs = require(script.Signs)
local Sky = require(script.Sky)
local Stands = require(script.Stands)

type Design = { items: { Kit.Item }, sky: Sky.Design, cover: Cover.Design }
local designs: { [string]: Design } = {
	City = require(script.City) :: any,
	Ice = require(script.Ice) :: any,
	Lava = require(script.Lava) :: any,
	Orbit = require(script.Orbit) :: any,
}

local Look = {}

-- How much there is, by name: parts, triangles and different meshes. For the budget.
Look.counts = {} :: { [string]: Kit.Count }

local function whole(name: string, at: CFrame): Model
	local model = Instance.new("Model")
	model.Name = name
	model.WorldPivot = at
	return model
end

-- The stadium around `at`: the middle, on top of the floor. The first robot's side is -X. Yields; the model has no parent.
function Look.stadium(at: CFrame): Model
	local model = whole("Stadium", at)
	local items: { Kit.Item } = {}
	for _, list in { Pads, Gate, Signs, Stands.items, Fans, Screens.items, Boards.items } do
		table.move(list, 1, #list, #items + 1, items)
	end
	local count = Kit.build(items, model, at)
	local screens = model:FindFirstChild("Screens") :: Folder
	for _, angle in Screens.ANGLES do
		Screens.part(at, angle).Parent = screens
		count.parts += 1
		count.triangles += 12
	end
	local boards = model:FindFirstChild("Boards") :: Folder
	for _, angle in Boards.ANGLES do
		Boards.part(at, angle).Parent = boards
		count.parts += 1
		count.triangles += 12
	end
	Look.counts.Stadium = count
	return model
end

-- The map `id` around `at`. Its cover is the model `Cover` in it, on y = 0 of the world with its pivot in the middle of its foot.
function Look.map(id: string, at: CFrame): Model
	local design = designs[id]
	local model = whole(id, at)
	local count = Kit.build(design.items, model, at)
	local sky, triangles = Sky.build(design.sky, at)
	sky.Parent = model
	local cover, more = Cover.build(design.cover)
	cover.Parent = model
	count.parts += 1
	count.triangles += triangles + more
	count.meshes += 1
	Look.counts[id] = count
	return model
end

return Look
