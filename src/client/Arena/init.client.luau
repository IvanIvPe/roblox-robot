--!strict
-- The arena comes alive on this client: covers that break, the audience, the lights, the screens and the sound.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Arena")
local Light = require(Rules:WaitForChild("Light"))
local Plan = require(Rules:WaitForChild("Plan"))

local Board = require(script:WaitForChild("Board"))
local Covers = require(script:WaitForChild("Covers"))
local Map = require(script:WaitForChild("Map"))
local Noise = require(script:WaitForChild("Noise"))
local Screens = require(script:WaitForChild("Screens"))
local Story = require(script:WaitForChild("Story"))
local View = require(script:WaitForChild("View"))

Light.start()
Noise.start()
Story.begin()
Covers.start()

local arena = CollectionService:GetTagged(Plan.TAG)[1] or CollectionService:GetInstanceAddedSignal(Plan.TAG):Wait()
local at = arena:GetAttribute("At") or arena:GetPivot()
View.start(at)
local stadium = Map.start(arena, at)
Screens.watch(stadium)
Board.watch(stadium)
