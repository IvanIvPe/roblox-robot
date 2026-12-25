--!strict
-- What happens in the fight, told to everything in the arena that reacts to it. Side -1 is the mech that starts on the left
-- and its half of the arena, side 1 the other one.
--   join   a mech came into the ring              hurt   it lost health; `amount` 1 is a full punch
--   ready  the countdown runs (both sides)
--   start  a round begins (both sides)            down   it is knocked out, with all its friends
--   over   nobody fights any more (both sides)    power  it uses its power
--   cover  a cover was hit, `amount` 1: broken (both sides)

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Mech = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Mech")
local Fight = require(Mech:WaitForChild("Fight"))
local Robots = require(Mech:WaitForChild("Robots"))
local TAG = (require(Mech) :: any).TAG

export type Kind = "join" | "ready" | "start" | "over" | "hurt" | "down" | "power" | "cover"
-- `models` are its mechs, `robot` is the first of them, `name` the players in them, or else the robots.
export type Side = { models: { Model }, robot: Robots.Robot, name: string }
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

-- The wave that is fought, or nil in all other games.
function Story.wave(): number?
	return if ReplicatedStorage:GetAttribute("MechGame") == "waves"
		then ReplicatedStorage:GetAttribute("MechWave") :: number?
		else nil
end

function Story.number(side: number, name: string): number
	local entry = Story.sides[side]
	return if entry then (entry.models[1]:GetAttribute(name) :: number?) or 0 else 0
end

-- The health that a side has left, all its mechs together, 0 to 1.
function Story.left(side: number): number
	local entry = Story.sides[side]
	local sum = 0
	for _, model in if entry then entry.models else {} do
		sum += Robots.left(model)
	end
	return if entry then sum / #entry.models else 1
end

local function names(models: { Model }): string
	local people, robots = {}, {}
	for _, model in models do
		local who = model:GetAttribute("Who") :: string?
		if who then
			table.insert(people, who)
		end
		table.insert(robots, string.upper(Robots.of(model).name))
	end
	return table.concat(if #people > 0 then people else robots, " & ")
end

local function follow(instance: Instance)
	local model = instance :: Model
	local side = model:GetAttribute("Side") :: number
	local robot = Robots.of(model)
	-- Together with its friends of this round; those of the one before are gone by now.
	local models = { model }
	local before = Story.sides[side]
	if before then
		for i, other in before.models do
			if other.Parent then
				table.insert(models, i, other)
			end
		end
	end
	Story.sides[side] = { models = models, robot = Robots.of(models[1]), name = names(models) }
	local function current(): boolean
		return table.find(Story.sides[side].models, model) ~= nil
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
			for _, friend in Story.sides[side].models do
				if not friend:GetAttribute("Down") then
					return
				end
			end
			Story.tell("down", side)
		end
	end)
	Story.tell("join", side)
	local act = model:WaitForChild("Act") :: BindableEvent
	act.Event:Connect(function(name)
		if name == "Power" and current() then
			Story.tell("power", side)
		end
	end)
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
