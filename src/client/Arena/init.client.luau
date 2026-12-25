--!strict
-- The arena comes alive on this client: covers that break, the audience, the lights, the screens and the sound.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Arena")
local Light = require(Rules:WaitForChild("Light"))
local Plan = require(Rules:WaitForChild("Plan"))

local Board = require(script:WaitForChild("Board"))
local Covers = require(script:WaitForChild("Covers"))
local Crowd = require(script:WaitForChild("Crowd"))
local Noise = require(script:WaitForChild("Noise"))
local Screens = require(script:WaitForChild("Screens"))
local Story = require(script:WaitForChild("Story"))
local View = require(script:WaitForChild("View"))
local whole = require(script:WaitForChild("whole"))

Light.start()
Noise.start()
Story.begin()
task.spawn(Covers.start)

local arena = CollectionService:GetTagged(Plan.TAG)[1] or CollectionService:GetInstanceAddedSignal(Plan.TAG):Wait()
View.start(arena:GetAttribute("At") or arena:GetPivot())
-- The server draws it in the first seconds of the game and puts it here when it is complete.
local look = arena:WaitForChild("Look", 300)
if look then
	whole(look)
	Crowd.watch(look)
	Screens.watch(look)
	Board.watch(look)
end
