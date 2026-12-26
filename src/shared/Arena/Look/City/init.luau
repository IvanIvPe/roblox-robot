--!strict
-- The city: a stadium in the middle of dark towers, in the evening.

local Cover = require(script.Cover)
local Floor = require(script.Floor)
local Kit = require(script.Parent.Kit)
local Sky = require(script.Sky)
local Skyline = require(script.Skyline)
local Towers = require(script.Towers)
local Wall = require(script.Wall)

local items: { Kit.Item } = {}
for _, list in { Floor, Wall, Towers, Skyline } do
	table.move(list, 1, #list, #items + 1, items)
end

return { items = items, sky = Sky, cover = Cover }
