--!strict
-- The look of the arena, made completely by code. `build` makes everything that stands still, `cover` one pillar that can
-- be shot to pieces. The measures come from Plan; the rules, the colliders and the light are elsewhere.
--
-- What the clients read: every part that takes the colour of a robot has `Team` (-1 for the half with x < 0, 1 for the other)
-- and `Angle` (around the middle, in radians); a part of the audience also has `Fans`, the number of its group.

local Boards = require(script.Boards)
local City = require(script.City)
local Cover = require(script.Cover)
local Fans = require(script.Fans)
local Floor = require(script.Floor)
local Gate = require(script.Gate)
local Kit = require(script.Kit)
local Screens = require(script.Screens)
local Sky = require(script.Sky)
local Stands = require(script.Stands)
local Towers = require(script.Towers)
local Wall = require(script.Wall)

local Look = {}

-- How much there is: parts, triangles and different meshes, as built last. For the budget.
Look.count = nil :: Kit.Count?

-- The arena around `at`: the middle, on top of the floor. The first robot's side is -X. Yields; the model has no parent.
function Look.build(at: CFrame): Model
	local model = Instance.new("Model")
	model.Name = "Arena"
	local items: { Kit.Item } = {}
	for _, list in { Floor, Wall, Gate, Stands.items, Fans, Screens.items, Boards.items, Towers, City } do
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
	local sky, triangles = Sky(at)
	sky.Parent = model:FindFirstChild("City")
	count.parts += 1
	count.triangles += triangles
	count.meshes += 1
	model.WorldPivot = at
	Look.count = count
	return model
end

-- One pillar on y = 0, with its pivot in the middle of its foot. Yields.
function Look.cover(): Model
	return (Cover.build())
end

return Look
