--!strict
-- What happens in the fight, told to everything in the arena that reacts to it. Side -1 is the mech that starts on the left
-- and its half of the arena, side 1 the other one.
--   join   a mech came into the ring              hurt   it lost health; `amount` 1 is a full punch
--   ready  the countdown runs (both sides)
--   start  a round begins (both sides)            down   it is knocked out
--   over   nobody fights any more (both sides)    power  it uses its power
--   cover  a cover was hit, `amount` 1: broken (both sides)

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Mech = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Mech")
local Fight = require(Mech:WaitForChild("Fight"))
local Robots = require(Mech:WaitForChild("Robots"))
local TAG = (require(Mech) :: any).TAG

export type Kind = "join" | "ready" | "start" | "over" | "hurt" | "down" | "power" | "cover"
-- `name` is the player in it, or else the robot.
export type Side = { model: Model, robot: Robots.Robot, name: string }
type Listener = (kind: Kind, side: number, amount: number) -> ()

local Story = {}

Story.sides = {} :: { [number]: Side }

local listeners: { Listener } = {}

function Story.on(listener: Listener)
	table.insert(listeners, listener)
end

function Story.tell(kind: Kind, side: number, amount: number?)
	for _, listener in listeners do
		listener(kind, side, amount or 1)
	end
end

function Story.fighting(): boolean
	return ReplicatedStorage:GetAttribute("MechFight") == "on"
end

function Story.number(side: number, name: string): number
	local entry = Story.sides[side]
	return if entry then (entry.model:GetAttribute(name) :: number?) or 0 else 0
end

local function follow(instance: Instance)
	local model = instance :: Model
	local side = model:GetAttribute("Side") :: number
	local robot = Robots.of(model)
	Story.sides[side] =
		{ model = model, robot = robot, name = (model:GetAttribute("Who") :: string?) or string.upper(robot.name) }
	local function current(): boolean
		return Story.sides[side].model == model
	end
	local health = (model:GetAttribute("Health") :: number?) or robot.health
	model:GetAttributeChangedSignal("Health"):Connect(function()
		local now = model:GetAttribute("Health") :: number
		if now < health and current() then
			Story.tell("hurt", side, (health - now) / Fight.FULL_HIT)
		end
		health = now
	end)
	model:GetAttributeChangedSignal("Down"):Connect(function()
		if model:GetAttribute("Down") and current() then
			Story.tell("down", side)
		end
	end)
	Story.tell("join", side)
	local act = model:WaitForChild("Act", 30) :: RemoteEvent?
	if act then
		act.OnClientEvent:Connect(function(name)
			if name == "Power" and current() then
				Story.tell("power", side)
			end
		end)
	end
end

-- Call it when everybody listens.
function Story.begin()
	CollectionService:GetInstanceAddedSignal(TAG):Connect(follow)
	for _, model in CollectionService:GetTagged(TAG) do
		task.spawn(follow, model)
	end
	local function state()
		local fight = ReplicatedStorage:GetAttribute("MechFight")
		for _, side in { -1, 1 } do
			if fight == "on" then
				Story.tell("start", side)
			elseif fight == "ready" then
				Story.tell("ready", side)
			elseif fight == "off" then
				Story.tell("over", side)
			end
		end
	end
	ReplicatedStorage:GetAttributeChangedSignal("MechFight"):Connect(state)
	state()
end

return Story
